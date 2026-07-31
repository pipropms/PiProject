import {
  Injectable,
  NotFoundException,
  forwardRef,
  Inject,
} from '@nestjs/common';
import { CreateSubscriptionDto } from './dto/create-subscription.dto';
import { UpdateSubscriptionDto } from './dto/update-subscription.dto';
import { PrismaService } from '../prisma/prisma.service';
import { UserSubscriptionService } from '../user-subscription/user-subscription.service';
import { ConfigService } from '../config/config.service';
import { PaymentHistoryService } from '../payment-history/payment-history.service';
import { NotificationService } from '../notification/notification.service';
import * as PDFDocument from 'pdfkit';
import * as fs from 'fs';
import * as path from 'path';
import axios from 'axios';

@Injectable()
export class SubscriptionsService {

  constructor(
    private readonly prisma: PrismaService,
    @Inject(forwardRef(() => UserSubscriptionService))
    private readonly userSubscriptionService: UserSubscriptionService,
    private readonly configService: ConfigService,
    private readonly paymentHistoryService: PaymentHistoryService,
    private readonly notificationService: NotificationService,
  ) { }

  async create(createSubscriptionDto: CreateSubscriptionDto) {
    try {
      if (
        !createSubscriptionDto.projectId &&
        !createSubscriptionDto.organizationId &&
        !createSubscriptionDto.companyId
      ) {
        throw new Error(
          'Either projectId, organizationId or companyId must be provided',
        );
      }

      const config = await this.configService.findFirst();
      const pricePerUser = config.priceSubscription;

      const userCount = createSubscriptionDto.userIds?.length || 0;
      const priceTotal = pricePerUser * userCount;

      const subscription = await this.prisma.prismaClient.subscription.create({
        data: {
          ...createSubscriptionDto,
          priceTotal,
        },
        include: {
          company: true,
          organization: true,
          subscriptionUsers: {
            include: {
              user: {
                select: {
                  id: true,
                  firstname: true,
                  lastname: true,
                  email: true,
                },
              },
            },
          },
        },
      });

      if (createSubscriptionDto.userIds?.length) {
        for (const userId of createSubscriptionDto.userIds) {
          try {
            await this.userSubscriptionService.create({
              userId,
              subscriptionId: subscription.id,
              isPaid: false,
            });
          } catch (error) {
            console.error(
              `Failed to create user subscription for userId ${userId}:`,
              error.message,
            );
          }
        }
      }

      const updatedSubscription =
        await this.prisma.prismaClient.subscription.findUnique({
          where: { id: subscription.id },
          include: {
            company: true,
            organization: true,
            subscriptionUsers: {
              include: {
                user: {
                  select: {
                    id: true,
                    firstname: true,
                    lastname: true,
                    email: true,
                  },
                },
              },
            },
          },
        });

      return updatedSubscription;
    } catch (error) {
      throw new Error(error.message || 'Failed to create subscription');
    }
  }

  async findSubscriptionsByProject(projectId: number, organizationId?: number) {
    if (!projectId) {
      throw new Error('Project ID is required');
    }

    try {
      const subscriptions =
        await this.prisma.prismaClient.subscription.findMany({
          where: {
            projectId,
            ...(organizationId !== undefined ? { organizationId } : {}),
          },
          include: {
            company: {
              include: {
                userCompanies: {
                  include: {
                    user: true,
                  },
                },
              },
            },
            project: {
              include: {
                userProjects: {
                  where: organizationId
                    ? {
                      user: {
                        organizationId: organizationId,
                      },
                    }
                    : undefined,
                  include: {
                    user: true,
                  },
                },
              },
            },
            subscriptionUsers: {
              include: {
                user: true,
              },
            },
          },
        });

      return subscriptions;
    } catch (error) {
      console.error(
        `Error fetching subscriptions for project ${projectId}:`,
        error.message,
      );
      throw new Error(
        `Failed to fetch subscriptions for project: ${error.message}`,
      );
    }
  }

  async findSubscriptionsByOrganization(organizationId: number) {
    if (!organizationId) {
      throw new Error('Organization ID is required');
    }

    try {
      const subscriptions =
        await this.prisma.prismaClient.subscription.findMany({
          where: {
            organizationId: organizationId,
          },
          include: {
            organization: true,
            subscriptionUsers: {
              include: {
                user: {
                  select: {
                    id: true,
                    firstname: true,
                    lastname: true,
                    email: true,
                  },
                },
              },
            },
          },
          orderBy: { id: 'desc' },
        });

      return subscriptions;
    } catch (error) {
      console.error(
        `Error fetching subscriptions for organization ${organizationId}:`,
        error.message,
      );
      throw new Error(
        `Failed to fetch subscriptions for organization: ${error.message}`,
      );
    }
  }

  async findSubscriptionsByUserID(userId: number, organizationId?: number) {
    if (!userId) throw new Error('User ID is required');

    try {
      const activeUserCompanies =
        await this.prisma.prismaClient.userCompany.findMany({
          where: {
            userId,
            status: 'active',
          },
          include: {
            company: {
              include: {
                userCompanies: {
                  where: {
                    status: 'active',
                  },
                },
                companyOrganizations: {
                  include: {
                    organization: {
                      include: {
                        projects: true,
                      },
                    },
                  },
                },
              },
            },
          },
        });

      const companyIds = activeUserCompanies.map(
        (userCompany) => userCompany.companyId,
      );

      const subscriptions =
        await this.prisma.prismaClient.subscription.findMany({
          where: {
            OR: [
              { subscriptionUsers: { some: { userId } } },
              { userIds: { has: userId } },
              ...(companyIds.length ? [{ companyId: { in: companyIds } }] : []),
              {
                company: {
                  userCompanies: {
                    some: {
                      userId,
                    },
                  },
                },
              },
            ],
            ...(organizationId ? { organizationId } : {}),
          },
          include: {
            company: {
              // ✅ directly on subscription — no schema change needed
              include: {
                userCompanies: {
                  where: {
                    status: 'active',
                  },
                },
                companyOrganizations: {
                  include: {
                    organization: {
                      include: {
                        projects: true,
                      },
                    },
                  },
                },
              },
            },
            project: {
              include: {
                userProjects: { include: { user: true } },
              },
            },
            subscriptionUsers: {
              include: { user: true },
            },
          },
        });

      const subscriptionCompanyIds = new Set(
        subscriptions
          .map((subscription) => subscription.companyId)
          .filter((companyId) => companyId !== null && companyId !== undefined),
      );

      const companySubscriptions = activeUserCompanies
        .filter(({ company }) => {
          const status = (company?.subscriptionStatus || '').toLowerCase();
          const plan = (company?.plan || 'free').toLowerCase();

          return (
            company &&
            !subscriptionCompanyIds.has(company.id) &&
            status === 'active' &&
            plan !== 'free'
          );
        })
        .map(({ company }) => this.companyToSubscription(company));

      return [
        ...subscriptions.map((subscription) =>
          this.withCompanyUsage(subscription),
        ),
        ...companySubscriptions,
      ];
    } catch (error) {
      console.error(
        `Error fetching subscriptions for user ${userId}:`,
        error.message,
      );
      throw new Error(
        `Failed to fetch subscriptions for user: ${error.message}`,
      );
    }
  }

