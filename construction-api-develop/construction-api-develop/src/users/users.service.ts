import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  HttpException,
  Injectable,
  InternalServerErrorException,
  Logger,
  NotFoundException,
} from '@nestjs/common';
import { ValidateActivationDto } from './dto/validate-activation.dto';
import { CreateUserDto } from './dto/create-user.dto';
import { UpdateUserDto } from './dto/update-user.dto';
import { PrismaService, sanitizeLogValue } from '../prisma/prisma.service';
import * as jwt from 'jsonwebtoken';
import { LoginUserDto } from './dto/login-user.dto';
import { v4 as uuidv4 } from 'uuid';
import { ValidateResetCodeDto } from './dto/validate-reset.dto';
import { SendVerificationCodeDto } from './dto/sendVerificationCode.dto';
import { UpdateUserImageDto } from './dto/update-image.dto';
import { ChangePasswordDto } from './dto/change-password.dto';
import { WinstonLogger } from 'src/winston-logger.config';
import { InviteUserDto } from './dto/invite-user.dto';
import { SocialAuthDto, SocialProvider } from './dto/social-auth.dto';
import axios from 'axios';
import { MailService } from '../mail/mail.service';
import { InviteCompanyUserDto } from './dto/invite-company-user.dto';
import { SetPasswordDto } from './dto/set-password.dto';
import * as crypto from 'crypto';
import * as bcrypt from 'bcrypt';
import { SetPasswordFromInviteDto } from './dto/set-password-from-invite.dto';
import { CreateProUserDto } from './dto/create-pro-user.dto';
import { initializeFirebaseApp } from '../firebase/firebase.config';

type FindAllUsersContext = {
  projectId?: number;
  companyId?: number;
  organizationId?: number;
};

type FindAllUsersOptions = {
  includeRequester?: boolean;
};

@Injectable()
export class UsersService {
  logger = new WinstonLogger();

  constructor(
    private prisma: PrismaService,
    private readonly mailService: MailService,
  ) {}

  generateRandomPassword(length) {
    const charset =
      'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789!@#$%^&*()_-+=<>?';
    let password = '';
    for (let i = 0; i < length; i++) {
      const randomIndex = Math.floor(Math.random() * charset.length);
      password += charset[randomIndex];
    }
    return password;
  }

  generateActivationCode() {
    const min = 1000;
    const max = 9999;
    return Math.floor(Math.random() * (max - min + 1)) + min;
  }

  async createUser(data: CreateUserDto) {
    try {
      const { userProjectPermissions, ...userData } = data;

      const existingUser = await this.prisma.prismaClient.user.findUnique({
        where: { email: data.email },
      });
      if (existingUser) {
        throw new Error('Email already exists');
      }
      if (!userData.password) {
        userData.password = this.generateRandomPassword(8);
      }
      const hashedPassword = await bcrypt.hash(userData.password, 10);
      let user = await this.prisma.prismaClient.user.create({
        data: {
          firstname: userData.firstname,
          lastname: userData.lastname,
          function: userData.function,
          email: userData.email,
          imageId: userData.imageId,
          phone: userData.phone,
          password: hashedPassword,
          organizationId: userData.organizationId,
          resetToken: '',
        },
      });
      if (userProjectPermissions?.length) {
        const userProjectPermissionsData = [];
        for (let index = 0; index < userProjectPermissions.length; index++) {
          const userProjectPermission = userProjectPermissions[index];
          for (
            let j = 0;
            j < userProjectPermission.permissionSlugs.length;
            j++
          ) {
            const element = userProjectPermission.permissionSlugs[j];
            userProjectPermissionsData.push({
              projectId: userProjectPermission.projectId,
              permissionSlug: element,
              userId: userProjectPermission.userId ?? user.id,
            });
          }
        }
        await this.prisma.prismaClient.userProjectPermission.createMany({
          data: userProjectPermissionsData,
          skipDuplicates: true,
        });
      }
      const acceptedUser = await this.prisma.prismaClient.user.findUnique({
        where: { id: user.id },
        include: {
          image: true,
          organization: {
            select: {
              id: true,
              name: true,
              organismeType: true,
            },
          },
          ...this.userCompanyInclude(),
        },
      });

      const token = await this.generateToken(acceptedUser ?? user);
      this.logger.info(`User created successfully ID : ${user.id}`);

      return { statusCode: 200, data: { user, token } };
    } catch (error) {
      this.logger.error(`Failed to registrer : ${error}`);
      throw new Error(error.message || 'Failed to registrer');
    }
  }

  async validateActivationCode(data: ValidateActivationDto) {
    const { email, activationCode } = data;

    try {
      // Find the existing user by email
      const existingUser = await this.prisma.prismaClient.user.findUnique({
        where: { email },
      });

      // Check if the user exists
      if (!existingUser) {
        throw new Error("Email doesn't exist");
      }

      // Check if the user is already active
      if (existingUser.isActive) {
        throw new Error('User already active');
      }

      // Validate the activation code
      const isValidActivationCode = await bcrypt.compare(
        activationCode.toString(),
        existingUser.activationCode,
      );

      // Optionally allow a hardcoded fallback activation code (for testing purposes)
      if (!isValidActivationCode) {
        throw new Error('Invalid Activation Code');
      }

      // Activate the user and return its company relation for the mobile UI.
      const activatedUser = await this.prisma.prismaClient.user.update({
        where: { email },
        data: { isActive: true },
        include: {
          image: true,
          organization: {
            select: {
              id: true,
              name: true,
              organismeType: true,
            },
          },
          ...this.userCompanyInclude(),
        },
      });

      // Generate token for the user
      const token = await this.generateToken(activatedUser);
      this.logger.info(`User activated successfully ID : ${existingUser.id}`);

      return {
        statusCode: 200,
        data: { user: activatedUser, token },
      };
    } catch (error) {
      this.logger.error(
        `Failed to activate user with email: ${email} error : ${error}`,
      );
      throw new Error(error.message || 'Failed to activate your account');
    }
  }

  async sendActivationCode(data: SendVerificationCodeDto) {
    const { email, password } = data; // Only include email and password

    try {
      // Check if the user exists and is inactive
      const existingUser = await this.prisma.prismaClient.user.findUnique({
        where: { email },
      });

      // If the user does not exist, create a new one
      if (!existingUser) {
        // Validate password strength here if needed

        // Hash the provided password
        const hashedPassword = await bcrypt.hash(password, 10);

        // Create a new user
        await this.prisma.prismaClient.user.create({
          data: {
            email,
            password: hashedPassword,
            isActive: false, // Set isActive to false
          },
        });
      } else {
        // If the user exists and is already active, throw an error
        if (existingUser.isActive) {
          throw new Error('User is already active');
        }
      }

      // Generate a 4-digit activation code
      const activationCode = Math.floor(1000 + Math.random() * 9000).toString(); // Generates a number between 1000 and 9999

      // Hash the activation code
      const hashedActivationCode = await bcrypt.hash(activationCode, 10);

      // Update the user with the new activation code
      await this.prisma.prismaClient.user.update({
        where: { email },
        data: {
          activationCode: hashedActivationCode,
        },
      });

      // Use the mail service to send the activation code email
      await this.mailService.sendActivationCode(email, activationCode);
      this.logger.info(`Activation email sent successfully to: ${email}`);

      return { statusCode: 200, message: 'Activation code sent successfully' };
    } catch (error) {
      const errMsg = error?.response?.data
        ? JSON.stringify(error.response.data)
        : error?.message || String(error);
      this.logger.error(`Error in sending activation code: ${errMsg}`);
      throw new Error(error.message || 'Failed to send activation code');
    }
  }

