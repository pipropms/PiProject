import {
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { CreateUserProjectDto } from './dto/create-user-project.dto';
import { CreateUserProjectsDto } from './dto/create-user-projects.dto';
import { UpdateUserProjectDto } from './dto/update-user-project.dto';
import { PrismaService } from '../prisma/prisma.service';
import { MailService } from '../mail/mail.service';
import { NotificationService } from '../notification/notification.service';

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

@Injectable()
export class UserProjectsService {
  constructor(
    private prisma: PrismaService,
    private mailService: MailService,
    private notificationService: NotificationService,
  ) {}

  async create(
    createUserProjectDto: CreateUserProjectDto,
    requesterId?: number,
  ) {
    try {
      await this.ensureCanManageProjectMember(
        Number(requesterId),
        createUserProjectDto.projectId,
        createUserProjectDto.userId,
        { requireTargetMembership: false },
      );
      const userProjectData = {
        ...createUserProjectDto,
        status: normalizeUserProjectStatus(createUserProjectDto.status),
      };
      const newUserProject = await this.prisma.prismaClient.userProject.create({
        data: userProjectData,
      });
      await this.notifyProjectMemberChange(
        userProjectData.userId,
        userProjectData.projectId,
        userProjectData.status === 'pending'
          ? `Vous avez ete invite a rejoindre ce projet.`
          : `Vous avez ete ajoute a ce projet.`,
        userProjectData.status === 'pending' ? 'pending' : 'info',
      );
      return newUserProject.id;
    } catch (error) {
      if (error instanceof ForbiddenException) throw error;
      throw new Error(error.message || 'Failed to Create User Project');
    }
  }

  async createMany(
    CreateUserProjectsDto: CreateUserProjectsDto,
    requesterId?: number,
  ) {
    try {
      for (const userProject of CreateUserProjectsDto.userProjects ?? []) {
        await this.ensureCanManageProjectMember(
          Number(requesterId),
          userProject.projectId,
          userProject.userId,
          { requireTargetMembership: false },
        );
      }
      const newUserProject =
        await this.prisma.prismaClient.userProject.createMany({
          data: (CreateUserProjectsDto.userProjects ?? []).map(
            (userProject) => ({
              ...userProject,
              status: normalizeUserProjectStatus(userProject.status),
            }),
          ),
        });
      await Promise.all(
        (CreateUserProjectsDto.userProjects ?? []).map((userProject) => {
          const status = normalizeUserProjectStatus(userProject.status);
          return (
          this.notifyProjectMemberChange(
            userProject.userId,
            userProject.projectId,
            status === 'pending'
              ? `Vous avez ete invite a rejoindre ce projet.`
              : `Vous avez ete ajoute a ce projet.`,
            status === 'pending' ? 'pending' : 'info',
          )
          );
        }),
      );
      return true;
    } catch (error) {
      if (error instanceof ForbiddenException) throw error;
      throw new Error(error.message || 'Failed to Create User Project');
    }
  }

  //avec exception pour le user connecté
  async findAll(userId: number) {
    try {
      const numericUserId = Number(userId);
      if (!Number.isFinite(numericUserId)) {
        return [];
      }

      console.log('🔍 userId reçu:', userId); // ✅ voir si userId est correct

      const projects = await this.prisma.prismaClient.project.findMany({
        where: {
          OR: [
            { createdById: numericUserId },
            { userId: numericUserId },
            {
              userProjects: {
                some: {
                  userId: numericUserId,
                  status: activeUserProjectStatusFilter(),
                },
              },
            },
          ],
        },
      });

      console.log(
        '📦 userProjects trouvés:',
        JSON.stringify(projects, null, 2),
      ); // ✅ voir ce que Prisma retourne

      return projects;
    } catch (error) {
      throw new Error(error.message || 'Failed to Find All User Projects');
    }
  }

  // ✅ Fonction 2 — NOUVELLE — Tous les projets sans exception
  async findAllProjects() {
    try {
      const userProjects = await this.prisma.prismaClient.userProject.findMany({
        include: {
          project: true,
        },
      });

      return userProjects.map((up) => up.project);
    } catch (error) {
      throw new Error(error.message || 'Failed to Find All Projects');
    }
  }

  /**
   * Updates the status of notifications related to a specific entity and entityId
   * @param userId The ID of the user who owns the notification
   * @param entity The entity type (e.g., 'project_invitation')
   * @param entityId The ID of the entity
   * @param status The new status ('accepted', 'rejected', or 'pending')
   */
  async updateNotificationStatus(
    userId: number,
    entity: string,
    entityId: number,
    status: 'accepted' | 'rejected' | 'pending',
  ): Promise<void> {
    try {
      await this.notificationService.updateNotificationStatus(
        userId,
        entity,
        entityId,
        status,
      );
    } catch (error) {
      console.error(`Error updating notification status to ${status}:`, error);
      // We don't want to throw the error here as it might interrupt the main flow
      // Just log it and continue
    }
  }

  async findOne(id: number, requesterId?: number) {
    try {
      const userProject = await this.prisma.prismaClient.userProject.findFirst({
        where: {
          id: id,
        },
      });

      if (userProject) {
        await this.ensureCanManageProjectMember(
          Number(requesterId),
          userProject.projectId,
          userProject.userId,
        );
        return { statusCode: 200, data: userProject };
      } else {
        throw new Error(`Failed to Find User Project ${id}`);
      }
    } catch (error) {
      if (error instanceof ForbiddenException) throw error;
      throw new Error(error.message || `Failed to Find User Project ${id}`);
    }
  }

  async update(
    id: number,
    updateUserProjectDto: UpdateUserProjectDto,
    requesterId?: number,
  ) {
    try {
      const existingUserProject =
        await this.prisma.prismaClient.userProject.findFirst({
          where: { id },
        });
      if (!existingUserProject) {
        throw new Error(`Failed to Find User Project ${id}`);
      }
      await this.ensureCanManageProjectMember(
        Number(requesterId),
        updateUserProjectDto.projectId ?? existingUserProject.projectId,
        updateUserProjectDto.userId ?? existingUserProject.userId,
      );
      const userProjectData = {
        ...updateUserProjectDto,
        ...(updateUserProjectDto.status !== undefined
          ? { status: normalizeUserProjectStatus(updateUserProjectDto.status) }
          : {}),
      };
      const userProject = await this.prisma.prismaClient.userProject.update({
        where: { id },
        data: userProjectData,
      });
      const nextRole = userProjectData.role ?? existingUserProject.role;
      const targetUserId =
        userProjectData.userId ?? existingUserProject.userId;
      const targetProjectId =
        userProjectData.projectId ?? existingUserProject.projectId;
      if (nextRole !== existingUserProject.role) {
        await this.notifyProjectMemberChange(
          targetUserId,
          targetProjectId,
          `Votre role dans ce projet a ete modifie: ${nextRole}.`,
          'info',
        );
      }
      return {
        statusCode: 200,
        message: 'User Project Updated Successfully',
        id: userProject.id,
      };
    } catch (error) {
      if (error instanceof ForbiddenException) throw error;
      throw new Error(error.message || 'Failed to Update User Project');
    }
  }

  async remove(id: number, requesterId?: number) {
    try {
      const existingUserProject =
        await this.prisma.prismaClient.userProject.findFirst({
          where: { id },
        });
      if (!existingUserProject) {
        throw new Error(`Failed to Find User Project ${id}`);
      }
      await this.ensureCanManageProjectMember(
        Number(requesterId),
        existingUserProject.projectId,
        existingUserProject.userId,
      );
      await this.prisma.prismaClient.userProject.delete({
        where: { id: id },
      });
      await this.notifyProjectMemberChange(
        existingUserProject.userId,
        existingUserProject.projectId,
        `Vous avez ete retire de ce projet.`,
        'info',
      );
      return {
        statusCode: 200,
        message: 'User Project Deleted Successfully',
        id,
      };
    } catch (error) {
      if (error instanceof ForbiddenException) throw error;
      throw new Error(error.message || `Failed to delete User Project ${id}`);
    }
  }

  private async ensureCanManageProjectMember(
    requesterId: number,
    projectId: number,
    targetUserId: number,
    options: { requireTargetMembership?: boolean } = {},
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

    const project = await this.prisma.prismaClient.project.findUnique({
      where: { id: projectId },
      select: { createdById: true, userId: true },
    });

    if (
      project?.createdById === requesterId ||
      project?.userId === requesterId
    ) {
      return;
    }

    const requesterProject =
      await this.prisma.prismaClient.userProject.findFirst({
        where: {
          userId: requesterId,
          projectId,
          status: activeUserProjectStatusFilter(),
        },
        select: { role: true },
      });

    const requesterRole = (requesterProject?.role ?? '').trim().toLowerCase();
    if (
      !['owner', 'chef_de_projet', 'chef de projet'].includes(requesterRole)
    ) {
      throw new ForbiddenException(
        "Vous n'avez pas le droit d'effectuer cette action.",
      );
    }

    if (targetUserId === requesterId) {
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
      const targetProject =
        await this.prisma.prismaClient.userProject.findFirst({
          where: { userId: targetUserId, projectId },
          select: { id: true },
        });

      if (!targetProject) {
        throw new ForbiddenException(
          "Vous n'avez pas le droit d'effectuer cette action.",
        );
      }
    }
  }

  private async notifyProjectMemberChange(
    userId: number,
    projectId: number,
    message: string,
    status: string,
  ) {
    try {
      const project = await this.prisma.prismaClient.project.findUnique({
        where: { id: projectId },
        select: { name: true },
      });
      const projectName = project?.name ? ` "${project.name}"` : '';
      await this.notificationService.addNotifications(
        [userId],
        'project',
        projectId,
        message.replace('ce projet', `le projet${projectName}`),
        status,
        true,
        'Notification projet',
      );
    } catch (error) {
      console.error('Error creating project member notification:', error);
    }
  }

  async acceptInvitation(userId: number, projectId: number) {
    try {
      console.log(userId, projectId);
      const invitation = await this.prisma.prismaClient.userProject.findFirst({
        where: {
          userId: userId,
          projectId: projectId,
          status: 'pending', // Assuming 'pending' is the status for invitations
        },
      });

      if (!invitation) {
        throw new NotFoundException(
          `No pending invitation found for user ${userId} and project ${projectId}`,
        );
      }

      // Ensure invitation.id exists before updating
      if (!invitation.id) {
        throw new Error(
          `Invalid invitation record: missing ID for user ${userId} and project ${projectId}`,
        );
      }

      // Activate the membership once the invitation is accepted.
      const updatedUserProject =
        await this.prisma.prismaClient.userProject.update({
          where: {
            id: invitation.id,
          },
          data: {
            status: 'active',
          },
          include: {
            user: true,
            project: true,
          },
        });

      // Update related notification status
      await this.updateNotificationStatus(
        userId,
        'project',
        projectId,
        'accepted',
      );

      // Get project and user details for the email
      const project = updatedUserProject.project;
      const user = updatedUserProject.user;

      // Send confirmation email
      if (user && user.email && project) {
        try {
          const htmlContent = `
          <!DOCTYPE html>
          <html lang="fr">
          <head>
              <meta charset="UTF-8">
              <meta name="viewport" content="width=device-width, initial-scale=1.0">
              <title>Invitation Acceptée</title>
              <style>
                  body {
                      font-family: Arial, sans-serif;
                      background-color: #f4f4f4;
                      margin: 0;
                      padding: 20px;
                  }
                  .container {
                      max-width: 600px;
                      margin: auto;
                      background-color: #ffffff;
                      border-radius: 8px;
                      box-shadow: 0 2px 10px rgba(0, 0, 0, 0.1);
                      padding: 20px;
                  }
                  h1 {
                      color: #4A90E2;
                      font-size: 28px;
                      text-align: center;
                      margin-bottom: 20px;
                  }
                  p {
                      color: #333;
                      line-height: 1.6;
                      font-size: 16px;
                  }
                  .highlight {
                      font-weight: bold;
                      color: #4A90E2;
                  }
                  .footer {
                      text-align: center;
                      margin-top: 30px;
                      color: #777;
                      font-size: 14px;
                  }
              </style>
          </head>
          <body>
              <div class="container">
                  <h1>Invitation Acceptée</h1>
                  <p>Bonjour ${user.firstname || 'Utilisateur'},</p>
                  <p>Vous avez accepté l'invitation au projet <span class="highlight">${project.name}</span>.</p>
                  <p>Vous pouvez maintenant accéder à toutes les fonctionnalités du projet et collaborer avec l'équipe.</p>
                  <p>Si vous avez des questions, n'hésitez pas à contacter l'administrateur du projet.</p>
                  <p>Cordialement,</p>
                  <p>L'équipe ZETABOX</p>
                  <div class="footer">
                      <p>&copy; ${new Date().getFullYear()} ZETABOX. Tous droits réservés.</p>
                  </div>
              </div>
          </body>
          </html>
          `;

          await this.mailService.sendEmail(
            user.email,
            `Invitation acceptée: ${project.name}`,
            htmlContent,
          );
          console.log(
            `Confirmation email sent to ${user.email} for project ${project.name}`,
          );
        } catch (emailError) {
          console.error('Error sending confirmation email:', emailError);
          // Don't throw the error, just log it - we don't want to fail the invitation acceptance
          // if the email fails to send
        }
      }

      return {
        statusCode: 200,
        message: 'Invitation accepted successfully',
        data: updatedUserProject,
      };
    } catch (error) {
      // Log the error for debugging
      console.error('Error accepting invitation:', error);
      throw new Error(
        error.message ||
          `Failed to accept invitation for user ${userId} and project ${projectId}`,
      );
    }
  }

  async rejectInvitation(userId: number, projectId: number) {
    try {
      // Find the invitation
      const invitation = await this.prisma.prismaClient.userProject.findFirst({
        where: {
          userId: userId,
          projectId: projectId,
          status: 'pending', // Assuming 'pending' is the status for invitations
        },
      });

      if (!invitation) {
        throw new NotFoundException(
          `No pending invitation found for user ${userId} and project ${projectId}`,
        );
      }

      // Update the invitation status to 'rejected'
      const updatedUserProject =
        await this.prisma.prismaClient.userProject.update({
          where: {
            id: invitation.id,
          },
          data: {
            status: 'rejected',
          },
          include: {
            user: true,
            project: true,
          },
        });

      // Update related notification status
      await this.updateNotificationStatus(
        userId,
        'project',
        projectId,
        'rejected',
      );

      // Get project and user details for the email
      const project = updatedUserProject.project;
      const user = updatedUserProject.user;

      // Send rejection notification email
      if (user && user.email && project) {
        try {
          const htmlContent = `
          <!DOCTYPE html>
          <html lang="fr">
          <head>
              <meta charset="UTF-8">
              <meta name="viewport" content="width=device-width, initial-scale=1.0">
              <title>Invitation Refusée</title>
              <style>
                  body {
                      font-family: Arial, sans-serif;
                      background-color: #f4f4f4;
                      margin: 0;
                      padding: 20px;
                  }
                  .container {
                      max-width: 600px;
                      margin: auto;
                      background-color: #ffffff;
                      border-radius: 8px;
                      box-shadow: 0 2px 10px rgba(0, 0, 0, 0.1);
                      padding: 20px;
                  }
                  h1 {
                      color: #E24A4A;
                      font-size: 28px;
                      text-align: center;
                      margin-bottom: 20px;
                  }
                  p {
                      color: #333;
                      line-height: 1.6;
                      font-size: 16px;
                  }
                  .highlight {
                      font-weight: bold;
                      color: #E24A4A;
                  }
                  .footer {
                      text-align: center;
                      margin-top: 30px;
                      color: #777;
                      font-size: 14px;
                  }
              </style>
          </head>
          <body>
              <div class="container">
                  <h1>Invitation Refusée</h1>
                  <p>Bonjour ${user.firstname || 'Utilisateur'},</p>
                  <p>Vous avez refusé l'invitation au projet <span class="highlight">${project.name}</span>.</p>
                  <p>Si ce refus était une erreur, veuillez contacter l'administrateur du projet pour une nouvelle invitation.</p>
                  <p>Cordialement,</p>
                  <p>L'équipe ZETABOX</p>
                  <div class="footer">
                      <p>&copy; ${new Date().getFullYear()} ZETABOX. Tous droits réservés.</p>
                  </div>
              </div>
          </body>
          </html>
          `;

          await this.mailService.sendEmail(
            user.email,
            `Invitation refusée: ${project.name}`,
            htmlContent,
          );
          console.log(
            `Rejection notification email sent to ${user.email} for project ${project.name}`,
          );
        } catch (emailError) {
          console.error(
            'Error sending rejection notification email:',
            emailError,
          );
          // Don't throw the error, just log it - we don't want to fail the invitation rejection
          // if the email fails to send
        }
      }

      return {
        statusCode: 200,
        message: 'Invitation rejected successfully',
        data: updatedUserProject,
      };
    } catch (error) {
      throw new Error(
        error.message ||
          `Failed to reject invitation for user ${userId} and project ${projectId}`,
      );
    }
  }
}