  private withCompanyUsage(subscription: any) {
    if (!subscription?.company) {
      return subscription;
    }

    const usage = this.getCompanyUsage(subscription.company);

    return {
      ...subscription,
      projectsCount: usage.projectsCount,
      usersCount: usage.usersCount,
    };
  }

  private companyToSubscription(company: any) {
    const usage = this.getCompanyUsage(company);
    const now = new Date();

    return {
      id: null,
      companyId: company.id,
      projectId: null,
      organizationId: null,
      month: now.getMonth() + 1,
      year: now.getFullYear(),
      plan: company.plan || 'free',
      type: 'company',
      status: company.subscriptionStatus || 'active',
      paymentStatus:
        (company.subscriptionStatus || '').toLowerCase() === 'active'
          ? 'paid'
          : null,
      seats: company.seats || 1,
      billingInterval: 'month',
      currentPeriodStart: null,
      currentPeriodEnd: null,
      price: 0,
      priceTotal: 0,
      amountPaid: null,
      currency: 'TND',
      stripeCustomerId: company.stripeCustomerId || null,
      stripeSessionId: company.stripeSessionId || null,
      billingEmail: company.billingEmail || null,
      billingCountry: company.billingCountry || null,
      userIds: company.userCompanies?.map((uc) => uc.userId) || [],
      company,
      project: null,
      subscriptionUsers: [],
      projectsCount: usage.projectsCount,
      usersCount: usage.usersCount,
      createdAt: company.createdAt,
      updatedAt: company.updatedAt,
    };
  }

  private getCompanyUsage(company: any) {
    const usersCount = company?.userCompanies?.length || 0;
    const projectIds = new Set<number>();

    for (const companyOrganization of company?.companyOrganizations || []) {
      for (const project of companyOrganization.organization?.projects || []) {
        if (project?.id) {
          projectIds.add(project.id);
        }
      }
    }

    return {
      projectsCount: projectIds.size,
      usersCount,
    };
  }

  async findCurrentSubscriptionByUserID(userId: number) {
    if (!userId) throw new Error('User ID is required');

    try {
      const user = await this.prisma.prismaClient.user.findUnique({
        where: { id: userId },
        include: {
          userCompanies: true,
        },
      });

      const companyIds =
        user?.userCompanies?.map((userCompany) => userCompany.companyId) ?? [];

      const subscriptions =
        await this.prisma.prismaClient.subscription.findMany({
          where: {
            OR: [
              { subscriptionUsers: { some: { userId } } },
              { userIds: { has: userId } },
              { companyId: { in: companyIds } },
              {
                company: {
                  userCompanies: {
                    some: {
                      userId,
                    },
                  },
                },
              },
            ],
          },
          include: {
            company: {
              include: {
                userCompanies: {
                  include: {
                    user: true,
                  },
                },
              },
            },
            project: {
              include: {
                userProjects: {
                  include: {
                    user: true,
                  },
                },
              },
            },
            subscriptionUsers: {
              include: {
                user: true,
              },
            },
          },
          orderBy: [{ updatedAt: 'desc' }, { id: 'desc' }],
        });

      if (subscriptions.length === 0) return null;

      const now = new Date();

      const scoreSubscription = (subscription: any) => {
        let score = 0;
        const status = (subscription.status || '').toLowerCase();
        const paymentStatus = (subscription.paymentStatus || '').toLowerCase();
        const plan = (
          subscription.plan ||
          subscription.company?.plan ||
          'free'
        ).toLowerCase();

        if (paymentStatus === 'paid') score += 100;
        if (status === 'active') score += 80;
        if (status === 'paid') score += 70;
        if (status === 'trialing') score += 50;
        if (
          !subscription.currentPeriodEnd ||
          new Date(subscription.currentPeriodEnd) >= now
        ) {
          score += 30;
        }
        if (plan === 'pro') score += 10;

        return score;
      };

      return subscriptions.sort((a, b) => {
        const scoreCompare = scoreSubscription(b) - scoreSubscription(a);
        if (scoreCompare !== 0) return scoreCompare;

        const aEnd = a.currentPeriodEnd
          ? new Date(a.currentPeriodEnd).getTime()
          : 0;
        const bEnd = b.currentPeriodEnd
          ? new Date(b.currentPeriodEnd).getTime()
          : 0;

        return bEnd - aEnd;
      })[0];
    } catch (error) {
      console.error(
        `Error fetching current subscription for user ${userId}:`,
        error.message,
      );
      throw new Error(
        `Failed to fetch current subscription for user: ${error.message}`,
      );
    }
  }

  async findAll(projectId: number, userId: number, organizationId?: number) {
    let filters: Record<string, any> = {};

    if (projectId) {
      filters.projectId = projectId;
      filters.project = {
        userProjects: {
          some: { userId, status: 'accepted' },
        },
      };
    }

    if (organizationId) {
      filters.organizationId = organizationId;
    }

    if (!projectId && !organizationId) {
      filters.project = {
        userProjects: {
          some: { userId, status: 'accepted' },
        },
      };
    }

    const subscriptions = await this.prisma.prismaClient.subscription.findMany({
      where: filters,
      include: {
        company: {
          include: {
            userCompanies: true,
          },
        },
        project: {
          include: {
            userProjects: { include: { user: true } },
          },
        },
        subscriptionUsers: {
          include: { user: true },
        },
      },
    });

    // ✅ DEBUG LOGS
    console.log(`[findAll] total subscriptions found: ${subscriptions.length}`);
    subscriptions.forEach((sub, index) => {
      console.log(
        `[findAll] sub[${index}] id=${sub.id} companyId=${sub.companyId} projectId=${sub.projectId}`,
      );
      console.log(
        `[findAll] sub[${index}] company =>`,
        JSON.stringify(sub.company, null, 2),
      );
      console.log(
        `[findAll] sub[${index}] project?.name =>`,
        sub.project?.name ?? 'null',
      );
    });

    return subscriptions;
  }