  async updateUserImage(data: UpdateUserImageDto) {
    try {
      const user = await this.prisma.prismaClient.user.update({
        where: { id: data.userId },
        data: { imageId: data.imageId },
        include: {
          image: true,
          ...this.userCompanyInclude(),
        },
      });

      this.logger.info(
        `User image updated successfully for user ID: ${data.userId}`,
      );

      return { statusCode: 200, data: { user } };
    } catch (error) {
      this.logger.error(
        `Failed to update user image for user ID: ${data.userId}. Error: ${error.message}`,
      );
      throw new Error(error.message || 'Failed to update user image');
    }
  }

  async changePassword(data: ChangePasswordDto) {
    const { oldPassword, newPassword, userId } = data;

    try {
      // Trouver l'utilisateur par ID
      const user = await this.prisma.prismaClient.user.findUnique({
        where: { id: userId },
      });

      if (!user) {
        throw new BadRequestException('Utilisateur non trouvé');
      }

      // Vérifier si l'ancien mot de passe est valide
      const isValidOldPassword = await bcrypt.compare(
        oldPassword,
        user.password,
      );
      if (!isValidOldPassword) {
        throw new BadRequestException("L'ancien mot de passe est incorrect");
      }

      // Hacher le nouveau mot de passe
      const hashedNewPassword = await bcrypt.hash(newPassword, 10);

      // Mettre à jour le mot de passe de l'utilisateur dans la base de données
      await this.prisma.prismaClient.user.update({
        where: { id: userId },
        data: { password: hashedNewPassword },
      });
      this.logger.info(`Password changed successfully for user ID: ${userId}`);

      return { statusCode: 200, message: 'Mot de passe changé avec succès' };
    } catch (error) {
      this.logger.error(
        `Failed to change password for user ID: ${userId}. Error: ${error.message}`,
      );

      throw new BadRequestException(
        error.message || 'Échec du changement de mot de passe',
      );
    }
  }

  async updateUser(id: number, data: UpdateUserDto) {
    try {
      const user = await this.prisma.prismaClient.user.update({
        where: { id },
        data: {
          firstname: data.firstname,
          lastname: data.lastname,
          phone: data.phone,
          organizationId: data.organizationId,
          function: data.function,
          isActive: data.isActive,
        },
        include: {
          image: true, // Include the user's image
          ...this.userCompanyInclude(),
        },
      });
      const token = await this.generateToken(user);
      this.logger.info(`User with ID ${id} updated successfully`);

      return { statusCode: 200, data: { user, token } };
    } catch (error) {
      this.logger.error(
        `Failed to update user with ID ${id}. Error: ${error.message}`,
      );
      throw new Error(error.message || `Failed to Update User ${id}`);
    }
  }

  async generateToken(user: any) {
    const payload = { userId: user.id };
    return jwt.sign(payload, process.env.JWT_TOKEN, { expiresIn: '24h' });
  }

  private sanitizeUserForResponse(user: any) {
    if (!user) return user;
    const safeUser = { ...user };
    delete safeUser.password;
    delete safeUser.resetCode;
    delete safeUser.resetToken;
    delete safeUser.activationCode;
    delete safeUser.deviceToken;
    return safeUser;
  }

  async login(data: LoginUserDto) {
    try {
      const email = data.email?.trim().toLowerCase();
      this.logger.info(
        `[AUTH DEBUG] Login attempt email=${email ?? 'missing'} hasPassword=${Boolean(data.password)} passwordLength=${data.password?.length ?? 0}`,
      );

      const user = await this.prisma.prismaClient.user.findUnique({
        where: { email },
        include: {
          image: true,
          organization: {
            select: {
              id: true,
              name: true,
              organismeType: true,
            },
          },
          ...this.userCompanyInclude(),
        },
      });

      this.logger.info(
        `[AUTH DEBUG] Login user found=${user ? 'yes' : 'no'} email=${email}`,
      );

      if (!user) {
        this.logger.warn(
          `[AUTH DEBUG] Login rejected email=${email ?? 'missing'} reason=user_not_found`,
        );
        throw new BadRequestException('Mot de passe ou login incorrect');
      }

      this.logger.info(
        `[AUTH DEBUG] Login user state userId=${user.id} storedHashPresent=${Boolean(user.password)}`,
      );

      if (!user.password) {
        this.logger.warn(
          `[AUTH DEBUG] Login rejected email=${email ?? 'missing'} userId=${user.id} reason=missing_password_hash`,
        );
        throw new BadRequestException('Mot de passe ou login incorrect');
      }

      const isValidPassword = await bcrypt.compare(
        data.password,
        user.password,
      );

      this.logger.info(
        `[AUTH DEBUG] bcrypt.compare result=${isValidPassword} userId=${user.id}`,
      );

      if (!isValidPassword) {
        this.logger.warn(
          `[AUTH DEBUG] Login rejected email=${email ?? 'missing'} userId=${user.id} reason=invalid_password`,
        );
        throw new BadRequestException('Mot de passe ou login incorrect');
      }

      const token = await this.generateToken(user);
      this.logger.info(
        `[AUTH] login success userId=${user.id} organizationId=${user.organizationId ?? 'none'}`,
      );

      return {
        statusCode: 200,
        data: {
          user: this.sanitizeUserForResponse(user),
          token,
        },
      };
    } catch (error) {
      this.logger.warn(
        `[AUTH DEBUG] Login failed reason=${error.message ?? 'unknown error'}`,
      );
      throw new BadRequestException(error.message);
    }
  }

  async sendResetPasswordEmail(email: string) {
    try {
      const normalizedEmail = email.toLowerCase().trim();

      const user = await this.prisma.prismaClient.user.findUnique({
        where: { email: normalizedEmail },
      });

      if (!user) {
        return {
          statusCode: 200,
          message:
            'Si ce compte existe, un code de réinitialisation a été envoyé.',
        };
      }

      const resetCode = Math.floor(1000 + Math.random() * 9000).toString();

      await this.prisma.prismaClient.user.update({
        where: { email: normalizedEmail },
        data: { resetCode },
      });

      await this.mailService.sendResetPasswordCode(normalizedEmail, resetCode);

      return {
        statusCode: 200,
        message: 'Code de réinitialisation envoyé avec succès',
      };
    } catch (error) {
      this.logger.error(`Failed to send reset password code: ${error.message}`);
      throw new BadRequestException(
        error.message || 'Failed to send reset password code',
      );
    }
  }

  async validateResetCode(data: ValidateResetCodeDto) {
    const { email, resetCode } = data; // Destructure properties from the DTO

    try {
      const user = await this.prisma.prismaClient.user.findUnique({
        where: { email },
      });

      if (!user) {
        this.logger.error('Utilisateur non trouvé');
        return { statusCode: 400, message: 'Utilisateur non trouvé' };
      }

      // Check if the reset code matches
      if (user.resetCode !== resetCode.toString()) {
        this.logger.error('Code de réinitialisation invalide');
        return {
          statusCode: 400,
          message: 'Code de réinitialisation invalide',
        };
      }
      this.logger.info('Reset code validated successfully');

      return { statusCode: 200, message: 'Reset code validated successfully' };
    } catch (error) {
      this.logger.error('Failed to validate reset code');

      throw new Error('Failed to validate reset code');
    }
  }

