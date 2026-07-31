import {
  Injectable,
  BadRequestException,
  ForbiddenException,
} from '@nestjs/common';
import { CreateProjectDto } from './dto/create-project.dto';
import { UpdateProjectDto } from './dto/update-project.dto';
import { PrismaService } from '../prisma/prisma.service';
import { format } from 'date-fns';
import { fr } from 'date-fns/locale';
import { WinstonLogger } from 'src/winston-logger.config';
import { NotificationService } from 'src/notification/notification.service';
import { MailService } from '../mail/mail.service';
import { ConfigService } from '../config/config.service';
import { FolderService } from '../folder/folder.service';

function getMonthsInRange(
  startDate,
  endDate,
  projectId,
  priceSubscription,
  organizationId?: number,
) {
  const start = new Date(startDate);
  const end = new Date(endDate);
  const result = [];

  // Create a current date pointer starting from the first day of the start month
  const current = new Date(start.getFullYear(), start.getMonth(), 1);
  const endOfRange = new Date(end.getFullYear(), end.getMonth(), 1);

  while (current <= endOfRange) {
    const year = current.getFullYear();
    const month = current.getMonth() + 1; // Convert to 1-based month

    // Check if this month should be included based on the actual dates
    const monthStart = new Date(year, month - 1, 1); // First day of current month
    const monthEnd = new Date(year, month, 0); // Last day of current month

    // Include the month if:
    // 1. The start date is in this month or before this month
    // 2. The end date is in this month or after this month
    const shouldInclude = start <= monthEnd && end >= monthStart;

    if (shouldInclude) {
      result.push({
        projectId,
        organizationId,
        status: 'unpaid',
        year,
        month: Number(month.toString().padStart(2, '0')),
        price: priceSubscription,
      });
    }

    // Move to next month
    current.setMonth(current.getMonth() + 1);
  }

  return result;
}

const PROJECT_MANAGER_ROLES = new Set([
  'owner',
  'chef_de_projet',
  'chef de projet',
]);

function normalizeRole(role?: string | null): string {
  return (role ?? '').trim().toLowerCase();
}

function normalizeUserProjectStatus(
  status?: string | null,
  fallback = 'active',
): string {
  const normalized = (status ?? fallback).trim().toLowerCase();
  return normalized === 'accepted' ? 'active' : normalized;
}

const ACTIVE_USER_PROJECT_STATUSES = ['active', 'accepted'];

function activeUserProjectStatusFilter() {
  return { in: ACTIVE_USER_PROJECT_STATUSES };
}

function visibleUserProjectFilter(userId: number) {
  return {
    userId,
    OR: [
      { status: null },
      { status: { not: 'rejected' } },
    ],
  };
}

function groupUserProjectPermissions(permissions: any[] = []) {
  const grouped = new Map<string, any>();

  for (const permission of permissions) {
    const key = `${permission.projectId}:${permission.userId}`;
    const existing =
      grouped.get(key) ??
      {
        projectId: permission.projectId,
        userId: permission.userId,
        permissionSlugs: [],
      };

    if (permission.permissionSlug) {
      existing.permissionSlugs.push(permission.permissionSlug);
    }

    grouped.set(key, existing);
  }

  return Array.from(grouped.values());
}

export function parseProjectDate(
  value: string | null | undefined,
  fieldName: string,
): Date | null {
  if (!value || String(value).trim() === '') {
    return null;
  }

  const raw = String(value).trim();

  // Accept YYYY-MM-DD
  if (/^\d{4}-\d{2}-\d{2}$/.test(raw)) {
    const parsed = new Date(`${raw}T00:00:00.000Z`);
    if (isNaN(parsed.getTime())) {
      throw new Error(`${fieldName} must be in YYYY-MM-DD format`);
    }
    return parsed;
  }

  // Accept full ISO datetime
  const parsed = new Date(raw);
  if (!isNaN(parsed.getTime())) {
    return parsed;
  }

  throw new Error(`${fieldName} must be a valid date`);
}

function getErrorMessage(error: unknown): string {
  return error instanceof Error ? error.message : 'Unknown error';
}

@Injectable()
export class ProjectsService {
  logger = new WinstonLogger();

  constructor(
    private readonly prisma: PrismaService,
    private readonly notificationService: NotificationService,
    private readonly mailService: MailService,
    private readonly configService: ConfigService,
    private readonly folderService: FolderService,
  ) { }

  async create(createProjectDto: CreateProjectDto, userId: number) {
    try {
      const {
        activityProjects = [],
        userProjectPermissions = [],
        userProjects = [],
        listIdPlanning = [],
        lotIds = [], // ✅ NEW — extract lotIds
        ...projectData
      } = createProjectDto;

      const normalizedProjectData: any = { ...projectData };
      if (Object.prototype.hasOwnProperty.call(projectData, 'startDate')) {
        normalizedProjectData.startDate = parseProjectDate(
          projectData.startDate,
          'startDate',
        );
      }
      if (Object.prototype.hasOwnProperty.call(projectData, 'endDate')) {
        normalizedProjectData.endDate = parseProjectDate(
          projectData.endDate,
          'endDate',
        );
      }

      const project = await this.prisma.prismaClient.project.create({
        data: {
          ...normalizedProjectData,
          createdById: userId,
          userId,
          isActive: true,
        },
      });

      // ─── Activity Projects ────────────────────────────────────────
      const activityProjectsData = activityProjects.map((el) => ({
        ...el,
        projectId: project.id,
      }));

      // ─── User Project Permissions ─────────────────────────────────
      const userProjectPermissionsData = [];
      for (let i = 0; i < userProjectPermissions.length; i++) {
        const userProjectPermission = userProjectPermissions[i];
        for (
          let j = 0;
          j < (userProjectPermission.permissionSlugs?.length || 0);
          j++
        ) {
          userProjectPermissionsData.push({
            projectId: project.id,
            permissionSlug: userProjectPermission.permissionSlugs[j],
            userId: userProjectPermission.userId,
          });
        }
      }

      // ─── User Project Roles ───────────────────────────────────────
      const userProjectRolesData = userProjects.map((el) => ({
        ...el,
        projectId: project.id,
        status: normalizeUserProjectStatus(el.status),
      }));

      userProjectRolesData.push({
        projectId: project.id,
        role: 'owner',
        userId,
        status: 'active',
      });

      // ─── Persist All ──────────────────────────────────────────────
      await this.prisma.prismaClient.activityProject.createMany({
        data: activityProjectsData,
      });

      if (userProjectPermissionsData?.length) {
        await this.prisma.prismaClient.userProjectPermission.createMany({
          data: userProjectPermissionsData,
        });
      }

      if (userProjectRolesData?.length) {
        await this.prisma.prismaClient.userProject.createMany({
          data: userProjectRolesData,
        });
      }

      if (listIdPlanning?.length) {
        await this.prisma.prismaClient.planning.updateMany({
          where: { id: { in: listIdPlanning } },
          data: { projectId: project.id },
        });
      }

      // ✅ NEW — Link selected lots to the project
      if (lotIds?.length) {
        await this.prisma.prismaClient.projectLot.createMany({
          data: lotIds.map((lotId) => ({
            projectId: project.id,
            lotId,
          })),
          skipDuplicates: true,
        });
        this.logger.info(
          `🔗 ${lotIds.length} lots liés au projet ${project.id}`,
        );
      }

      if (
        !normalizedProjectData?.parentId &&
        normalizedProjectData.startDate &&
        normalizedProjectData.endDate
      ) {
        const config = await this.configService.findFirst();
        const priceSubscription = config.priceSubscription;
        const subs = getMonthsInRange(
          normalizedProjectData.startDate,
          normalizedProjectData.endDate,
          project.id,
          priceSubscription,
          normalizedProjectData.organizationId,
        );
        await this.prisma.prismaClient.subscription.createMany({ data: subs });
      }

      await this.createProjectFolders(project.id);

      this.logger.info(`Project created with ID: ${project.id}`);

      return project;
    } catch (error) {
      if (error instanceof ForbiddenException) {
        throw error;
      }
      const errorMessage = getErrorMessage(error);
      this.logger.error(
        `Failed to create project for user ${userId}: ${errorMessage}`,
      );
      throw new Error(errorMessage || 'Failed to Create Project');
    }
  }