  async findOne(id: number) {
    const subscription = await this.prisma.prismaClient.subscription.findUnique(
      {
        where: { id },
        include: {
          project: true,
          organization: true,
          company: true,
        },
      },
    );

    if (!subscription) {
      throw new NotFoundException(`Subscription with ID ${id} not found`);
    }

    // Get user subscriptions for this subscription
    try {
      const userSubscriptions = await this.userSubscriptionService.findAll(
        subscription.id,
      );
    } catch (error) {
      console.error(
        `Error fetching user subscriptions for subscription ${id}:`,
        error.message,
      );
    }

    return subscription;
  }

  async getPaidSubscriptionsByUserId(userId: number) {
    if (!userId) {
      throw new Error('User ID is required');
    }

    try {
      const subscriptions =
        await this.prisma.prismaClient.subscription.findMany({
          where: {
            paymentStatus: 'paid',
            subscriptionUsers: {
              some: {
                userId: userId,
              },
            },
          },
          include: {
            company: {
              include: {
                userCompanies: true,
              },
            },
            project: {
              include: {
                userProjects: {
                  include: {
                    user: true,
                  },
                },
              },
            },
            subscriptionUsers: {
              include: {
                user: true,
              },
            },
          },
        });

      return subscriptions;
    } catch (error) {
      console.error(
        `Error fetching paid subscriptions for user ${userId}:`,
        error.message,
      );
      throw new Error(
        `Failed to fetch paid subscriptions for user: ${error.message}`,
      );
    }
  }

  /**
   * Returns project IDs with month and year from paid subscriptions for a specific user
   */
  async getPaidProjectIdsByUserId(
    userId: number,
  ): Promise<{ projectId: number; month: number; year: number }[]> {
    if (!userId) {
      throw new Error('User ID is required');
    }

    try {
      const subscriptions =
        await this.prisma.prismaClient.subscription.findMany({
          where: {
            paymentStatus: 'paid',
            subscriptionUsers: {
              some: {
                userId: userId,
              },
            },
          },
          select: {
            projectId: true,
            month: true,
            year: true,
          },
        });

      return subscriptions
        .filter((subscription) => subscription.projectId !== null)
        .map((subscription) => ({
          projectId: subscription.projectId!,
          month: subscription.month,
          year: subscription.year,
        }));
    } catch (error) {
      console.error(
        `Error fetching paid project IDs for user ${userId}:`,
        error.message,
      );
      throw new Error(
        `Failed to fetch paid project IDs for user: ${error.message}`,
      );
    }
  }

  async update(id: number, updateSubscriptionDto: UpdateSubscriptionDto) {
    const { userIds, ...rest } = updateSubscriptionDto;

    // Get the current subscription to check for status change
    const currentSubscription =
      await this.prisma.prismaClient.subscription.findUnique({
        where: { id },
      });

    // If userIds are provided, recalculate priceTotal
    if (userIds) {
      // Update the subscription with new priceTotal
      const subscription = await this.prisma.prismaClient.subscription.update({
        where: { id },
        data: {
          ...rest,
          userIds,
          priceTotal: currentSubscription.price * userIds.length,
        },
      });

      // Check if status is being updated to 'paid'
      if (rest.status === 'paid' && currentSubscription.status !== 'paid') {
        // Create payment history record
        await this.paymentHistoryService.create({
          subscriptionId: id,
          amount: subscription.priceTotal,
          paymentMethod: rest.konnectIdPaiment ? 'konnect' : undefined,
          paymentRef: rest.konnectIdPaiment,
          notes: `Payment recorded on ${new Date().toISOString()}`,
        });

        // Send notification to users associated with this subscription
        try {
          if (userIds.length > 0) {
            await this.notificationService.addNotifications(
              userIds,
              'subscription',
              id,
              `Le paiement de votre abonnement pour ${subscription.month}/${subscription.year} a été effectué avec succès.`,
              'success',
              true,
              'Paiement Effectué',
            );
          }
        } catch (error) {
          console.error(
            `Error sending payment notifications for subscription ${id}:`,
            error.message,
          );
        }
      }

      // Update or create subscription users
      if (userIds && userIds.length > 0) {
        // Delete existing subscription users not in the new list
        await this.prisma.prismaClient.subscriptionUser.deleteMany({
          where: {
            subscriptionId: id,
            userId: { notIn: userIds },
          },
        });

        // Get existing subscription users
        const existingUsers =
          await this.prisma.prismaClient.subscriptionUser.findMany({
            where: { subscriptionId: id },
            select: { userId: true },
          });
        const existingUserIds = existingUsers.map((user) => user.userId);

        // Update existing subscription users to set isPaid to true
        if (existingUserIds.length > 0) {
          await this.prisma.prismaClient.subscriptionUser.updateMany({
            where: {
              subscriptionId: id,
              userId: { in: existingUserIds },
            },
            data: { isPaid: true },
          });
        }

        // Create new subscription users for users not already associated
        const newUserIds = userIds.filter(
          (userId) => !existingUserIds.includes(userId),
        );

        if (newUserIds.length > 0) {
          await this.prisma.prismaClient.subscriptionUser.createMany({
            data: newUserIds.map((userId) => ({
              userId,
              subscriptionId: id,
              isPaid: true,
            })),
            skipDuplicates: true,
          });
        }
      }

      return subscription;
    }

    // If no userIds provided, just update the subscription
    const updatedSubscription =
      await this.prisma.prismaClient.subscription.update({
        where: { id },
        data: rest,
      });

    // Check if status is being updated to 'paid' without userIds update
    if (rest.status === 'paid' && currentSubscription.status !== 'paid') {
      // Create payment history record
      await this.paymentHistoryService.create({
        subscriptionId: id,
        amount: updatedSubscription.priceTotal,
        paymentMethod: rest.konnectIdPaiment ? 'konnect' : undefined,
        paymentRef: rest.konnectIdPaiment,
        notes: `Payment recorded on ${new Date().toISOString()}`,
      });

      // Send notification to users associated with this subscription
      try {
        const userSubscriptions =
          await this.userSubscriptionService.findAll(id);
        const userIds = userSubscriptions.map((us) => us.userId);

        if (userIds.length > 0) {
          await this.notificationService.addNotifications(
            userIds,
            'subscription',
            id,
            `Le paiement de votre abonnement pour ${updatedSubscription.month}/${updatedSubscription.year} a été effectué avec succès.`,
            'success',
            true,
            'Paiement Effectué',
          );
        }
      } catch (error) {
        console.error(
          `Error sending payment notifications for subscription ${id}:`,
          error.message,
        );
      }
    }

    return updatedSubscription;
  }