  async resetPassword(email: string, resetCode: string, newPassword: string) {
    // Find the user with the provided email
    const user = await this.prisma.prismaClient.user.findUnique({
      where: { email },
    });

    if (!user) {
      this.logger.error(`resetPassword : User not found with email: ${email}`);

      throw new Error('User not found');
    }

    // Verify the reset token
    if (user.resetCode !== resetCode) {
      this.logger.error(
        `resetPassword : Invalid reset token for email: ${email}`,
      );
      throw new Error('Invalid reset token');
    }

    // Hash the new password
    const hashedPassword = await bcrypt.hash(newPassword, 10);

    // Update the user's password and clear the reset token
    await this.prisma.prismaClient.user.update({
      where: { id: user.id },
      data: { password: hashedPassword, resetCode: null }, // Clear the reset token
    });
    this.logger.info(
      `resetPassword : Password reset successfully for email: ${email}`,
    );

    return { statusCode: 200, message: 'Password reset successfully' };
  }

  async findOneById(id: number) {
    const userId = Number(id);

    if (!Number.isInteger(userId)) {
      throw new BadRequestException('Invalid user id');
    }

    try {
      const user = await this.prisma.prismaClient.user.findFirst({
        where: { id: userId },
        include: {
          image: true,
          organization: {
            select: {
              id: true,
              name: true,
              organismeType: true,
            },
          },
          ...this.userCompanyInclude(),
        },
      });

      if (!user) {
        return { statusCode: 400, message: 'User Not found' };
      }

      const projectCount = await this.prisma.prismaClient.userProject.count({
        where: { userId },
      });

      const eventCount = await this.prisma.prismaClient.eventUser.count({
        where: { userId },
      });

      const userWithCounts = {
        ...user,
        projectCount,
        eventCount,
      };

      this.logger.info(
        `User found with ID: ${userId}, Projects: ${projectCount}, Events: ${eventCount}`,
      );

      return { statusCode: 200, user: userWithCounts };
    } catch (error) {
      this.logger.error(
        `Failed to find user by ID: ${userId}. Error: ${error.message}`,
      );
      throw new Error(error.message || `Failed to Find User ${userId}`);
    }
  }

  async findAll(
    id: number,
    context: FindAllUsersContext = {},
    options: FindAllUsersOptions = {},
  ) {
    try {
      const requester = await this.prisma.prismaClient.user.findUnique({
        where: { id },
        select: {
          organizationId: true,
        },
      });

      const memberships = await this.prisma.prismaClient.userCompany.findMany({
        where: {
          userId: id,
          status: {
            in: ['active', 'pending'],
          },
        },
        select: {
          companyId: true,
          role: true,
        },
      });

      const adminCompanyIds = memberships
        .filter((membership) => ['owner', 'admin'].includes(membership.role))
        .map((membership) => membership.companyId);

      const companyIds = this.uniqueNumbers([
        ...memberships.map((membership) => membership.companyId),
        ...adminCompanyIds,
      ]);

      const project = context.projectId
        ? await this.prisma.prismaClient.project.findUnique({
            where: { id: context.projectId },
            select: {
              organizationId: true,
              organization: {
                select: {
                  companyOrganizations: {
                    select: {
                      companyId: true,
                    },
                  },
                },
              },
            },
          })
        : null;

      const projectCompanyIds =
        project?.organization?.companyOrganizations?.map(
          (companyOrganization) => companyOrganization.companyId,
        ) ?? [];
      const scopedCompanyIds = this.uniqueNumbers([
        ...companyIds,
        ...projectCompanyIds,
      ]);

      const companyOrganizationRows = scopedCompanyIds.length
        ? await this.prisma.prismaClient.companyOrganization.findMany({
            where: {
              companyId: {
                in: scopedCompanyIds,
              },
            },
            select: {
              organizationId: true,
            },
          })
        : [];

      const organizationIds = this.uniqueNumbers([
        context.organizationId,
        project?.organizationId,
        requester?.organizationId,
        ...companyOrganizationRows.map((row) => row.organizationId),
      ]);

      const scopeFilters: any[] = [];

      if (scopedCompanyIds.length) {
        scopeFilters.push({
          userCompanies: {
            some: {
              companyId: {
                in: scopedCompanyIds,
              },
              status: {
                in: ['active', 'pending'],
              },
            },
          },
        });
      }

      if (organizationIds.length) {
        scopeFilters.push({
          organizationId: {
            in: organizationIds,
          },
        });
      }

      const scopeLog = `[USERS][findAll] requesterId=${id} projectId=${context.projectId ?? 'none'} companyId=${context.companyId ?? 'none'} organizationId=${context.organizationId ?? 'none'} scopedCompanyIds=${scopedCompanyIds.join(',') || 'none'} scopedOrganizationIds=${organizationIds.join(',') || 'none'} includeRequester=${options.includeRequester === true}`;
      this.logger.info(scopeLog);
      console.log(scopeLog);

      if (!scopeFilters.length) {
        this.logger.info(
          `[USERS][findAll] no company or organization scope for requesterId=${id}`,
        );
        console.log(
          `[USERS][findAll] no company or organization scope for requesterId=${id}`,
        );
        return [];
      }

      const where: any = {
        OR: scopeFilters,
      };

      if (options.includeRequester !== true) {
        where.id = {
          not: id,
        };
      }

      const users = await this.prisma.prismaClient.user.findMany({
        where,
        include: {
          image: true,
          organization: {
            select: {
              id: true,
              name: true,
              organismeType: true,
            },
          },
          userCompanies: {
            where: {
              ...(scopedCompanyIds.length
                ? {
                    companyId: {
                      in: scopedCompanyIds,
                    },
                  }
                : {}),
              status: {
                in: ['active', 'pending'],
              },
            },
            include: {
              company: true,
            },
          },
        },
        orderBy: {
          id: 'desc',
        },
      });

      const resultLog = `[USERS][findAll] raw users count=${users.length}`;
      this.logger.info(resultLog);
      console.log(resultLog);

      return users;
    } catch (error) {
      this.logger.error(`Failed to find users. Error: ${error.message}`);
      throw new Error(error.message || 'Failed to find users');
    }
  }

  private uniqueNumbers(values: Array<number | null | undefined>) {
    return [
      ...new Set(
        values.filter(
          (value): value is number =>
            typeof value === 'number' && Number.isFinite(value),
        ),
      ),
    ];
  }

  async checkUserProjectPermission(
    userId: number,
    projectId: number,
    permissionSlug: string,
  ) {
    const project = await this.prisma.prismaClient.project.findUnique({
      where: { id: projectId },
      select: { createdById: true, userId: true },
    });

    if (project?.createdById === userId || project?.userId === userId) {
      return { status: 'OK' };
    }

    const permission = await this.prisma.prismaClient.permission.findFirst({
      where: { slug: permissionSlug },
    });
    if (!permission) {
      return { status: 'KO', message: "Permission doesn't exist" };
    }
    const activeMembership =
      await this.prisma.prismaClient.userProject.findFirst({
        where: { userId, projectId, status: { in: ['active', 'accepted'] } },
        select: { id: true },
      });
    if (!activeMembership) {
      return {
        status: 'KO',
        message: "User doesn't have an active membership in this project",
      };
    }
    const userProjectPermission =
      await this.prisma.prismaClient.userProjectPermission.findFirst({
        where: { userId, projectId, permissionSlug: permission.slug },
      });
    if (!userProjectPermission) {
      return {
        status: 'KO',
        message: "User doesn't have a permission in this project",
      };
    }
    return { status: 'OK' };
  }