  async sendProjectInvitationToAll(project, userProjects) {
    const formattedStartDate = format(
      new Date(project.startDate),
      'd MMMM yyyy',
      { locale: fr },
    );
    const formattedEndDate = format(new Date(project.endDate), 'd MMMM yyyy', {
      locale: fr,
    });

    // Créer une liste des utilisateurs pour l'email
    const userIds = userProjects.map((user) => user.userId);
    const userEmails = await this.prisma.prismaClient.user.findMany({
      where: { id: { in: userIds } },
      select: { email: true },
    });
    const projectWithUsers = await this.prisma.prismaClient.project.findUnique({
      where: { id: project.id },
      select: {
        userProjects: {
          select: {
            user: { select: { firstname: true, lastname: true, email: true } },
          },
        },
      },
    });
    const recipientEmails = userEmails.map((user) => user.email);

    const htmlContent = (projectLink) => `
        <!DOCTYPE html>
        <html lang="fr">
        <head>
            <meta charset="UTF-8">
            <meta name="viewport" content="width=device-width, initial-scale=1.0">
            <title>Invitation à rejoindre le projet: ${project.name}</title>
            <style>
                body { font-family: Arial, sans-serif; background-color: #f4f4f4; padding: 20px; }
                .container { max-width: 600px; margin: auto; background-color: #ffffff; padding: 20px; border-radius: 8px; }
                h1 { color: #4A90E2; text-align: center; }
                p { font-size: 16px; color: #333; }
                .details { margin: 20px 0; }
                .footer { text-align: center; color: #777; font-size: 14px; }
                .button {
                    background-color: #4A90E2;
                    color: white;
                    padding: 10px 20px;
                    text-decoration: none;
                    border-radius: 5px;
                    font-weight: bold;
                }
            </style>
        </head>
        <body>
            <div class="container">
                <h1>Invitation à rejoindre le projet: ${project.name}</h1>
                <p>Bonjour à tous,</p>
                <p>Nous avons le plaisir de vous inviter à participer au projet intitulé <strong>${project.name}</strong>.</p>
                
                <p><strong>Participants:</strong> ${projectWithUsers?.userProjects.map((userProject) => userProject.user.firstname + ' ' + userProject.user.lastname).join(', ') || 'Aucun participant'}</p>
                
                <div class="details">
                    <p><strong>Description:</strong> ${project.description}</p>
                    <p><strong>Budget:</strong> ${project.budget} TND</p>
                    <p><strong>Localisation:</strong> ${project.localisation}</p>
                    <p><strong>Délais:</strong> ${project.delai} ${project.delai_unity}</p>
                    <p><strong>Dates:</strong> Du ${formattedStartDate} au ${formattedEndDate}</p>
                </div>

                <p>Nous serions ravis de vous compter parmi les membres de ce projet. Pour confirmer votre participation, veuillez cliquer sur le bouton ci-dessous :</p>
                
                <a href="${projectLink}" class="button">Rejoindre le projet</a>

                <p>Si vous avez des questions, n'hésitez pas à nous contacter.</p>
                
                <div class="footer">
                    <p>&copy; ${new Date().getFullYear()} PI Project. Tous droits réservés.</p>
                </div>
            </div>
        </body>
        </html>
    `;

    try {
      // Use MailService to send the project invitation email
      await this.mailService.sendEmail(
        recipientEmails,
        `Invitation à rejoindre le projet: ${project.name}`,
        htmlContent(project.projectLink),
      );
      this.logger.info(
        `Invitation envoyée à ${userProjects.length} utilisateurs`,
      );
    } catch (error) {
      this.logger.error(
        `Erreur lors de l\'envoi de l\'invitation:${getErrorMessage(error)}`,
      );
    }
  }