  async remove(id: number) {
    // First check if the subscription exists
    const subscription = await this.prisma.prismaClient.subscription.findUnique(
      {
        where: { id },
      },
    );

    if (!subscription) {
      throw new NotFoundException(`Subscription with ID ${id} not found`);
    }

    // Get all user subscriptions for this subscription to delete them
    try {
      const userSubscriptions = await this.userSubscriptionService.findAll(id);

      // Delete all user subscriptions
      for (const userSub of userSubscriptions) {
        await this.userSubscriptionService.remove(userSub.id);
      }
    } catch (error) {
      console.error(
        `Error removing user subscriptions for subscription ${id}:`,
        error.message,
      );
    }

    // Then delete the subscription
    return this.prisma.prismaClient.subscription.delete({
      where: { id },
    });
  }

  async printInvoice(
    id: number,
  ): Promise<{ pdfBuffer: Buffer; fileName: string }> {
    try {
      // Find the subscription with project details
      const subscription =
        await this.prisma.prismaClient.subscription.findUnique({
          where: { id },
          include: {
            project: {
              include: {
                userProjects: {
                  include: {
                    user: true,
                  },
                },
              },
            },
          },
        });

      if (!subscription) {
        throw new NotFoundException(`Subscription with ID ${id} not found`);
      }

      // Get payment details from Konnect if konnectIdPaiment exists
      let paymentDetails = null;
      if (subscription.konnectIdPaiment) {
        try {
          const response = await axios.get(
            `https://api.sandbox.konnect.network/api/v2/payments/${subscription.konnectIdPaiment}`,
            {
              headers: {
                Accept: 'application/json',
                'x-api-key': process.env.KONNECT_API_KEY, // Make sure to add this to your .env file
              },
            },
          );

          // The response has a nested 'payment' property that contains all the details
          if (response.data && response.data.payment) {
            paymentDetails = response.data.payment;
            console.log(
              'Payment details fetched successfully:',
              paymentDetails,
            );
          } else {
            console.log('Unexpected response structure:', response.data);
          }
        } catch (error) {
          console.error(
            'Error fetching Konnect payment details:',
            error.message,
          );
        }
      }

      // Generate unique filename (for Content-Disposition header)
      const fileName = `invoice_${subscription.id}_${Date.now()}.pdf`;

      // Create PDF document
      const doc = new PDFDocument({
        size: 'A4',
        margin: 50,
        info: {
          Title: `Facture - ${subscription.project?.name || 'Abonnement'} - ${subscription.month}/${subscription.year}`,
          Author: 'Project PI Construction',
        },
      });

      // Collect PDF data in memory buffer instead of writing to file
      const chunks: Buffer[] = [];
      doc.on('data', (chunk) => chunks.push(chunk));

      // ========== ENHANCED HEADER DESIGN ==========
      // Modern gradient header background
      doc.rect(0, 0, doc.page.width, 180).fill('#1a365d'); // Deep blue base

      // Add subtle gradient effect with overlapping rectangles
      doc.rect(0, 0, doc.page.width, 180).fillOpacity(0.9).fill('#2d5a87');
      doc.rect(0, 140, doc.page.width, 40).fillOpacity(0.7).fill('#2d5a87');

      // Reset opacity for text
      doc.fillOpacity(1);

      // Company branding section with modern typography
      doc
        .fillColor('#ffffff')
        .fontSize(28)
        .font('Helvetica-Bold')
        .text('Project PI', 60, 55);

      // Elegant subtitle with refined spacing
      doc
        .fontSize(13)
        .font('Helvetica')
        .fillColor('#e2e8f0')
        .text('Gestion Professionnelle de Construction', 60, 90);

      // Contact information with improved hierarchy
      doc
        .fontSize(11)
        .fillColor('#cbd5e0')
        .text('Tunisie', 60, 115)
        .text('contact@projectpi.com', 60, 130)
        .text('+216 XX XXX XXX', 60, 145);

      // Professional invoice details box
      const invoiceBoxX = 380;
      const invoiceBoxY = 45;
      const invoiceBoxWidth = 160;
      const invoiceBoxHeight = 110;

      // White invoice info box with shadow effect
      doc
        .rect(
          invoiceBoxX - 2,
          invoiceBoxY - 2,
          invoiceBoxWidth + 4,
          invoiceBoxHeight + 4,
        )
        .fillOpacity(0.1)
        .fill('#000000'); // Shadow

      doc
        .rect(invoiceBoxX, invoiceBoxY, invoiceBoxWidth, invoiceBoxHeight)
        .fillOpacity(1)
        .fill('#ffffff');

      // Invoice header with accent color
      doc.rect(invoiceBoxX, invoiceBoxY, invoiceBoxWidth, 35).fill('#e53e3e');

      doc
        .fillColor('#ffffff')
        .fontSize(18)
        .font('Helvetica-Bold')
        .text('FACTURE', invoiceBoxX + 15, invoiceBoxY + 12);

      // Invoice details with clean typography
      doc
        .fillColor('#2d3748')
        .fontSize(10)
        .font('Helvetica-Bold')
        .text(
          `N° ${subscription.id.toString().padStart(6, '0')}`,
          invoiceBoxX + 15,
          invoiceBoxY + 50,
        )
        .font('Helvetica')
        .text(
          `Date: ${new Date().toLocaleDateString('fr-FR')}`,
          invoiceBoxX + 15,
          invoiceBoxY + 68,
        )
        .text(
          `Échéance: ${new Date().toLocaleDateString('fr-FR')}`,
          invoiceBoxX + 15,
          invoiceBoxY + 86,
        );

      // ========== ENHANCED BILLING SECTION ==========
      const billingTop = 200;

      // Client information card with modern styling
      doc.rect(50, billingTop, 240, 120).fillAndStroke('#f7fafc', '#e2e8f0');

      // Client header with accent
      doc.rect(50, billingTop, 240, 40).fill('#4299e1');

      doc
        .fillColor('#ffffff')
        .fontSize(14)
        .font('Helvetica-Bold')
        .text('FACTURÉ À', 65, billingTop + 15);

      // Find the project owner or first user
      const projectUser =
        subscription.project?.userProjects?.find((up) => up.role === 'owner') ||
        subscription.project?.userProjects?.[0];

      // Client details with improved spacing
      doc.fillColor('#2d3748').fontSize(12).font('Helvetica-Bold');

      if (projectUser?.user) {
        doc
          .text(
            `${projectUser.user.firstname || ''} ${projectUser.user.lastname || ''}`,
            65,
            billingTop + 55,
          )
          .fontSize(11)
          .font('Helvetica')
          .fillColor('#4a5568')
          .text(`Email: ${projectUser.user.email || ''}`, 65, billingTop + 75)
          .text(
            `Tel: ${projectUser.user.phone || 'Non specifie'}`,
            65,
            billingTop + 92,
          );
      } else {
        doc.text('Informations client non disponibles', 65, billingTop + 55);
      }

      // Project information card
      doc.rect(310, billingTop, 240, 120).fillAndStroke('#f0fff4', '#68d391');

      // Project header
      doc.rect(310, billingTop, 240, 40).fill('#48bb78');

      doc
        .fillColor('#ffffff')
        .fontSize(14)
        .font('Helvetica-Bold')
        .text('DÉTAILS DU PROJET', 325, billingTop + 15);

      // Project details
      doc
        .fillColor('#2d3748')
        .fontSize(12)
        .font('Helvetica-Bold')
        .text(
          `${subscription.project?.name || 'Projet non specifie'}`,
          325,
          billingTop + 55,
        )
        .fontSize(11)
        .font('Helvetica')
        .fillColor('#4a5568')
        .text(
          `Periode: ${subscription.month}/${subscription.year}`,
          325,
          billingTop + 75,
        )
        .text(`Statut: ${subscription.status || 'N/A'}`, 325, billingTop + 92);

      // ========== ENHANCED SERVICES TABLE ==========
      const tableTop = 350;

      // Professional table header
      doc.rect(50, tableTop, 500, 45).fill('#2d3748');

      doc
        .fillColor('#ffffff')
        .fontSize(14)
        .font('Helvetica-Bold')
        .text('DESCRIPTION DU SERVICE', 70, tableTop + 18)
        .text('MONTANT', 440, tableTop + 18);

      // Initialize variables for payment data
      let paymentAmount = 0;
      let serviceFee = 0;

      // Get payment amount and fee from JSON if available
      if (paymentDetails) {
        console.log('Payment details found:', JSON.stringify(paymentDetails));

        // Get main payment amount - ensure it's a number and convert from millimes
        if (paymentDetails.amount) {
          paymentAmount = Number(paymentDetails.amount) / 1000; // Convert from millimes to dinars
          console.log('Payment amount set to:', paymentAmount);
        } else {
          console.log('No payment amount found in paymentDetails');
        }

        // Get fee from transaction if available
        if (
          paymentDetails.transactions &&
          paymentDetails.transactions.length > 0
        ) {
          const transaction = paymentDetails.transactions[0];
          console.log('Transaction found:', JSON.stringify(transaction));

          if (transaction.totalFee) {
            serviceFee = Number(transaction.totalFee) / 1000; // Convert from millimes to dinars
            console.log('Service fee set to:', serviceFee);
          } else {
            console.log('No totalFee found in transaction');
          }
        } else {
          console.log('No transactions found in paymentDetails');
        }
      } else {
        // Fallback to subscription price if no payment details
        console.log(
          'No payment details found, falling back to subscription price',
        );
        paymentAmount = subscription.price
          ? parseFloat(subscription.price.toString())
          : 0;
      }

      // Service line with alternating row colors
      const serviceRowTop = tableTop + 45;
      doc.rect(50, serviceRowTop, 500, 40).fill('#f8fafc');

      doc
        .fillColor('#2d3748')
        .fontSize(12)
        .font('Helvetica')
        .text(
          `Abonnement mensuel - ${subscription.month}/${subscription.year}`,
          70,
          serviceRowTop + 15,
        )
        .font('Helvetica-Bold')
        .text(`${paymentAmount.toFixed(3)} TND`, 440, serviceRowTop + 15);

      // Fee line if payment details exist
      const feeRowTop = serviceRowTop + 40;
      if (
        paymentDetails &&
        paymentDetails.transactions &&
        paymentDetails.transactions.length > 0
      ) {
        doc.rect(50, feeRowTop, 500, 40).fill('#ffffff');

        doc
          .fillColor('#718096')
          .fontSize(11)
          .font('Helvetica')
          .text('Frais de service et traitement (Konnect)', 70, feeRowTop + 15)
          .font('Helvetica-Bold')
          .text(`${serviceFee.toFixed(3)} TND`, 440, feeRowTop + 15);
      }

      // Calculate the total with service fee
      const totalAmount = paymentAmount + serviceFee;

      // Professional total section
      const totalTop =
        paymentDetails &&
          paymentDetails.transactions &&
          paymentDetails.transactions.length > 0
          ? feeRowTop + 50
          : serviceRowTop + 50;

      // Total background with gradient
      doc.rect(300, totalTop, 250, 60).fill('#1a365d');

      // Accent border
      doc.rect(300, totalTop, 250, 5).fill('#e53e3e');

      // Total text with enhanced styling
      doc
        .fillColor('#ffffff')
        .fontSize(16)
        .font('Helvetica-Bold')
        .text('TOTAL À PAYER', 320, totalTop + 20)
        .fontSize(20)
        .text(`${totalAmount.toFixed(3)} TND`, 320, totalTop + 38);

      // ========== ENHANCED PAYMENT SECTION ==========
      if (paymentDetails) {
        const paymentSectionTop = totalTop + 80;

        // Modern payment receipt card
        doc
          .rect(50, paymentSectionTop, 500, 170)
          .fillAndStroke('#f0fff4', '#48bb78');

        // Payment header with icon-style design
        doc.rect(50, paymentSectionTop, 500, 45).fill('#38a169');

        doc
          .fillColor('#ffffff')
          .fontSize(16)
          .font('Helvetica-Bold')
          .text('PAIEMENT CONFIRME', 70, paymentSectionTop + 16);

        // Payment grid layout
        const paymentInfoTop = paymentSectionTop + 60;

        doc
          .fillColor('#2d3748')
          .fontSize(11)
          .font('Helvetica-Bold')
          .text('Référence de paiement:', 70, paymentInfoTop)
          .font('Helvetica')
          .fillColor('#4a5568')
          .text(`${paymentDetails.orderId || 'N/A'}`, 70, paymentInfoTop + 15);

        doc
          .fillColor('#2d3748')
          .font('Helvetica-Bold')
          .text('Date de transaction:', 320, paymentInfoTop)
          .font('Helvetica')
          .fillColor('#4a5568')
          .text(
            `${new Date(paymentDetails.createdAt).toLocaleDateString('fr-FR')}`,
            320,
            paymentInfoTop + 15,
          );

        if (
          paymentDetails.transactions &&
          paymentDetails.transactions.length > 0
        ) {
          const transaction = paymentDetails.transactions[0];

          doc
            .fillColor('#2d3748')
            .font('Helvetica-Bold')
            .text('Méthode de paiement:', 70, paymentInfoTop + 40)
            .font('Helvetica')
            .fillColor('#4a5568')
            .text(
              transaction.method === 'bank_card'
                ? 'Carte bancaire'
                : transaction.method,
              70,
              paymentInfoTop + 55,
            );

          if (transaction.extSenderInfo && transaction.extSenderInfo.pan) {
            doc
              .fillColor('#2d3748')
              .font('Helvetica-Bold')
              .text('Carte utilisée:', 320, paymentInfoTop + 40)
              .font('Helvetica')
              .fillColor('#4a5568')
              .text(
                `${transaction.extSenderInfo.pan}`,
                320,
                paymentInfoTop + 55,
              );
          }
        }

        // Customer info if available
        if (paymentDetails.paymentDetails) {
          const details = paymentDetails.paymentDetails;
          if (details.name || details.email) {
            doc
              .fillColor('#2d3748')
              .font('Helvetica-Bold')
              .text('Informations client:', 70, paymentInfoTop + 80);

            if (details.name) {
              doc
                .font('Helvetica')
                .fillColor('#4a5568')
                .text(`${details.name}`, 70, paymentInfoTop + 95);
            }
            if (details.email) {
              doc.text(`${details.email}`, 320, paymentInfoTop + 95);
            }
          }
        }

        // Payment status badge
        doc.rect(420, paymentSectionTop + 105, 100, 25).fill('#38a169');

        doc
          .fillColor('#ffffff')
          .fontSize(12)
          .font('Helvetica-Bold')
          .text('PAYÉ', 460, paymentSectionTop + 112);
      }

      // Finalize PDF
      doc.end();

      // Return when the PDF is fully generated
      return new Promise((resolve, reject) => {
        doc.on('end', () => {
          // Concatenate all chunks into a single buffer
          const pdfBuffer = Buffer.concat(chunks);
          resolve({
            pdfBuffer,
            fileName,
          });
        });
        doc.on('error', reject);
      });
    } catch (error) {
      console.error('Error generating invoice:', error);
      throw error;
    }
  }