  async checkUserPermission(userId: number, permissionSlug: string) {
    const permission = await this.prisma.prismaClient.permission.findFirst({
      where: { slug: permissionSlug },
    });
    if (!permission) {
      return { status: 'KO', message: "Permission doesn't exist" };
    }
    const userPermission =
      await this.prisma.prismaClient.userPermission.findFirst({
        where: { userId, permissionSlug: permission.slug },
      });
    if (!userPermission) {
      return { status: 'KO', message: "User doesn't have a permission" };
    }
    return { status: 'OK' };
  }

  async deactivateUser(userId: number) {
    try {
      const threeMonthsFromNow = new Date();
      threeMonthsFromNow.setMonth(threeMonthsFromNow.getMonth() + 3);

      const user = await this.prisma.prismaClient.user.update({
        where: { id: userId },
        data: {
          isActive: false,
          deactivatedAt: new Date(),
          deletionScheduledAt: threeMonthsFromNow,
        },
      });

      if (!user) {
        throw new BadRequestException('Utilisateur non trouvé');
      }
      this.logger.info(
        `User account successfully deactivated with ID: ${userId}`,
      );

      return {
        statusCode: 200,
        message: 'Compte utilisateur désactivé avec succès',
      };
    } catch (error) {
      this.logger.error(
        `Error during user deactivation for ID: ${userId}. Error: ${error.message}`,
      );

      throw new BadRequestException(
        error.message || 'Erreur lors de la désactivation du compte',
      );
    }
  }

  async reactivateUser(userId: number) {
    try {
      const user = await this.prisma.prismaClient.user.findUnique({
        where: { id: userId },
      });

      if (!user) {
        throw new BadRequestException('Utilisateur non trouvé');
      }

      if (user.deletionScheduledAt && user.deletionScheduledAt <= new Date()) {
        throw new BadRequestException('La période de réactivation a expiré');
      }

      await this.prisma.prismaClient.user.update({
        where: { id: userId },
        data: {
          isActive: true,
          deactivatedAt: null,
          deletionScheduledAt: null,
        },
      });
      this.logger.info(
        `User account successfully reactivated with ID: ${userId}`,
      );

      return {
        statusCode: 200,
        message: 'Compte utilisateur réactivé avec succès',
      };
    } catch (error) {
      this.logger.error(
        `Error during user reactivation for ID: ${userId}. Error: ${error.message}`,
      );
      throw new BadRequestException(
        error.message || 'Erreur lors de la réactivation du compte',
      );
    }
  }

  async deactivateAdminUser(userId: number) {
    try {
      const user = await this.prisma.prismaClient.user.update({
        where: { id: userId },
        data: {
          isActive: false,
        },
      });

      if (!user) {
        throw new BadRequestException('Utilisateur non trouvé');
      }
      this.logger.info(
        `User account successfully deactivated with ID: ${userId}`,
      );

      return {
        statusCode: 200,
        message: 'Compte utilisateur désactivé avec succès',
      };
    } catch (error) {
      this.logger.error(
        `Error during user deactivation for ID: ${userId}. Error: ${error.message}`,
      );

      throw new BadRequestException(
        error.message || 'Erreur lors de la désactivation du compte',
      );
    }
  }

  async reactivateAdminUser(userId: number) {
    try {
      const user = await this.prisma.prismaClient.user.findUnique({
        where: { id: userId },
      });

      if (!user) {
        throw new BadRequestException('Utilisateur non trouvé');
      }

      if (user.deletionScheduledAt && user.deletionScheduledAt <= new Date()) {
        throw new BadRequestException('La période de réactivation a expiré');
      }

      await this.prisma.prismaClient.user.update({
        where: { id: userId },
        data: {
          isActive: true,
          deactivatedAt: null,
          deletionScheduledAt: null,
        },
      });
      this.logger.info(
        `User account successfully reactivated with ID: ${userId}`,
      );

      return {
        statusCode: 200,
        message: 'Compte utilisateur réactivé avec succès',
      };
    } catch (error) {
      this.logger.error(
        `Error during user reactivation for ID: ${userId}. Error: ${error.message}`,
      );
      throw new BadRequestException(
        error.message || 'Erreur lors de la réactivation du compte',
      );
    }
  }

  // demote/promote admin user
  async makeAdmin(userId: number) {
    try {
      // Check if user exists
      const user = await this.prisma.prismaClient.user.findUnique({
        where: { id: userId },
      });

      if (!user) {
        throw new BadRequestException('Utilisateur non trouvé');
      }

      if (user.isAdmin) {
        throw new BadRequestException("L'utilisateur est déjà administrateur");
      }

      // Update user to admin
      const updatedUser = await this.prisma.prismaClient.user.update({
        where: { id: userId },
        data: { isAdmin: true },
        select: {
          id: true,
          email: true,
          firstname: true,
          lastname: true,
          isAdmin: true,
        },
      });

      this.logger.info(`User ${userId} has been granted admin privileges`);

      if (updatedUser.email) {
        const fullName =
          `${updatedUser.firstname ?? ''} ${updatedUser.lastname ?? ''}`.trim();
        await this.mailService.sendAdminPromotionEmail(
          updatedUser.email,
          fullName || undefined,
        );
      }

      return {
        statusCode: 200,
        message: 'Droits administrateur accordés avec succès',
        data: updatedUser,
      };
    } catch (error) {
      this.logger.error(
        `Failed to grant admin privileges to user ${userId}: ${error.message}`,
      );
      if (error instanceof BadRequestException) {
        throw error;
      }
      throw new BadRequestException(
        "Échec de l'octroi des droits administrateur",
      );
    }
  }

  async demoteAdmin(userId: number) {
    try {
      // Check if user exists
      const user = await this.prisma.prismaClient.user.findUnique({
        where: { id: userId },
      });

      if (!user) {
        throw new BadRequestException('Utilisateur non trouvé');
      }

      if (!user.isAdmin) {
        throw new BadRequestException("L'utilisateur n'est pas administrateur");
      }

      // Update user to remove admin access
      const updatedUser = await this.prisma.prismaClient.user.update({
        where: { id: userId },
        data: { isAdmin: false },
        select: {
          id: true,
          email: true,
          firstname: true,
          lastname: true,
          isAdmin: true,
        },
      });

      this.logger.info(`Admin privileges removed from user ${userId}`);

      return {
        statusCode: 200,
        message: 'Droits administrateur retirés avec succès',
        data: updatedUser,
      };
    } catch (error) {
      this.logger.error(
        `Failed to remove admin privileges from user ${userId}: ${error.message}`,
      );

      if (error instanceof BadRequestException) {
        throw error;
      }

      throw new BadRequestException(
        'Échec du retrait des droits administrateur',
      );
    }
  }