  async findAll(
    userId?: number,
    parsedParentId?: number,
    options: { page?: number; limit?: number } = {},
  ) {
    try {
      const numericUserId = Number(userId);
      const authenticatedUserId = Number.isFinite(numericUserId)
        ? numericUserId
        : undefined;
      const requestedLimit = Number(options.limit);
      const requestedPage = Number(options.page);
      const limit = Number.isFinite(requestedLimit)
        ? Math.min(Math.max(Math.trunc(requestedLimit), 1), 100)
        : 30;
      const page = Number.isFinite(requestedPage)
        ? Math.max(Math.trunc(requestedPage), 1)
        : 1;
      const skip = (page - 1) * limit;

      const parentFilter =
        parsedParentId !== undefined ? { parentId: parsedParentId } : {};

      let where: any = parentFilter;
      let organizationId: number | null = null;

      if (authenticatedUserId) {
        const user = await this.prisma.prismaClient.user.findUnique({
          where: { id: authenticatedUserId },
          select: {
            id: true,
            organizationId: true,
            isAdmin: true,
            userCompanies: {
              where: { status: 'active' },
              select: { companyId: true },
            },
          },
        });

        organizationId = user?.organizationId ?? null;

        if (!user) {
          const logMessage = `[PROJECTS] findAll jwtUserId=${authenticatedUserId} organizationId=none returnedProjectCount=0 reason=user-not-found`;
          this.logger.warn(logMessage);
          console.warn(logMessage);
          return [];
        }

        if (user?.isAdmin === true) {
          where = parentFilter;
        } else {
          const companyIds = user?.userCompanies?.map((uc) => uc.companyId) ?? [];

          where = {
            AND: [
              parentFilter,
              {
                OR: [
                  { createdById: authenticatedUserId },
                  { userId: authenticatedUserId },
                  {
                    userProjects: {
                      some: visibleUserProjectFilter(authenticatedUserId),
                    },
                  },
                  user?.organizationId
                    ? { organizationId: user.organizationId }
                    : undefined,
                  companyIds.length > 0
                    ? {
                      organization: {
                        companyOrganizations: {
                          some: {
                            companyId: { in: companyIds },
                          },
                        },
                      },
                    }
                    : undefined,
                ].filter(Boolean),
              },
            ],
          };
        }
      }

      const projects = await this.prisma.prismaClient.project.findMany({
        where,
        select: {
          id: true,
          name: true,
          description: true,
          startDate: true,
          endDate: true,
          budget: true,
          localisation: true,
          latitude: true,
          longitude: true,
          isActive: true,
          createdAt: true,
          parentId: true,
          createdById: true,
          userId: true,
          stakeholderPaid: true,
          organizationId: true,
          userProjects: {
            include: {
              user: {
                include: {
                  image: true,
                  organization: true,
                },
              },
            },
          },
          userProjectPermissions: {
            select: {
              projectId: true,
              userId: true,
              permissionSlug: true,
            },
          },
          projectLots: {
            include: {
              lot: true,
            },
          },
          lots: true,
        },
        orderBy: { id: 'desc' },
        skip,
        take: limit,
      });

      const projectsWithMembers = projects.map((project) => ({
        ...project,
        userProjectPermissions: groupUserProjectPermissions(
          project.userProjectPermissions,
        ),
      }));

      const logMessage = `[PROJECTS] findAll jwtUserId=${authenticatedUserId ?? 'anonymous'} organizationId=${organizationId ?? 'none'} returnedProjectCount=${projects.length}`;
      this.logger.info(logMessage);
      console.log(logMessage);

      return projectsWithMembers;
    } catch (error) {
      this.logger.error(
        `[PROJECTS] findAll failed userId=${userId ?? 'anonymous'} organizationId=unknown error=${getErrorMessage(error)}`,
      );
      throw new Error('Failed to fetch projects');
    }
  }
//testing commit
  async findOne(id: number, requesterId?: number) {
    try {
      if (requesterId) {
        await this.ensureCanAccessProject(Number(requesterId), id);
      }

      const project = await this.prisma.prismaClient.project.findFirst({
        where: { id },
        include: {
          // ✅ NEW — fetch linked lots via junction table
          projectLots: {
            include: {
              lot: true,
            },
          },
          children: {
            include: {
              plannings: true,
              activityProjects: {},
              userProjectPermissions: {
                include: {
                  user: {
                    include: {
                      image: true,
                      organization: true,
                    },
                  },
                  permission: true,
                },
              },
              userProjects: {
                include: {
                  user: {
                    include: {
                      image: true,
                      organization: true,
                    },
                  },
                },
              },
            },
          },
          activityProjects: {},
          plannings: true,
          userProjectPermissions: {
            include: {
              user: {
                include: {
                  image: true,
                  organization: true,
                },
              },
              permission: true,
            },
          },
          userProjects: {
            include: {
              user: {
                include: {
                  image: true,
                  organization: true,
                },
              },
            },
          },
        },
        orderBy: {
          createdAt: 'desc',
        },
      });

      if (project) {
        this.logger.info(`Successfully retrieved project with ID: ${id}`);
        return { ...project, countofReserve: Math.floor(Math.random() * 10) };
      } else {
        this.logger.error(`Failed to retrieve project with ID: ${id}.`);
        throw new Error(`Failed to Find Project ${id}`);
      }
    } catch (error) {
      if (error instanceof ForbiddenException) {
        throw error;
      }
      const errorMessage = getErrorMessage(error);
      this.logger.error(
        `Failed to retrieve project with ID: ${id}. Error: ${errorMessage}`,
      );
      throw new Error(errorMessage || `Failed to Find Project ${id}`);
    }
  }