  /**
   * Update subscription with payment completion and payment history creation
   * Finds subscription by month, year, and project ID, then updates it with payment info
   * @param subscriptionUpdate Single subscription update data
   * @returns Updated subscription with payment history
   */
  async updateSubscriptionsWithPayment(subscriptionUpdate: {
    userId: number;
    projectId?: number;
    organizationId?: number;
    companyId?: number;
    month: number;
    year: number;
    isPaidComplete: boolean;
    nbStakeholderPaid?: number;
    paymentMethod?: string;
    paymentRef?: string;
    notes?: string;
  }) {
    try {
      if (
        !subscriptionUpdate.projectId &&
        !subscriptionUpdate.organizationId &&
        !subscriptionUpdate.companyId
      ) {
        throw new Error(
          'Either projectId, organizationId or companyId must be provided',
        );
      }

      const whereClause: Record<string, any> = {
        month: subscriptionUpdate.month,
        year: subscriptionUpdate.year,
      };

      if (subscriptionUpdate.projectId) {
        whereClause.projectId = subscriptionUpdate.projectId;
      }

      if (subscriptionUpdate.organizationId) {
        whereClause.organizationId = subscriptionUpdate.organizationId;
      }

      if (subscriptionUpdate.companyId) {
        whereClause.companyId = subscriptionUpdate.companyId;
      }

      const currentSubscription =
        await this.prisma.prismaClient.subscription.findFirst({
          where: whereClause,
          include: {
            subscriptionUsers: {
              include: {
                user: true,
              },
            },
            project: true,
            company: true,
          },
        });

      if (!currentSubscription) {
        throw new Error(
          'Subscription not found for the specified filters, month, and year',
        );
      }

      const config = await this.configService.findFirst();
      const pricePerUser = config.priceSubscription;
      const totalPrice = pricePerUser;

      const updatedSubscription =
        await this.prisma.prismaClient.subscription.update({
          where: { id: currentSubscription.id },
          data: {
            status: subscriptionUpdate.isPaidComplete ? 'paid' : 'pending',
            priceTotal: totalPrice,
            konnectIdPaiment: subscriptionUpdate.paymentRef,
          },
          include: {
            project: true,
            company: true,
            subscriptionUsers: {
              include: {
                user: true,
              },
            },
          },
        });

      const existingSubscriptionUser =
        await this.prisma.prismaClient.subscriptionUser.findFirst({
          where: {
            subscriptionId: currentSubscription.id,
            userId: subscriptionUpdate.userId,
          },
        });

      if (existingSubscriptionUser) {
        await this.prisma.prismaClient.subscriptionUser.update({
          where: { id: existingSubscriptionUser.id },
          data: {
            isPaid: subscriptionUpdate.isPaidComplete,
            updatedAt: new Date(),
          },
        });
      } else {
        await this.userSubscriptionService.create({
          userId: subscriptionUpdate.userId,
          subscriptionId: currentSubscription.id,
          isPaid: subscriptionUpdate.isPaidComplete,
        });
      }

      let paymentHistory = null;

      if (subscriptionUpdate.isPaidComplete) {
        paymentHistory = await this.paymentHistoryService.create({
          subscriptionId: currentSubscription.id,
          amount: totalPrice,
          paymentMethod: subscriptionUpdate.paymentMethod || 'manual',
          paymentRef: subscriptionUpdate.paymentRef,
          notes:
            subscriptionUpdate.notes ||
            `Payment processed on ${new Date().toISOString()} for ${subscriptionUpdate.month}/${subscriptionUpdate.year}`,
        });

        try {
          await this.notificationService.addNotifications(
            [subscriptionUpdate.userId],
            'subscription',
            currentSubscription.id,
            `Le paiement de votre abonnement pour ${subscriptionUpdate.month}/${subscriptionUpdate.year} a été effectué avec succès.`,
            'success',
            true,
            'Paiement Effectué',
          );
        } catch (notificationError) {
          console.error(
            `Error sending payment notification for subscription ${currentSubscription.id}:`,
            notificationError.message,
          );
        }
      }

      if (
        subscriptionUpdate.projectId &&
        subscriptionUpdate.nbStakeholderPaid
      ) {
        await this.prisma.prismaClient.project.update({
          where: { id: subscriptionUpdate.projectId },
          data: {
            stakeholderPaid: {
              increment: subscriptionUpdate.nbStakeholderPaid,
            },
          },
        });
      }

      return {
        subscription: updatedSubscription,
        paymentHistory,
        stakeholderCountUpdated:
          subscriptionUpdate.isPaidComplete &&
            currentSubscription.status !== 'paid' &&
            subscriptionUpdate.nbStakeholderPaid
            ? subscriptionUpdate.nbStakeholderPaid
            : 0,
        success: true,
      };
    } catch (error) {
      console.error(
        `Error updating subscription for ${subscriptionUpdate.projectId
          ? 'project ' + subscriptionUpdate.projectId
          : subscriptionUpdate.companyId
            ? 'company ' + subscriptionUpdate.companyId
            : 'organization ' + subscriptionUpdate.organizationId
        }, month ${subscriptionUpdate.month}, year ${subscriptionUpdate.year}:`,
        error,
      );

      throw new Error(`Failed to update subscription: ${error.message}`);
    }
  }