  async inviteUser(inviteUserDto: InviteUserDto) {
    const { email } = inviteUserDto;

    try {
      // Check if the email already exists
      const existingUser = await this.prisma.prismaClient.user.findUnique({
        where: { email: email },
      });

      if (existingUser) {
        throw new BadRequestException(
          'Un utilisateur avec cet email existe déjà',
        );
      }

      // Extract first and last name from the email address
      const [firstName, lastName] = email.split('@')[0].split('.');

      // Generate a random password
      const plainPassword = this.generateRandomPassword(10);

      // Hash the password before storing
      const hashedPassword = await bcrypt.hash(plainPassword, 10);

      // Create the new user in the database
      const newUser = await this.prisma.prismaClient.user.create({
        data: {
          email: email.toLowerCase().trim(),
          firstname: firstName.charAt(0).toUpperCase() + firstName.slice(1),
          lastname: lastName
            ? lastName.charAt(0).toUpperCase() + lastName.slice(1)
            : '',
          password: hashedPassword,
          isActive: false,
        },
      });

      try {
        // Use the mail service to send the invitation email with the plain password
        await this.mailService.sendInvitationEmail(
          newUser.email,
          plainPassword,
        );
        this.logger.info(`Invitation email sent successfully to: ${email}`);

        return {
          statusCode: 200,
          data: { newUser },
        };
      } catch (emailError) {
        // If email fails, delete the created user to maintain consistency
        await this.prisma.prismaClient.user.delete({
          where: { id: newUser.id },
        });
        this.logger.error(
          `Failed to send invitation email: ${emailError.message}`,
        );
        throw new BadRequestException(
          "L'invitation a été créée mais l'email n'a pas pu être envoyé",
        );
      }
    } catch (error) {
      this.logger.error(`Error in inviteUser: ${error.message}`);
      if (error instanceof BadRequestException) {
        throw error;
      }
      throw new BadRequestException(
        error.message || "Une erreur s'est produite lors de l'invitation",
      );
    }
  }

  private getAppStoreUrl() {
    return process.env.APP_STORE_URL ?? 'https://apps.apple.com';
  }

  private getPlayStoreUrl() {
    return process.env.PLAY_STORE_URL ?? 'https://play.google.com/store';
  }

  private buildInviteLink(token: string) {
    const baseUrl =
      process.env.APP_INVITE_URL ?? 'constructiondashboard://invite';
    const separator = baseUrl.includes('?') ? '&' : '?';
    return `${baseUrl}${separator}token=${encodeURIComponent(token)}`;
  }

  private normalizeProjectIds(projectIds?: number[]) {
    return [
      ...new Set(
        (projectIds ?? [])
          .map((projectId) => Number(projectId))
          .filter((projectId) => Number.isInteger(projectId) && projectId > 0),
      ),
    ];
  }

  private async ensureProjectsBelongToInviteScope(
    projectIds: number[],
    organizationId: number | undefined,
    companyId: number,
  ) {
    if (!projectIds.length) {
      return;
    }

    const projects = await this.prisma.prismaClient.project.findMany({
      where: {
        id: { in: projectIds },
        ...(organizationId
          ? { organizationId }
          : {
              organization: {
                companyOrganizations: {
                  some: { companyId },
                },
              },
            }),
      },
      select: { id: true },
    });

    const allowedProjectIds = new Set(projects.map((project) => project.id));
    const missingProjectIds = projectIds.filter(
      (projectId) => !allowedProjectIds.has(projectId),
    );

    if (missingProjectIds.length) {
      throw new BadRequestException(
        `Projects outside invitation scope: ${missingProjectIds.join(', ')}`,
      );
    }
  }

  private buildOrganizationInviteToken(payload: {
    email: string;
    inviterId: number;
    organizationId?: number;
    companyId?: number;
    firstname?: string;
    lastname?: string;
    role?: string;
    projectIds?: number[];
  }) {
    return jwt.sign(
      {
        ...payload,
        type: 'organization-invite',
        jti: crypto.randomUUID(),
      },
      process.env.JWT_TOKEN,
      { expiresIn: '7d' },
    );
  }

  async inviteCompanyUser(
    inviteCompanyUserDto: InviteCompanyUserDto,
    inviterId: number,
  ) {
    const email = inviteCompanyUserDto.email.toLowerCase().trim();

    try {
      const inviterCompanyMembership =
        await this.prisma.prismaClient.userCompany.findFirst({
          where: {
            userId: inviterId,
            status: 'active',
          },
          include: {
            company: true,
            user: {
              select: {
                organizationId: true,
              },
            },
          },
        });

      if (!inviterCompanyMembership?.company) {
        throw new BadRequestException('Inviter is not attached to any company');
      }

      const company = inviterCompanyMembership.company;
      let organizationId = inviteCompanyUserDto.organizationId
        ? Number(inviteCompanyUserDto.organizationId)
        : (inviterCompanyMembership.user?.organizationId ?? undefined);

      if (organizationId) {
        const companyOrganization =
          await this.prisma.prismaClient.companyOrganization.findFirst({
            where: {
              companyId: company.id,
              organizationId,
            },
            select: {
              organizationId: true,
            },
          });

        if (!companyOrganization) {
          throw new BadRequestException(
            "L'organisation ne correspond pas a cette entreprise",
          );
        }
      } else {
        const firstCompanyOrganization =
          await this.prisma.prismaClient.companyOrganization.findFirst({
            where: {
              companyId: company.id,
            },
            orderBy: {
              id: 'asc',
            },
            select: {
              organizationId: true,
            },
          });

        organizationId = firstCompanyOrganization?.organizationId;
      }

      const projectIds = this.normalizeProjectIds(
        inviteCompanyUserDto.projectIds,
      );
      await this.ensureProjectsBelongToInviteScope(
        projectIds,
        organizationId,
        company.id,
      );

      const existingUser = await this.prisma.prismaClient.user.findUnique({
        where: { email },
      });

      if (existingUser) {
        const existingCompanyLink =
          await this.prisma.prismaClient.userCompany.findFirst({
            where: {
              userId: existingUser.id,
              companyId: company.id,
            },
          });

        if (existingCompanyLink) {
          throw new BadRequestException(
            'Cet utilisateur appartient déjà à cette entreprise',
          );
        }
      }

      const persistedUser = await this.prisma.prismaClient.$transaction(
        async (tx) => {
          let user = existingUser;

          if (!user) {
            user = await tx.user.create({
              data: {
                email,
                firstname: inviteCompanyUserDto.firstname?.trim() || '',
                lastname: inviteCompanyUserDto.lastname?.trim() || '',
                ...(organizationId ? { organizationId } : {}),
              },
            });
          } else if (organizationId && user.organizationId !== organizationId) {
            user = await tx.user.update({
              where: { id: user.id },
              data: { organizationId },
            });
          }

          const existingMembership = await tx.userCompany.findFirst({
            where: {
              userId: user.id,
              companyId: company.id,
            },
          });

          if (!existingMembership) {
            await tx.userCompany.create({
              data: {
                userId: user.id,
                companyId: company.id,
                role: inviteCompanyUserDto.role ?? 'member',
                status: 'pending',
              },
            });
          }

          if (projectIds.length) {
            await tx.userProject.updateMany({
              where: {
                userId: user.id,
                projectId: { in: projectIds },
                role: 'member',
                status: { in: ['accepted', 'rejected'] },
              },
              data: { status: 'pending' },
            });

            await tx.userProject.createMany({
              data: projectIds.map((projectId) => ({
                userId: user.id,
                projectId,
                role: 'member',
                status: 'pending',
              })),
              skipDuplicates: true,
            });
          }

          return user;
        },
      );

      const token = this.buildOrganizationInviteToken({
        email,
        inviterId,
        companyId: company.id,
        organizationId,
        firstname: inviteCompanyUserDto.firstname ?? undefined,
        lastname: inviteCompanyUserDto.lastname ?? undefined,
        role: inviteCompanyUserDto.role ?? 'member',
        projectIds,
      });

      const inviteLink = this.buildInviteLink(token);

      await this.mailService.sendCompanyInvitation(
        email,
        inviteLink,
        inviteCompanyUserDto.firstname?.trim() || email.split('@')[0],
        company.name,
        company.name,
        this.getAppStoreUrl(),
        this.getPlayStoreUrl(),
        token,
      );

      this.logger.info(
        `[INVITE] inviteCompanyUser userId=${persistedUser.id} organizationId=${organizationId ?? 'none'} projectAssignments=${projectIds.length}`,
      );

      return {
        statusCode: 200,
        message: 'Invitation envoyée avec succès',
        data: {
          userId: persistedUser.id,
          email,
          companyId: company.id,
          organizationId: organizationId ?? null,
          projectIds,
          inviteLink,
        },
      };
    } catch (error) {
      this.logger.error(`inviteCompanyUser failed: ${error.message}`);

      throw new BadRequestException(
        error.message || 'Échec de l’envoi de l’invitation',
      );
    }
  }