  async findAdminDetail(id: number) {
    try {
      const [project, reserves, galleryItems, projectFiles, folders] =
        await Promise.all([
          this.prisma.prismaClient.project.findUnique({
            where: { id },
            include: {
              organization: true,
              projectLots: { include: { lot: true } },
              lots: true,
              children: true,
              plannings: { include: { file: true } },
              zones: { include: { file: true } },
              activities: {
                include: {
                  taskControls: {
                    include: {
                      taskControl: {
                        include: {
                          task: { include: { lot: true } },
                        },
                      },
                    },
                  },
                  activityUsers: {
                    include: { user: { include: { image: true } } },
                  },
                },
                orderBy: { createdAt: 'desc' },
              },
              events: {
                include: {
                  eventUsers: {
                    include: { user: { include: { image: true } } },
                  },
                  eventActivities: { include: { activity: true } },
                  eventSections: {
                    include: {
                      eventItems: { include: { activity: true, defect: true } },
                      eventSectionFiles: { include: { file: true } },
                    },
                  },
                  pvs: {
                    include: {
                      pvUsers: { include: { user: true } },
                      objections: { include: { user: true } },
                    },
                  },
                },
                orderBy: { createdAt: 'desc' },
              },
              pvs: {
                include: {
                  event: true,
                  pvUsers: { include: { user: true } },
                  objections: { include: { user: true } },
                },
                orderBy: { createdAt: 'desc' },
              },
              pvComments: {
                include: {
                  comments: { include: { file: true, user: true } },
                  pvCommentUsers: { include: { user: true } },
                },
                orderBy: { dateCreated: 'desc' },
              },
              journalChantier: {
                include: {
                  user: true,
                  organization: true,
                  history: { include: { user: true } },
                },
                orderBy: [
                  { annee: 'desc' },
                  { mois: 'desc' },
                  { jour: 'desc' },
                ],
              },
              folders: {
                include: {
                  files: true,
                  children: { include: { files: true } },
                },
                orderBy: { createdAt: 'desc' },
              },
              subscriptions: true,
              userProjects: {
                include: {
                  user: {
                    include: {
                      image: true,
                      organization: true,
                      userPermissions: { include: { permission: true } },
                    },
                  },
                },
              },
              userProjectPermissions: {
                include: {
                  user: { include: { image: true, organization: true } },
                  permission: true,
                },
              },
            },
          }),
          this.prisma.prismaClient.reserve.findMany({
            where: { projectId: id },
            include: {
              user: { include: { image: true, organization: true } },
              filePlan: true,
              markers: true,
            },
            orderBy: { createdAt: 'desc' },
          }),
          this.prisma.prismaClient.reserve
            .findMany({
              where: { projectId: id },
              select: {
                id: true,
                nom: true,
                images: true,
                createdAt: true,
                projectId: true,
                user: true,
              },
              orderBy: { createdAt: 'desc' },
            })
            .then(async (items) => {
              const imageIds = items
                .flatMap((reserve) => reserve.images)
                .map((imageId) => parseInt(imageId, 10))
                .filter((imageId) => Number.isInteger(imageId));
              const files = imageIds.length
                ? await this.prisma.prismaClient.file.findMany({
                  where: { id: { in: imageIds } },
                })
                : [];
              const fileMap = new Map(files.map((file) => [file.id, file]));
              return items.flatMap((reserve) =>
                reserve.images
                  .map((imageId) => fileMap.get(parseInt(imageId, 10)))
                  .filter(Boolean)
                  .map((file) => ({ file, reserve })),
              );
            }),
          this.prisma.prismaClient.file.findMany({
            where: {
              folder: {
                projectId: id,
              },
            },
            include: { folder: true },
            orderBy: { createdAt: 'desc' },
          }),
          this.prisma.prismaClient.folder.findMany({
            where: { projectId: id },
            include: {
              files: true,
              children: { include: { files: true } },
            },
            orderBy: { createdAt: 'desc' },
          }),
        ]);

      if (!project) {
        throw new Error(`Project ${id} not found`);
      }

      const folderName = (file: any) =>
        String(file?.folder?.name ?? '').toLowerCase();
      const contractualDocuments = projectFiles.filter((file) =>
        ['contrat', 'contract', 'marché', 'marche'].some((word) =>
          folderName(file).includes(word),
        ),
      );
      const referenceDocuments = projectFiles.filter((file) =>
        ['reference', 'référence', 'ref'].some((word) =>
          folderName(file).includes(word),
        ),
      );
      const referencePlans = [
        ...project.plannings,
        ...project.zones.filter((zone) => zone.file),
        ...projectFiles.filter((file) => folderName(file).includes('plan')),
      ];
      const galleryDocuments = projectFiles
        .filter((file) =>
          ['galerie', 'gallery', 'image', 'photo'].some((word) =>
            folderName(file).includes(word),
          ),
        )
        .map((file) => ({ file }));

      const stakeholders = project.userProjects.map((member) => ({
        ...member,
        permissions: project.userProjectPermissions.filter(
          (permission) => permission.userId === member.userId,
        ),
      }));
      const linkedLotsById = new Map<number, any>();
      for (const relation of project.projectLots ?? []) {
        if (relation.lot?.id) linkedLotsById.set(relation.lot.id, relation.lot);
      }
      for (const lot of project.lots ?? []) {
        if (lot?.id) linkedLotsById.set(lot.id, lot);
      }
      const projectLots = Array.from(linkedLotsById.values());

      const sections = {
        lots: projectLots,
        events: project.events,
        reserves,
        referencePlans,
        eventReports: [...project.pvs, ...project.pvComments],
        journal: project.journalChantier,
        contractualDocuments,
        referenceDocuments,
        galleries: [...galleryItems, ...galleryDocuments],
        stakeholders,
        folders,
        documents: projectFiles,
        activities: project.activities,
        archive: {
          isActive: project.isActive,
          archived: project.isActive === false,
        },
      };

      return {
        project,
        sections,
        counts: Object.fromEntries(
          Object.entries(sections).map(([key, value]) => [
            key,
            Array.isArray(value) ? value.length : value ? 1 : 0,
          ]),
        ),
      };
    } catch (error) {
      if (error instanceof ForbiddenException) throw error;
      const errorMessage = getErrorMessage(error);
      this.logger.error(
        `Failed to retrieve admin project detail with ID: ${id}. Error: ${errorMessage}`,
      );
      throw new Error(
        errorMessage || `Failed to load project admin detail ${id}`,
      );
    }
  }