  /**
   * Bulk update subscriptions with payment information
   * @param subscriptionUpdates Array of subscription updates
   * @returns Results of the bulk update operation
   */
  async bulkUpdateSubscriptionsWithPayment(
    subscriptionUpdates: Array<{
      userIds: number[];
      projectId?: number;
      organizationId?: number;
      companyId?: number;
      month: number;
      year: number;
      isPaidComplete: boolean;
      paymentMethod?: string;
      paymentRef?: string;
      notes?: string;
    }>,
  ) {
    const results = {
      success: 0,
      error: 0,
      details: [],
    };

    for (const update of subscriptionUpdates) {
      try {
        if (!update.projectId && !update.organizationId && !update.companyId) {
          throw new Error(
            'Either projectId, organizationId or companyId must be provided',
          );
        }

        const whereClause: Record<string, any> = {
          month: update.month,
          year: update.year,
        };

        if (update.projectId) {
          whereClause.projectId = update.projectId;
        }

        if (update.organizationId) {
          whereClause.organizationId = update.organizationId;
        }

        if (update.companyId) {
          whereClause.companyId = update.companyId;
        }

        const subscription =
          await this.prisma.prismaClient.subscription.findFirst({
            where: whereClause,
            include: {
              company: true,
              project: true,
            },
          });

        if (!subscription) {
          throw new Error(
            `Subscription not found for ${update.projectId
              ? 'project ' + update.projectId
              : update.companyId
                ? 'company ' + update.companyId
                : 'organization ' + update.organizationId
            } in ${update.month}/${update.year}`,
          );
        }

        const status = update.isPaidComplete ? 'paid' : 'pending';

        const updatedSubscription =
          await this.prisma.prismaClient.subscription.update({
            where: { id: subscription.id },
            data: {
              status,
              userIds: update.userIds,
              priceTotal: subscription.price * update.userIds.length,
            },
            include: {
              company: true,
              project: true,
              subscriptionUsers: {
                include: {
                  user: true,
                },
              },
            },
          });

        if (update.userIds && update.userIds.length > 0) {
          await this.prisma.prismaClient.subscriptionUser.deleteMany({
            where: {
              subscriptionId: subscription.id,
              userId: {
                notIn: update.userIds,
              },
            },
          });

          const existingUsers =
            await this.prisma.prismaClient.subscriptionUser.findMany({
              where: {
                subscriptionId: subscription.id,
              },
              select: {
                userId: true,
              },
            });

          const existingUserIds = existingUsers.map((user) => user.userId);

          if (existingUserIds.length > 0 && update.isPaidComplete) {
            await this.prisma.prismaClient.subscriptionUser.updateMany({
              where: {
                subscriptionId: subscription.id,
                userId: {
                  in: existingUserIds,
                },
              },
              data: {
                isPaid: true,
              },
            });
          }

          const newUserIds = update.userIds.filter(
            (userId) => !existingUserIds.includes(userId),
          );

          if (newUserIds.length > 0) {
            await this.prisma.prismaClient.subscriptionUser.createMany({
              data: newUserIds.map((userId) => ({
                userId,
                subscriptionId: subscription.id,
                isPaid: update.isPaidComplete,
              })),
              skipDuplicates: true,
            });
          }
        }

        let paymentHistory = null;

        if (update.isPaidComplete) {
          paymentHistory = await this.paymentHistoryService.create({
            subscriptionId: subscription.id,
            amount: updatedSubscription.priceTotal,
            paymentMethod: update.paymentMethod || 'manual',
            paymentRef: update.paymentRef,
            notes:
              update.notes ||
              `Payment processed on ${new Date().toISOString()} for ${update.month}/${update.year}`,
          });

          try {
            await this.notificationService.addNotifications(
              update.userIds,
              'subscription',
              subscription.id,
              `Le paiement de votre abonnement pour ${update.month}/${update.year} a été effectué avec succès.`,
              'success',
              true,
              'Paiement Effectué',
            );
          } catch (notificationError) {
            console.error(
              `Error sending payment notification for subscription ${subscription.id}:`,
              notificationError.message,
            );
          }

          if (update.projectId) {
            await this.prisma.prismaClient.project.update({
              where: {
                id: update.projectId,
              },
              data: {
                stakeholderPaid: {
                  increment: update.userIds.length,
                },
              },
            });
          }
        }

        results.success++;
        results.details.push({
          subscription: updatedSubscription,
          paymentHistory,
          stakeholderCountUpdated:
            update.isPaidComplete && update.projectId
              ? update.userIds.length
              : 0,
          success: true,
        });
      } catch (error) {
        console.error('Error updating subscription:', error);

        results.error++;
        results.details.push({
          error: error.message,
          update,
          success: false,
        });
      }
    }

    return results;
  }