  async acceptCompanyInvite(data: SetPasswordFromInviteDto) {
    try {
      const decoded = jwt.verify(data.token, process.env.JWT_TOKEN) as {
        type?: string;
        email?: string;
        companyId?: number;
        organizationId?: number;
        firstname?: string;
        lastname?: string;
        role?: string;
        projectIds?: number[];
      };

      if (
        decoded.type !== 'organization-invite' ||
        !decoded.email ||
        !decoded.companyId
      ) {
        throw new BadRequestException('Token d’invitation invalide');
      }

      const company = await this.prisma.prismaClient.company.findUnique({
        where: { id: decoded.companyId },
      });

      if (!company) {
        throw new BadRequestException('Entreprise introuvable');
      }

      const inviteEmail = decoded.email.toLowerCase().trim();
      const existingUser = await this.prisma.prismaClient.user.findUnique({
        where: { email: inviteEmail },
      });

      let organizationId = decoded.organizationId
        ? Number(decoded.organizationId)
        : undefined;

      if (!organizationId && existingUser?.organizationId) {
        const existingUserCompanyOrganization =
          await this.prisma.prismaClient.companyOrganization.findFirst({
            where: {
              companyId: company.id,
              organizationId: existingUser.organizationId,
            },
            select: {
              organizationId: true,
            },
          });

        organizationId = existingUserCompanyOrganization?.organizationId;
      }

      if (organizationId) {
        const companyOrganization =
          await this.prisma.prismaClient.companyOrganization.findFirst({
            where: {
              companyId: company.id,
              organizationId,
            },
            select: {
              organizationId: true,
            },
          });

        if (!companyOrganization) {
          throw new BadRequestException(
            "L'organisation ne correspond pas a cette entreprise",
          );
        }
      } else {
        const firstCompanyOrganization =
          await this.prisma.prismaClient.companyOrganization.findFirst({
            where: {
              companyId: company.id,
            },
            orderBy: {
              id: 'asc',
            },
            select: {
              organizationId: true,
            },
          });

        organizationId = firstCompanyOrganization?.organizationId;
      }

      const projectIds = this.normalizeProjectIds(decoded.projectIds);
      await this.ensureProjectsBelongToInviteScope(
        projectIds,
        organizationId,
        company.id,
      );

      const hashedPassword = await bcrypt.hash(data.password, 10);

      const firstName = decoded.firstname?.trim() || inviteEmail.split('@')[0];

      const lastName = decoded.lastname?.trim() || '';

      let user;

      if (existingUser) {
        user = await this.prisma.prismaClient.user.update({
          where: { id: existingUser.id },
          data: {
            password: hashedPassword,
            isActive: true,
            firstname: existingUser.firstname || firstName,
            lastname: existingUser.lastname || lastName,
            ...(organizationId ? { organizationId } : {}),
          },
        });
      } else {
        user = await this.prisma.prismaClient.user.create({
          data: {
            email: inviteEmail,
            firstname: firstName,
            lastname: lastName,
            password: hashedPassword,
            isActive: true,
            ...(organizationId ? { organizationId } : {}),
          },
        });
      }

      const existingMembership =
        await this.prisma.prismaClient.userCompany.findFirst({
          where: {
            userId: user.id,
            companyId: company.id,
          },
        });

      if (existingMembership) {
        await this.prisma.prismaClient.userCompany.update({
          where: {
            id: existingMembership.id,
          },
          data: {
            status: 'active',
          },
        });
      } else {
        await this.prisma.prismaClient.userCompany.create({
          data: {
            userId: user.id,
            companyId: company.id,
            role: decoded.role ?? 'member',
            status: 'active',
          },
        });
      }

      let createdAssignedProjectMembershipCount = 0;
      if (projectIds.length) {
        await this.prisma.prismaClient.userProject.updateMany({
          where: {
            userId: user.id,
            projectId: { in: projectIds },
            role: 'member',
            status: { in: ['pending', 'accepted', 'rejected'] },
          },
          data: { status: 'active' },
        });

        const createdAssignedProjectMemberships =
          await this.prisma.prismaClient.userProject.createMany({
            data: projectIds.map((projectId) => ({
              userId: user.id,
              projectId,
              role: 'member',
              status: 'active',
            })),
            skipDuplicates: true,
          });

        createdAssignedProjectMembershipCount =
          createdAssignedProjectMemberships.count;
      }

      const projectScope: any = organizationId
        ? { project: { organizationId } }
        : {
            project: {
              organization: {
                companyOrganizations: {
                  some: { companyId: company.id },
                },
              },
            },
          };

      const activatedProjectMemberships =
        await this.prisma.prismaClient.userProject.updateMany({
          where: {
            userId: user.id,
            status: { in: ['pending', 'accepted'] },
            ...projectScope,
          },
          data: { status: 'active' },
        });

      this.logger.info(
        `[INVITE] acceptCompanyInvite userId=${user.id} organizationId=${organizationId ?? 'none'} activatedProjectMemberships=${activatedProjectMemberships.count} createdProjectMemberships=${createdAssignedProjectMembershipCount}`,
      );

      const token = await this.generateToken(user);

      return {
        statusCode: 200,
        message: 'Invitation acceptée avec succès',
        data: {
          user: this.sanitizeUserForResponse(user),
          token,
        },
      };
    } catch (error) {
      this.logger.error(`acceptCompanyInvite failed: ${error.message}`);

      throw new BadRequestException(
        error.message || 'Échec de l’acceptation de l’invitation',
      );
    }
  }