  async update(
    id: number,
    updateProjectDto: UpdateProjectDto,
    requesterId?: number,
  ) {
    try {
      const {
        activityProjects,
        userProjectPermissions,
        userProjects,
        listIdPlanning,
        parentId,
        lotIds, // ✅ NEW — extract lotIds
        ...projectData
      } = updateProjectDto;

      if (userProjectPermissions?.length || userProjects?.length) {
        await this.ensureCanManageProjectMembers(
          Number(requesterId),
          id,
          [
            ...(userProjectPermissions ?? []).map((item) => item.userId),
            ...(userProjects ?? []).map((item) => item.userId),
          ],
          { requireTargetMembership: false },
        );
      }

      const normalizedProjectData = {
        ...projectData,
        startDate: parseProjectDate(projectData.startDate, 'startDate'),
        endDate: parseProjectDate(projectData.endDate, 'endDate'),
      };

      let invitedUserProjects = [] as any[];

      // ─── Update core project data ─────────────────────────────────
      const project = await this.prisma.prismaClient.project.update({
        where: { id },
        include: {
          // ✅ NEW — return updated lots in response
          projectLots: {
            include: {
              lot: true,
            },
          },
          children: {
            include: {
              plannings: true,
              activityProjects: {},
              userProjectPermissions: {
                include: {
                  user: {
                    include: { image: true, organization: true },
                  },
                  permission: true,
                },
              },
              userProjects: {
                include: {
                  user: {
                    include: { image: true, organization: true },
                  },
                },
              },
            },
          },
          activityProjects: {},
          plannings: true,
          userProjectPermissions: {
            include: {
              user: {
                include: { image: true, organization: true },
              },
              permission: true,
            },
          },
          userProjects: {
            include: {
              user: {
                include: { image: true, organization: true },
              },
            },
          },
        },
        data: { ...normalizedProjectData },
      });

      // ─── Sync lots ────────────────────────────────────────────────
      // ✅ Only sync if lotIds was explicitly provided in the request
      // ✅ Empty array [] = remove all lots
      // ✅ undefined = leave lots untouched
      if (lotIds !== undefined) {
        // Delete all existing links for this project
        await this.prisma.prismaClient.projectLot.deleteMany({
          where: { projectId: id },
        });

        // Re-insert new links if any
        if (lotIds.length > 0) {
          await this.prisma.prismaClient.projectLot.createMany({
            data: lotIds.map((lotId) => ({
              projectId: id,
              lotId,
            })),
            skipDuplicates: true,
          });
        }

        this.logger.info(
          `🔗 Lots synced for project ${id}: [${lotIds.join(', ')}]`,
        );
      }

      // ─── Update activityProjects ──────────────────────────────────
      if (activityProjects?.length) {
        await this.prisma.prismaClient.activityProject.deleteMany({
          where: { projectId: id },
        });
        await this.prisma.prismaClient.activityProject.createMany({
          data: activityProjects,
        });
      }

      // ─── Update userProjectPermissions ───────────────────────────
      if (userProjectPermissions?.length) {
        const userProjectPermissionsData = [];
        const permissionUserIds = [
          ...new Set(userProjectPermissions.map((item) => item.userId)),
        ];

        for (const userProjectPermission of userProjectPermissions) {
          for (const permissionSlug of userProjectPermission.permissionSlugs) {
            let permission =
              await this.prisma.prismaClient.permission.findUnique({
                where: { slug: permissionSlug },
              });

            if (!permission) {
              permission = await this.prisma.prismaClient.permission.create({
                data: { slug: permissionSlug, name: permissionSlug },
              });
            }

            if (permission) {
              userProjectPermissionsData.push({
                projectId: id,
                permissionSlug: permission.slug,
                userId: userProjectPermission.userId,
              });
            }
          }
        }

        await this.prisma.prismaClient.userProjectPermission.deleteMany({
          where: {
            projectId: id,
            userId: { in: permissionUserIds },
          },
        });

        if (userProjectPermissionsData.length > 0) {
          await this.prisma.prismaClient.userProjectPermission.createMany({
            data: userProjectPermissionsData,
          });
        }
      }

      // ─── Update userProjects ──────────────────────────────────────
      if (userProjects?.length) {
        const existingUserProjects =
          await this.prisma.prismaClient.userProject.findMany({
            where: {
              projectId: id,
              userId: { in: userProjects.map((up) => up.userId) },
            },
            select: { userId: true, role: true },
          });

        const existingKeys = new Set(
          existingUserProjects.map((e) => `${e.userId}:${e.role}`),
        );
        const newUserProjects = userProjects.filter(
          (up) => !existingKeys.has(`${up.userId}:${up.role}`),
        );

        if (newUserProjects.length > 0) {
          const userProjectRolesData = newUserProjects.map((up) => ({
            projectId: id,
            userId: up.userId,
            role: up.role,
            status: normalizeUserProjectStatus(up.status, 'pending'),
          }));

          await this.prisma.prismaClient.userProject.createMany({
            data: userProjectRolesData,
            skipDuplicates: true,
          });

          invitedUserProjects = newUserProjects;
        }
      }

      // ─── Send invitations ─────────────────────────────────────────
      if (invitedUserProjects?.length) {
        this.sendProjectInvitationToAll(project, invitedUserProjects);
      }

      // ─── Send notifications ───────────────────────────────────────
      if (invitedUserProjects?.length) {
        const userProject =
          await this.prisma.prismaClient.userProject.findFirst({
            where: {
              projectId: parentId == null ? project.id : parentId,
              role: 'owner',
            },
            select: { user: true },
          });

        if (!userProject?.user) {
          this.logger.warn(
            `No owner found for project ${project.id}; invitation notification skipped`,
          );
        } else {
          const projectName = projectData.name || project.name;
          const userFullName = `${userProject.user.firstname} ${userProject.user.lastname}`;
          const notificationMessage = `${userFullName} vous a envoyé une invitation pour rejoindre le projet "${projectName}".`;

          const userIds = invitedUserProjects
            .map((role) => role.userId)
            .filter((uid) => uid !== userProject.user.id);

          if (userIds.length > 0) {
            await this.notificationService.addNotifications(
              userIds,
              parentId == null ? 'project' : 'subProject',
              project.id,
              notificationMessage,
              'pending',
              true,
              'Invitation projet',
            );
          }
        }
      }

      this.logger.info(`Successfully updated project with ID: ${id}`);
      return project;
    } catch (error) {
      if (error instanceof ForbiddenException) throw error;
      const errorMessage = getErrorMessage(error);
      this.logger.error(
        `Failed to update project with ID: ${id}. Error: ${errorMessage}`,
      );
      throw new Error(errorMessage || `Failed to Update Project ${id}`);
    }
  }

  async updateSubProject(id: number, updateSubProjectDto: UpdateProjectDto) {
    try {
      const normalizedSubProjectData = {
        ...updateSubProjectDto,
        startDate: parseProjectDate(updateSubProjectDto.startDate, 'startDate'),
        endDate: parseProjectDate(updateSubProjectDto.endDate, 'endDate'),
      };

      // Update the subproject with the provided data
      const subProject = await this.prisma.prismaClient.project.update({
        where: { id },
        data: {
          name: normalizedSubProjectData.name,
          description: normalizedSubProjectData.description,
          startDate: normalizedSubProjectData.startDate,
          endDate: normalizedSubProjectData.endDate,
          budget: normalizedSubProjectData.budget,
          localisation: normalizedSubProjectData.localisation,
          latitude: normalizedSubProjectData.latitude,
          longitude: normalizedSubProjectData.longitude,
          delai: normalizedSubProjectData.delai,
          delai_unity: normalizedSubProjectData.delai_unity,
          color: normalizedSubProjectData.color,
          userProjects: normalizedSubProjectData.userProjects
            ? {
              // First, delete all existing user projects for this project
              deleteMany: {},
              // Then create new user projects from the provided array
              create: normalizedSubProjectData.userProjects.map((up) => ({
                userId: up.userId,
                role: up.role,
                status: up.status || 'active', // Provide a default status if not provided
              })),
            }
            : undefined,
        },
        include: {
          plannings: true,
          activityProjects: {},
          userProjectPermissions: {
            include: {
              user: {
                include: {
                  image: true,
                  organization: true,
                },
              },
              permission: true,
            },
          },
          userProjects: {
            include: {
              user: {
                include: {
                  image: true,
                  organization: true,
                },
              },
            },
          },
        },
      });

      // Create default folders for the subproject if they don't exist yet
      const existingFolders = await this.prisma.prismaClient.folder.findMany({
        where: { projectId: id },
      });

      if (existingFolders.length === 0) {
        await this.createProjectFolders(id);
      }

      this.logger.info(`Successfully updated subproject with ID: ${id}`);
      return subProject;
    } catch (error) {
      const errorMessage = getErrorMessage(error);
      this.logger.error(
        `Failed to update subproject with ID: ${id}. Error: ${errorMessage}`,
      );
      throw new Error(errorMessage || `Failed to Update SubProject ${id}`);
    }
  }