  async getRenewalData(subscriptionId: number, currentUser?: any) {
    const subscription = await this.prisma.prismaClient.subscription.findUnique(
      {
        where: { id: subscriptionId },
        include: {
          company: {
            include: {
              userCompanies: {
                include: {
                  user: true,
                },
              },
            },
          },
          subscriptionUsers: {
            include: {
              user: true,
            },
          },
        },
      },
    );

    if (!subscription) {
      throw new NotFoundException('Subscription not found');
    }

    const ownerRelation = subscription.company?.userCompanies?.find(
      (uc) => uc.role === 'owner',
    );

    const subscriptionUser = subscription.subscriptionUsers?.[0]?.user;

    const owner = ownerRelation?.user || subscriptionUser || currentUser;

    if (!owner) {
      throw new NotFoundException('User not found for renewal');
    }

    return {
      subscriptionId: subscription.id,
      companyId: subscription.companyId,
      companyName: subscription.company?.name,

      user: {
        id: owner.id,
        firstname: owner.firstname,
        lastname: owner.lastname,
        function: owner.function,
        email: owner.email,
        phone: owner.phone,
      },

      subscription: {
        id: subscription.id,
        plan: subscription.plan,
        type: subscription.type,
        status: subscription.status,
        seats: subscription.seats,
        billingInterval: subscription.billingInterval,
        stripeCustomerId:
          subscription.stripeCustomerId ||
          subscription.company?.stripeCustomerId,
      },
    };
  }