  async socialAuth(socialAuthDto: SocialAuthDto, isLogin: boolean = false) {
    try {
      let userInfo;

      switch (socialAuthDto.provider) {
        case SocialProvider.GOOGLE:
          userInfo = await this.validateGoogleToken(socialAuthDto.token);
          break;
        case SocialProvider.MICROSOFT:
          userInfo = await this.validateMicrosoftToken(socialAuthDto.token);
          break;
        case SocialProvider.APPLE:
          userInfo = await this.validateAppleToken(socialAuthDto.token);
          break;
        default:
          throw new Error('Invalid provider');
      }

      // Check if user exists
      let user = await this.prisma.prismaClient.user.findUnique({
        where: { email: userInfo.email },
      });

      if (user && !isLogin) {
        throw new BadRequestException(
          `Cette adresse e-mail est déjà associée à un compte ${socialAuthDto.provider.toLowerCase()}`,
        );
      }

      if (!user && isLogin) {
        throw new BadRequestException(
          `Aucun compte trouvé avec cette adresse e-mail`,
        );
      }

      if (!user) {
        // Create new user
        user = await this.prisma.prismaClient.user.create({
          data: {
            email: userInfo.email,
            firstname: userInfo.firstname,
            lastname: userInfo.lastname,
            isActive: true,
            isConfirmed: true,
          },
        });
      }

      // Generate JWT token using existing generateToken method
      const token = await this.generateToken(user);

      return {
        user: {
          id: user.id,
          email: user.email,
          firstname: user.firstname,
          lastname: user.lastname,
          isActive: user.isActive,
          isConfirmed: user.isConfirmed,
        },
        token,
      };
    } catch (error) {
      throw new Error(error.message || 'Social authentication failed');
    }
  }

  async validateGoogleToken(token: string) {
    try {
      const admin = await import('firebase-admin');

      if (!admin.apps.length) {
        admin.initializeApp({
          credential: admin.credential.applicationDefault(),
        });
      }

      const decoded = await admin.auth().verifyIdToken(token);

      if (!decoded.email) {
        throw new Error('Firebase token email missing');
      }

      return {
        email: decoded.email,
        firstname: decoded.name?.split(' ')[0] ?? '',
        lastname: decoded.name?.split(' ').slice(1).join(' ') ?? '',
        socialId: decoded.uid,
      };
    } catch (error) {
      console.log('FIREBASE VERIFY ERROR =', error);
      throw new Error('Invalid Firebase token');
    }
  }

  async validateMicrosoftToken(token: string) {
    try {
      const response = await axios.get('https://graph.microsoft.com/v1.0/me', {
        headers: {
          Authorization: `Bearer ${token}`,
        },
      });

      const profile = response.data;

      return {
        email: profile.mail || profile.userPrincipalName,
        firstname: profile.givenName,
        lastname: profile.surname,
        socialId: profile.id,
      };
    } catch (error) {
      throw new Error('Invalid Microsoft token');
    }
  }

  async validateAppleToken(token: string) {
    try {
      const decodedToken = jwt.decode(token) as any;

      if (!decodedToken || !decodedToken.sub || !decodedToken.email) {
        throw new Error('Invalid Apple identity token');
      }

      return {
        email: decodedToken.email,
        firstname: decodedToken.name?.firstName,
        lastname: decodedToken.name?.lastName,
        socialId: decodedToken.sub,
      };
    } catch (error) {
      throw new Error('Invalid Apple token');
    }
  }

  /**
   * Update device token for a user
   * @param userId - The ID of the user
   * @param deviceToken - The device token to be updated
   * @returns The updated user object
   */
  async updateDeviceToken(userId: number, deviceToken: string) {
    try {
      // Check if user exists
      const user = await this.prisma.prismaClient.user.findUnique({
        where: { id: userId },
      });

      if (!user) {
        throw new Error('User not found');
      }

      // Update the user's device token
      const updatedUser = await this.prisma.prismaClient.user.update({
        where: { id: userId },
        data: { deviceToken },
      });

      this.logger.info(
        `Device token updated successfully for user ID: ${userId}`,
      );

      return {
        statusCode: 200,
        message: 'Device token updated successfully',
        data: {
          id: updatedUser.id,
          email: updatedUser.email,
          deviceToken: updatedUser.deviceToken,
        },
      };
    } catch (error) {
      this.logger.error(
        `Failed to update device token for user ID: ${userId}. Error: ${error.message}`,
      );
      throw new Error(error.message || 'Failed to update device token');
    }
  }

  /**
   * Resend activation code to an existing user
   * @param email - The email of the user
   * @returns Success message or error
   */
  async resendActivationCode(email: string) {
    try {
      // Check if the user exists
      const existingUser = await this.prisma.prismaClient.user.findUnique({
        where: { email },
      });

      // If the user does not exist, throw an error
      if (!existingUser) {
        throw new Error('User with this email does not exist');
      }

      // If the user exists and is already active, throw an error
      if (existingUser.isActive) {
        throw new Error('User is already active');
      }

      // Generate a new 4-digit activation code
      const activationCode = Math.floor(1000 + Math.random() * 9000).toString(); // Generates a number between 1000 and 9999

      // Hash the activation code
      const hashedActivationCode = await bcrypt.hash(activationCode, 10);

      // Update the user with the new activation code
      await this.prisma.prismaClient.user.update({
        where: { email },
        data: {
          activationCode: hashedActivationCode,
        },
      });

      // Use the mail service to send the activation code email
      await this.mailService.sendActivationCode(email, activationCode);
      this.logger.info(`Activation code resent successfully to: ${email}`);

      return {
        statusCode: 200,
        message: 'Activation code resent successfully',
      };
    } catch (error) {
      this.logger.error(
        `Error in resending activation code to ${email}:`,
        error,
      );
      throw new Error(error.message || 'Failed to resend activation code');
    }
  }

  /**
   * Delete a user permanently from the system
   * @param userId - The ID of the user to delete
   * @returns Success message or error
   */
  async deleteUser(userId: number) {
    try {
      this.logger.info(
        `[DELETE USER DEBUG] Starting hard delete with dependency cleanup for userId=${userId}`,
      );

      // Check if the user exists
      const user = await this.prisma.prismaClient.user.findUnique({
        where: { id: userId },
      });

      if (!user) {
        throw new Error('User not found');
      }

      await this.prisma.prismaClient.$transaction(async (tx) => {
        const reserves = await tx.reserve.findMany({
          where: { userId },
          select: { id: true },
        });
        const reserveIds = reserves.map((reserve) => reserve.id);

        this.logger.info(
          `[DELETE USER DEBUG] userId=${userId} reserves=${reserveIds.length}`,
        );

        if (reserveIds.length > 0) {
          await tx.marker.deleteMany({
            where: { reserveId: { in: reserveIds } },
          });
          await tx.reserve.deleteMany({
            where: { id: { in: reserveIds } },
          });
        }

        await tx.journalHistory.deleteMany({
          where: {
            OR: [
              { userId },
              {
                journal: {
                  userId,
                },
              },
            ],
          },
        });

        await tx.journalChantier.deleteMany({
          where: { userId },
        });

        await tx.objectionList.deleteMany({
          where: { userId },
        });

        await tx.comment.deleteMany({
          where: { userId },
        });

        await tx.pVCommentUser.deleteMany({
          where: { userId },
        });

        await tx.pVUser.deleteMany({
          where: { userId },
        });

        await tx.subscriptionUser.deleteMany({
          where: { userId },
        });

        await tx.notification.deleteMany({
          where: { userId },
        });

        await tx.userPermission.deleteMany({
          where: { userId },
        });

        await tx.userProjectPermission.deleteMany({
          where: { userId },
        });

        await tx.userProject.deleteMany({
          where: { userId },
        });

        await tx.userCompany.deleteMany({
          where: { userId },
        });

        await tx.eventUser.deleteMany({
          where: { userId },
        });

        await tx.activityUser.deleteMany({
          where: { userId },
        });

        await tx.defectUser.deleteMany({
          where: { userId },
        });

        await tx.defect.updateMany({
          where: { userId },
          data: { userId: null },
        });

        await tx.user.delete({
          where: { id: userId },
        });
      });

      this.logger.info(`User with ID ${userId} has been permanently deleted`);
      return { statusCode: 200, message: 'User has been permanently deleted' };
    } catch (error) {
      this.logger.error(
        `Failed to delete user with ID ${userId}. Error: ${error.message}`,
      );
      throw new Error(error.message || `Failed to delete user ${userId}`);
    }
  }