  async archiveProject(id: number) {
    try {
      const project = await this.prisma.prismaClient.project.update({
        where: { id },
        data: { isActive: false },
      });
      this.logger.info(`Successfully archived project with ID: ${id}`);

      return project.id;
    } catch (error) {
      const errorMessage = getErrorMessage(error);
      this.logger.error(
        `Failed to archive project with ID: ${id}. Error: ${errorMessage}`,
      );

      throw new Error(errorMessage || `Failed to Archive Project ${id}`);
    }
  }

  async remove(id: number) {
    try {
      await this.prisma.prismaClient.$transaction(async (tx) => {
        const existingProject = await tx.project.findUnique({
          where: { id },
          select: { id: true },
        });

        if (!existingProject) {
          throw new Error(`Project ${id} not found`);
        }

        const projectIds = [id];
        const seenProjectIds = new Set(projectIds);
        let pendingProjectIds = [id];

        while (pendingProjectIds.length > 0) {
          const children = await tx.project.findMany({
            where: { parentId: { in: pendingProjectIds } },
            select: { id: true },
          });

          pendingProjectIds = children
            .map((project) => project.id)
            .filter((projectId) => !seenProjectIds.has(projectId));

          for (const projectId of pendingProjectIds) {
            seenProjectIds.add(projectId);
            projectIds.push(projectId);
          }
        }

        const events = await tx.event.findMany({
          where: { projectId: { in: projectIds } },
          select: { id: true },
        });
        const eventIds = events.map((event) => event.id);

        const pvComments = await tx.pVComment.findMany({
          where: {
            OR: [
              { projectId: { in: projectIds } },
              ...(eventIds.length ? [{ eventId: { in: eventIds } }] : []),
            ],
          },
          select: { id: true },
        });
        const pvCommentIds = pvComments.map((pvComment) => pvComment.id);

        const pvs = await tx.pV.findMany({
          where: {
            OR: [
              { projectId: { in: projectIds } },
              ...(eventIds.length ? [{ eventId: { in: eventIds } }] : []),
            ],
          },
          select: { id: true },
        });
        const pvIds = pvs.map((pv) => pv.id);

        const reserves = await tx.reserve.findMany({
          where: { projectId: { in: projectIds } },
          select: { id: true },
        });
        const reserveIds = reserves.map((reserve) => reserve.id);

        const activities = await tx.activity.findMany({
          where: { projectId: { in: projectIds } },
          select: { id: true },
        });
        const activityIds = activities.map((activity) => activity.id);

        const lots = await tx.lot.findMany({
          where: { projectId: { in: projectIds } },
          select: { id: true },
        });
        const lotIds = lots.map((lot) => lot.id);

        const taskControls = lotIds.length
          ? await tx.taskControl.findMany({
            where: { task: { lotId: { in: lotIds } } },
            select: { id: true },
          })
          : [];
        const taskControlIds = taskControls.map((control) => control.id);

        const folders = await tx.folder.findMany({
          where: { projectId: { in: projectIds } },
          select: { id: true },
        });
        const folderIds = folders.map((folder) => folder.id);

        const files = folderIds.length
          ? await tx.file.findMany({
            where: { folderId: { in: folderIds } },
            select: { id: true },
          })
          : [];
        const fileIds = files.map((file) => file.id);

        if (reserveIds.length) {
          await tx.marker.deleteMany({
            where: { reserveId: { in: reserveIds } },
          });
          await tx.reserve.deleteMany({
            where: { id: { in: reserveIds } },
          });
        }

        if (pvIds.length) {
          await tx.objectionList.deleteMany({
            where: { pvId: { in: pvIds } },
          });
          await tx.pVUser.deleteMany({
            where: { pvId: { in: pvIds } },
          });
          await tx.pV.deleteMany({
            where: { id: { in: pvIds } },
          });
        }

        if (pvCommentIds.length) {
          await tx.comment.deleteMany({
            where: { pvCommentId: { in: pvCommentIds } },
          });
          await tx.pVCommentUser.deleteMany({
            where: { pvId: { in: pvCommentIds } },
          });
          await tx.pVComment.deleteMany({
            where: { id: { in: pvCommentIds } },
          });
        }

        if (eventIds.length) {
          await tx.eventFile.deleteMany({
            where: { eventId: { in: eventIds } },
          });
          await tx.eventActivity.deleteMany({
            where: { eventId: { in: eventIds } },
          });
          await tx.eventUser.deleteMany({
            where: { eventId: { in: eventIds } },
          });
          await tx.eventItem.deleteMany({
            where: { eventSection: { eventId: { in: eventIds } } },
          });
          await tx.eventSectionFile.deleteMany({
            where: { eventSection: { eventId: { in: eventIds } } },
          });
          await tx.eventSection.deleteMany({
            where: { eventId: { in: eventIds } },
          });
          await tx.event.deleteMany({
            where: { id: { in: eventIds } },
          });
        }

        if (activityIds.length || taskControlIds.length) {
          await tx.eventActivity.deleteMany({
            where: { activityId: { in: activityIds } },
          });
          await tx.eventItem.deleteMany({
            where: { activityId: { in: activityIds } },
          });
          await tx.defectActivity.deleteMany({
            where: { activityId: { in: activityIds } },
          });
          await tx.activityTaskControlStatus.deleteMany({
            where: {
              OR: [
                ...(activityIds.length
                  ? [{ activityId: { in: activityIds } }]
                  : []),
                ...(taskControlIds.length
                  ? [{ taskControlId: { in: taskControlIds } }]
                  : []),
              ],
            },
          });
          await tx.activityUser.deleteMany({
            where: { activityId: { in: activityIds } },
          });
          await tx.activity.deleteMany({
            where: { id: { in: activityIds } },
          });
        }

        if (taskControlIds.length) {
          await tx.taskControl.deleteMany({
            where: { id: { in: taskControlIds } },
          });
        }

        if (lotIds.length) {
          await tx.task.deleteMany({
            where: { lotId: { in: lotIds } },
          });
        }

        await tx.projectLot.deleteMany({
          where: { projectId: { in: projectIds } },
        });

        if (lotIds.length) {
          await tx.lot.deleteMany({
            where: { id: { in: lotIds } },
          });
        }

        await tx.zone.deleteMany({
          where: { projectId: { in: projectIds } },
        });

        await tx.journalHistory.deleteMany({
          where: { journal: { projectId: { in: projectIds } } },
        });

        await tx.journalChantier.deleteMany({
          where: { projectId: { in: projectIds } },
        });

        await tx.planning.deleteMany({
          where: { projectId: { in: projectIds } },
        });

        await tx.subscriptionCode.deleteMany({
          where: { projectId: { in: projectIds } },
        });

        await tx.subscriptionUser.deleteMany({
          where: { subscription: { projectId: { in: projectIds } } },
        });

        await tx.paymentHistory.deleteMany({
          where: { subscription: { projectId: { in: projectIds } } },
        });

        await tx.subscription.deleteMany({
          where: { projectId: { in: projectIds } },
        });

        await tx.activityProject.deleteMany({
          where: { projectId: { in: projectIds } },
        });

        await tx.userProjectPermission.deleteMany({
          where: { projectId: { in: projectIds } },
        });

        await tx.userProject.deleteMany({
          where: { projectId: { in: projectIds } },
        });

        if (fileIds.length) {
          await tx.defectFile.deleteMany({
            where: { fileId: { in: fileIds } },
          });
          await tx.eventFile.deleteMany({
            where: { fileId: { in: fileIds } },
          });
          await tx.eventSectionFile.deleteMany({
            where: { fileId: { in: fileIds } },
          });
          await tx.comment.updateMany({
            where: { fileId: { in: fileIds } },
            data: { fileId: null },
          });
          await tx.planning.updateMany({
            where: { fileId: { in: fileIds } },
            data: { fileId: null },
          });
          await tx.reserve.updateMany({
            where: { idFilePlan: { in: fileIds } },
            data: { idFilePlan: null },
          });
          await tx.zone.updateMany({
            where: { fileId: { in: fileIds } },
            data: { fileId: null },
          });
          await tx.user.updateMany({
            where: { imageId: { in: fileIds } },
            data: { imageId: null },
          });
          await tx.file.deleteMany({
            where: { id: { in: fileIds } },
          });
        }

        if (folderIds.length) {
          await tx.folder.updateMany({
            where: { id: { in: folderIds } },
            data: { parentId: null },
          });
          await tx.folder.deleteMany({
            where: { id: { in: folderIds } },
          });
        }

        await tx.project.updateMany({
          where: { id: { in: projectIds } },
          data: { parentId: null },
        });

        await tx.project.deleteMany({
          where: { id: { in: projectIds } },
        });
      });

      this.logger.info(
        `Successfully removed project and associated data for project ID: ${id}`,
      );

      return id;
    } catch (error) {
      const errorMessage = getErrorMessage(error);
      this.logger.error(
        `Failed to delete project with ID: ${id}. Error: ${errorMessage}`,
      );

      throw new Error(errorMessage || `Failed to Delete Project ${id}`);
    }
  }