  async confirmRenewal(subscriptionId: number, data: any) {
    const now = new Date();
    const currentPeriodEnd = new Date(now);
    currentPeriodEnd.setMonth(currentPeriodEnd.getMonth() + 1);

    const updated = await this.prisma.prismaClient.subscription.update({
      where: { id: subscriptionId },
      data: {
        plan: data.plan || 'pro',
        type: data.type || 'stripe',
        status: data.status || 'active',
        paymentStatus: data.paymentStatus || 'paid',
        paymentDate: data.paymentDate ? new Date(data.paymentDate) : now,

        currentPeriodStart: data.currentPeriodStart
          ? new Date(data.currentPeriodStart)
          : now,

        currentPeriodEnd: data.currentPeriodEnd
          ? new Date(data.currentPeriodEnd)
          : currentPeriodEnd,

        billingInterval: data.billingInterval || 'month',

        stripeSessionId: data.stripeSessionId || null,
        stripeSubscriptionId: data.stripeSubscriptionId || null,
        stripeCustomerId: data.stripeCustomerId || undefined,
        stripeInvoiceId: data.stripeInvoiceId || null,
        stripePaymentIntentId: data.stripePaymentIntentId || null,
        stripePriceId: data.stripePriceId || null,

        amountPaid: data.amountPaid ?? undefined,
        priceTotal: data.priceTotal ?? undefined,
        price: data.pricePerSeat ?? undefined,
        currency: data.currency || 'TND',
      },
    });

    await this.prisma.prismaClient.company.update({
      where: { id: updated.companyId },
      data: {
        plan: 'pro',
        subscriptionStatus: 'active',
        stripeCustomerId: updated.stripeCustomerId || undefined,
        stripeSessionId: updated.stripeSessionId || undefined,
      },
    });

    return {
      statusCode: 200,
      data: updated,
    };
  }

  async findSubscriptionsByProjectCompany(
    projectId: number,
    companyId?: number,
  ) {
    if (!projectId) {
      throw new Error('Project ID is required');
    }

    try {
      const subscriptions =
        await this.prisma.prismaClient.subscription.findMany({
          where: {
            projectId,
            ...(companyId !== undefined ? { companyId } : {}),
          },
          include: {
            company: {
              include: {
                userCompanies: true,
              },
            },
            project: {
              include: {
                userProjects: {
                  include: {
                    user: true,
                  },
                },
              },
            },
            subscriptionUsers: {
              include: {
                user: true,
              },
            },
          },
        });

      return subscriptions;
    } catch (error) {
      console.error(
        `Error fetching subscriptions for project ${projectId} and company ${companyId}:`,
        error.message,
      );
      throw new Error(
        `Failed to fetch subscriptions for project/company: ${error.message}`,
      );
    }
  }

  async findSubscriptionsByCompany(companyId: number) {
    if (!companyId) {
      throw new Error('Company ID is required');
    }

    try {
      const subscriptions =
        await this.prisma.prismaClient.subscription.findMany({
          where: {
            companyId,
          },
          include: {
            company: true,
            subscriptionUsers: {
              include: {
                user: {
                  select: {
                    id: true,
                    firstname: true,
                    lastname: true,
                    email: true,
                  },
                },
              },
            },
          },
          orderBy: {
            id: 'desc',
          },
        });

      return subscriptions;
    } catch (error) {
      console.error(
        `Error fetching subscriptions for company ${companyId}:`,
        error.message,
      );
      throw new Error(
        `Failed to fetch subscriptions for company: ${error.message}`,
      );
    }
  }

  async findSubscriptionsByUserCompanyID(userId: number, companyId?: number) {
    if (!userId) {
      throw new Error('User ID is required');
    }

    try {
      const subscriptions =
        await this.prisma.prismaClient.subscription.findMany({
          where: {
            ...(companyId ? { companyId } : {}),
            OR: [
              {
                subscriptionUsers: {
                  some: {
                    userId,
                  },
                },
              },
              {
                userIds: {
                  has: userId,
                },
              },
              {
                company: {
                  userCompanies: {
                    some: {
                      userId,
                    },
                  },
                },
              },
            ],
          },
          include: {
            company: {
              include: {
                userCompanies: {
                  include: {
                    user: true,
                  },
                },
              },
            },
            project: {
              include: {
                userProjects: {
                  include: {
                    user: true,
                  },
                },
              },
            },
            subscriptionUsers: {
              include: {
                user: true,
              },
            },
          },
        });

      return subscriptions;
    } catch (error) {
      console.error(
        `Error fetching subscriptions for user ${userId} and company ${companyId}:`,
        error.message,
      );
      throw new Error(
        `Failed to fetch subscriptions for user/company: ${error.message}`,
      );
    }
  }

  async findAllByCompany(
    projectId: number,
    userId: number,
    companyId?: number,
  ) {
    const filters: Record<string, any> = {};

    if (projectId) {
      filters.projectId = projectId;
      filters.project = {
        userProjects: {
          some: {
            userId,
            status: 'accepted',
          },
        },
      };
    }

    if (companyId) {
      filters.companyId = companyId;
    }

    if (!projectId && !companyId) {
      filters.project = {
        userProjects: {
          some: {
            userId,
            status: 'accepted',
          },
        },
      };
    }

    const subscriptions = await this.prisma.prismaClient.subscription.findMany({
      where: filters,
      include: {
        company: {
          include: {
            userCompanies: true,
          },
        },
        project: {
          include: {
            userProjects: {
              include: {
                user: true,
              },
            },
          },
        },
        subscriptionUsers: {
          include: {
            user: true,
          },
        },
      },
    });

    return subscriptions;
  }


  async createRenewalCheckoutSession(subscriptionId: number) {
    const renewalData = await this.getRenewalData(subscriptionId);

    const response = await axios.post(
      `${process.env.SITE_VITRINE_URL}/api/create-renewal-checkout-session`,
      {
        subscriptionId,
        renewalData,
        successUrl: `${process.env.DASHBOARD_URL}/#/payment-success?subscriptionId=${subscriptionId}`,
        cancelUrl: `${process.env.DASHBOARD_URL}/#/abonnements`,
      },
      {
        headers: {
          'Content-Type': 'application/json',
          'x-internal-secret': process.env.INTERNAL_API_SECRET,
        },
        timeout: 15000,
      },
    );

    return {
      url: response.data.url,
    };
  }
}