  async setPasswordFromInvite(data: SetPasswordFromInviteDto) {
    try {
      try {
        const decoded = jwt.verify(data.token, process.env.JWT_TOKEN) as {
          type?: string;
        };

        if (decoded?.type === 'organization-invite') {
          return this.acceptCompanyInvite(data);
        }
      } catch (_) {
        // Fall back to the legacy resetToken invitation flow below.
      }

      const user = await this.prisma.prismaClient.user.findFirst({
        where: {
          resetToken: data.token,
        },
      });

      if (!user) {
        throw new BadRequestException('Invalid or expired invitation token');
      }

      const hashedPassword = await bcrypt.hash(data.password, 10);

      await this.prisma.prismaClient.user.update({
        where: { id: user.id },
        data: {
          password: hashedPassword,
          resetToken: null,
        },
      });

      return {
        statusCode: 200,
        message: 'Password created successfully',
      };
    } catch (error) {
      if (error instanceof HttpException) {
        throw error;
      }

      throw new InternalServerErrorException(
        error.message || 'Failed to set password from invite',
      );
    }
  }

  async createProUser(data: CreateProUserDto) {
    try {
      data.seats = 1;

      const existingUser = await this.prisma.prismaClient.user.findUnique({
        where: { email: data.email },
      });

      if (existingUser) {
        throw new Error('Email already exists');
      }

      if (data.stripeSessionId && data.stripeSessionId.trim() !== '') {
        const existingCompany =
          await this.prisma.prismaClient.company.findFirst({
            where: { stripeSessionId: data.stripeSessionId },
          });

        if (existingCompany) {
          throw new Error('This Stripe session has already been processed');
        }
      }

      const hashedPassword = await bcrypt.hash(data.password, 10);
      const sub = data.subscriptionData;

      const result = await this.prisma.prismaClient.$transaction(async (tx) => {
        const company = await tx.company.create({
          data: {
            name: data.companyName,
            organismeType: data.organismeType ?? null,

            plan: sub?.plan || 'pro',
            seats: 1,

            billingEmail: sub?.billingEmail || data.email,
            billingCountry: sub?.billingCountry || null,

            stripeCustomerId: data.stripeCustomerId || null,
            stripeSessionId: data.stripeSessionId || null,

            subscriptionStatus: sub?.status || 'active',
          },
        });

        const user = await tx.user.create({
          data: {
            firstname: data.firstname,
            lastname: data.lastname,
            function: data.function,
            email: data.email,
            phone: data.phone,
            password: hashedPassword,
            resetToken: '',
            isActive: true,
            isConfirmed: true,
            isAdmin: data.isAdmin ?? true,
          },
        });

        await tx.userCompany.create({
          data: {
            userId: user.id,
            companyId: company.id,
            role: 'owner',
            status: 'active',
          },
        });

        const now = new Date();
        const billingInterval = sub?.billingInterval || 'month';

        const currentPeriodStart = sub?.currentPeriodStart
          ? new Date(sub.currentPeriodStart)
          : now;

        const currentPeriodEnd = sub?.currentPeriodEnd
          ? new Date(sub.currentPeriodEnd)
          : this.calculateCurrentPeriodEnd(currentPeriodStart, billingInterval);

        const month = sub?.month ?? currentPeriodStart.getMonth() + 1;
        const year = sub?.year ?? currentPeriodStart.getFullYear();

        const subscription = await tx.subscription.create({
          data: {
            companyId: company.id,

            plan: sub?.plan || 'pro',
            type: sub?.type || 'stripe',
            status: sub?.status || 'active',
            seats: 1,
            month,
            year,

            billingInterval,
            currentPeriodStart,
            currentPeriodEnd,
            cancelAtPeriodEnd: sub?.cancelAtPeriodEnd ?? false,
            trialEndsAt: sub?.trialEndsAt ? new Date(sub.trialEndsAt) : null,

            amountPaid: sub?.amountPaid != null ? Number(sub.amountPaid) : null,
            priceTotal: sub?.priceTotal != null ? Number(sub.priceTotal) : 0,
            price: sub?.pricePerSeat != null ? Number(sub.pricePerSeat) : 0,
            currency: sub?.currency || 'TND',
            paymentDate: sub?.paymentDate ? new Date(sub.paymentDate) : now,
            paymentStatus: sub?.paymentStatus || 'paid',

            stripeSubscriptionId: sub?.stripeSubscriptionId || null,
            stripeSessionId:
              sub?.stripeSessionId || data.stripeSessionId || null,
            stripeCustomerId:
              sub?.stripeCustomerId || data.stripeCustomerId || null,
            stripeInvoiceId: sub?.stripeInvoiceId || null,
            stripePriceId: sub?.stripePriceId || null,
            stripeProductId: sub?.stripeProductId || null,
            stripePaymentIntentId: sub?.stripePaymentIntentId || null,

            billingEmail: sub?.billingEmail || data.email,
            billingCountry: sub?.billingCountry || null,

            ...(sub?.billingAddress &&
            typeof sub.billingAddress === 'object' &&
            Object.keys(sub.billingAddress).length > 0
              ? { billingAddress: sub.billingAddress as object }
              : {}),
          },
        });

        await tx.subscriptionUser.create({
          data: {
            userId: user.id,
            subscriptionId: subscription.id,
          },
        });

        const token = await this.generateToken(user);

        return { user, company, subscription, token };
      });

      this.logger.info(
        `✅ Pro user created successfully ID: ${result.user.id}`,
      );

      return {
        statusCode: 200,
        data: {
          user: result.user,
          company: result.company,
          subscription: result.subscription,
          token: result.token,
        },
      };
    } catch (error) {
      this.logger.error(
        `Failed to register pro user: ${sanitizeLogValue(error)}`,
      );
      throw new Error(
        error instanceof Error ? error.message : 'Failed to register pro user',
      );
    }
  }

  private calculateCurrentPeriodEnd(
    startDate: Date,
    billingInterval: string,
  ): Date {
    const endDate = new Date(startDate);

    switch (billingInterval) {
      case 'year':
        endDate.setFullYear(endDate.getFullYear() + 1);
        break;

      case 'month':
      default:
        endDate.setMonth(endDate.getMonth() + 1);
        break;
    }

    return endDate;
  }

  private userCompanyInclude() {
    return {
      userCompanies: {
        where: {
          status: {
            in: ['active', 'pending'],
          },
        },
        include: {
          company: {
            select: {
              id: true,
              name: true,
              organismeType: true,
              plan: true,
              subscriptionStatus: true,
            },
          },
        },
      },
    };
  }
}