  /**
   * Creates default folders for a project
   * @param projectId The ID of the project
   */
  async createProjectFolders(projectId: number) {
    try {
      // List of default folders to create
      const defaultFolders = [
        'Marchés, Avenants',
        'Plans approuvés',
        "Plans d'architectures",
        'Plans génies civil',
        'Plans structures métalliques',
        'Plans électricité',
        'Plans fluides',
        'Plans voiries et réseaux divers',
        'Correspondances',
      ];

      // Create each folder
      for (const folderName of defaultFolders) {
        await this.folderService.createFolder({
          name: folderName,
          projectId: projectId,
          parentId: null, // These are top-level folders
        });
      }

      this.logger.info(`Created default folders for project ID: ${projectId}`);
    } catch (error) {
      this.logger.error(
        `Failed to create default folders for project ID: ${projectId}: ${getErrorMessage(error)}`,
      );
      // We don't throw the error here to prevent the project creation from failing
      // if folder creation fails
    }
  }

  async getProjectNameAndPermissions(
    projectId: number,
    userId: number,
    requesterId?: number,
  ) {
    try {
      await this.ensureCanManageProjectMembers(
        Number(requesterId),
        projectId,
        [userId],
        { allowSelfRead: true },
      );

      // Get project name and user permissions for this project
      const project = await this.prisma.prismaClient.project.findUnique({
        where: {
          id: projectId,
        },
        select: {
          name: true,
          createdById: true,
          userId: true,
          userProjectPermissions: {
            where: {
              userId: userId,
            },
            select: {
              permissionSlug: true,
            },
          },
        },
      });
      const idOwner = await this.prisma.prismaClient.userProject.findFirst({
        where: {
          projectId: projectId,
          role: 'owner',
        },
        select: {
          userId: true,
        },
      });
      if (!project) {
        throw new BadRequestException({
          message: 'Projet non trouvé',
          error: 'Project Not Found',
          statusCode: 404,
        });
      }

      // Extract permission slugs from the userProjectPermissions
      const permissionSlugs = project.userProjectPermissions.map(
        (permission) => permission.permissionSlug,
      );

      return {
        projectName: project.name,
        permissionSlugs,
        idOwner: project.createdById ?? project.userId ?? idOwner?.userId,
      };
    } catch (error) {
      if (error instanceof ForbiddenException) throw error;
      const errorMessage = getErrorMessage(error);
      this.logger.error(
        `Failed to get project name and permissions for project ID: ${projectId} and user ID: ${userId}. Error: ${errorMessage}`,
      );
      throw new Error(
        errorMessage ||
        `Failed to get project permissions for project ${projectId}`,
      );
    }
  }

  async getProjectMembers(projectId: number, requesterId?: number) {
    try {
      await this.ensureCanViewProjectMembers(Number(requesterId), projectId);

      const project = await this.prisma.prismaClient.project.findUnique({
        where: { id: projectId },
        select: {
          id: true,
          name: true,
          userProjects: {
            include: {
              user: {
                include: {
                  image: true,
                  organization: true,
                },
              },
            },
          },
          userProjectPermissions: {
            select: {
              projectId: true,
              userId: true,
              permissionSlug: true,
            },
          },
        },
      });

      if (!project) {
        throw new BadRequestException({
          message: 'Projet non trouvÃ©',
          error: 'Project Not Found',
          statusCode: 404,
        });
      }

      return {
        projectId: project.id,
        projectName: project.name,
        members: project.userProjects.map((member) => ({
          ...member,
          permissionSlugs: project.userProjectPermissions
            .filter((permission) => permission.userId === member.userId)
            .map((permission) => permission.permissionSlug),
        })),
      };
    } catch (error) {
      if (error instanceof ForbiddenException) throw error;
      throw new Error(
        getErrorMessage(error) ||
        `Failed to get project members for project ${projectId}`,
      );
    }
  }

  private async ensureCanViewProjectMembers(
    requesterId: number,
    projectId: number,
  ) {
    if (!requesterId || Number.isNaN(requesterId)) {
      throw new ForbiddenException(
        "Vous n'avez pas le droit d'effectuer cette action.",
      );
    }

    const requester = await this.prisma.prismaClient.user.findUnique({
      where: { id: requesterId },
      select: { isAdmin: true },
    });

    if (requester?.isAdmin === true) {
      return;
    }

    if (await this.isProjectCreator(requesterId, projectId)) {
      return;
    }

    const requesterProject = await this.prisma.prismaClient.userProject.findFirst(
      {
        where: {
          userId: requesterId,
          projectId,
          status: activeUserProjectStatusFilter(),
        },
        select: { id: true },
      },
    );

    if (!requesterProject) {
      throw new ForbiddenException(
        "Vous n'avez pas le droit d'effectuer cette action.",
      );
    }
  }

  private async ensureCanManageProjectMembers(
    requesterId: number,
    projectId: number,
    targetUserIds: number[],
    options: { allowSelfRead?: boolean; requireTargetMembership?: boolean } = {},
  ) {
    if (!requesterId || Number.isNaN(requesterId)) {
      throw new ForbiddenException(
        "Vous n'avez pas le droit d'effectuer cette action.",
      );
    }

    const requester = await this.prisma.prismaClient.user.findUnique({
      where: { id: requesterId },
      select: { isAdmin: true },
    });

    if (requester?.isAdmin === true) {
      return;
    }

    if (await this.isProjectCreator(requesterId, projectId)) {
      return;
    }

    const requesterProjectRole =
      await this.prisma.prismaClient.userProject.findFirst({
        where: {
          userId: requesterId,
          projectId,
          status: activeUserProjectStatusFilter(),
        },
        select: { role: true },
      });

    const onlyReadingSelf =
      options.allowSelfRead === true &&
      targetUserIds.length > 0 &&
      targetUserIds.every((targetUserId) => Number(targetUserId) === requesterId);

    if (onlyReadingSelf && requesterProjectRole) {
      return;
    }

    if (!PROJECT_MANAGER_ROLES.has(normalizeRole(requesterProjectRole?.role))) {
      throw new ForbiddenException(
        "Vous n'avez pas le droit d'effectuer cette action.",
      );
    }

    const uniqueTargetUserIds = [
      ...new Set(
        targetUserIds
          .map((targetUserId) => Number(targetUserId))
          .filter((targetUserId) => targetUserId > 0),
      ),
    ];

    for (const targetUserId of uniqueTargetUserIds) {
      if (targetUserId === requesterId && !options.allowSelfRead) {
        throw new ForbiddenException(
          "Vous n'avez pas le droit d'effectuer cette action.",
        );
      }

      const targetUser = await this.prisma.prismaClient.user.findUnique({
        where: { id: targetUserId },
        select: { isAdmin: true },
      });

      if (targetUser?.isAdmin === true) {
        throw new ForbiddenException(
          "Vous n'avez pas le droit d'effectuer cette action.",
        );
      }

      if (options.requireTargetMembership ?? true) {
        const targetMembership =
          await this.prisma.prismaClient.userProject.findFirst({
            where: { userId: targetUserId, projectId },
            select: { id: true },
          });

        if (!targetMembership) {
          throw new ForbiddenException(
            "Vous n'avez pas le droit d'effectuer cette action.",
          );
        }
      }
    }
  }

  private async ensureCanAccessProject(
    requesterId: number,
    projectId: number,
  ) {
    if (!requesterId || Number.isNaN(requesterId)) {
      throw new ForbiddenException(
        "Vous n'avez pas le droit d'effectuer cette action.",
      );
    }

    if (await this.isProjectCreator(requesterId, projectId)) {
      return;
    }

    const membership = await this.prisma.prismaClient.userProject.findFirst({
      where: {
        userId: requesterId,
        projectId,
        status: activeUserProjectStatusFilter(),
      },
      select: { id: true },
    });

    if (!membership) {
      throw new ForbiddenException(
        "Vous n'avez pas le droit d'effectuer cette action.",
      );
    }
  }

  private async isProjectCreator(
    requesterId: number,
    projectId: number,
  ): Promise<boolean> {
    const project = await this.prisma.prismaClient.project.findUnique({
      where: { id: projectId },
      select: { createdById: true, userId: true },
    });

    return (
      project?.createdById === requesterId || project?.userId === requesterId
    );
  }

  async getAvailableCompanyMembersForProject(projectId: number) {
    const project = await this.prisma.prismaClient.project.findUnique({
      where: { id: projectId },
      select: {
        id: true,
        organizationId: true,
        userProjects: {
          select: { userId: true },
        },
        organization: {
          select: {
            companyOrganizations: {
              select: {
                company: {
                  select: {
                    id: true,
                    name: true,
                    userCompanies: {
                      where: { status: 'active' },
                      include: {
                        user: {
                          include: {
                            image: true,
                            organization: true,
                          },
                        },
                      },
                    },
                  },
                },
              },
            },
          },
        },
      },
    });

    if (!project) {
      throw new BadRequestException('Projet introuvable');
    }

    const alreadyInProject = new Set(
      project.userProjects.map((item) => item.userId),
    );

    const companies =
      project.organization?.companyOrganizations.map((item) => item.company) ??
      [];

    const users = companies.flatMap((company) =>
      company.userCompanies
        .filter((member) => !alreadyInProject.has(member.userId))
        .map((member) => ({
          ...member.user,
          companyId: company.id,
          companyName: company.name,
          companyRole: member.role,
          companyStatus: member.status,
        })),
    );

    return users;
  }


}
