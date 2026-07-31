import { ForbiddenException, Injectable } from '@nestjs/common';
import { CreateUserProjectPermissionDto } from './dto/create-user-project-permission.dto';
import { UpdateUserProjectPermissionDto } from './dto/update-user-project-permission.dto';
import { PrismaService } from '../prisma/prisma.service';
import { NotificationService } from '../notification/notification.service';
@Injectable()
export class UserProjectPermissionsService {
  constructor(
    private prisma: PrismaService,
    private notificationService: NotificationService,
  ) {}

  async create(
    createUserProjectPermissionDto: CreateUserProjectPermissionDto,
    requesterId?: number,
  ) {
    try {
      await this.ensureCanManageProjectPermissions(
        Number(requesterId),
        createUserProjectPermissionDto.projectId,
        createUserProjectPermissionDto.userId,
      );
      const newUserProjectPermission =
        await this.prisma.prismaClient.userProjectPermission.create({
          data: createUserProjectPermissionDto,
        });
      await this.notifyPermissionChange(
        createUserProjectPermissionDto.userId,
        createUserProjectPermissionDto.projectId,
        `Vos droits dans ce projet ont ete mis a jour.`,
      );
      return newUserProjectPermission.id;
    } catch (error) {
      if (error instanceof ForbiddenException) throw error;
      throw new Error(
        error.message || 'Failed to Create User Project Permission',
      );
    }
  }

  async findAll(requesterId?: number, projectId?: number) {
    try {
      if (projectId) {
        await this.ensureCanManageProjectPermissions(
          Number(requesterId),
          projectId,
        );
      } else {
        await this.ensureAdmin(Number(requesterId));
      }
      const userProjectPermissions =
        await this.prisma.prismaClient.userProjectPermission.findMany({
          where: projectId ? { projectId } : undefined,
        });
      return userProjectPermissions;
    } catch (error) {
      if (error instanceof ForbiddenException) throw error;
      throw new Error(
        error.message || 'Failed to Find All User Project Permissions',
      );
    }
  }

  async findOne(id: number, requesterId?: number) {
    try {
      const userProjectPermission =
        await this.prisma.prismaClient.userProjectPermission.findFirst({
          where: { id },
        });
      if (userProjectPermission) {
        await this.ensureCanManageProjectPermissions(
          Number(requesterId),
          userProjectPermission.projectId,
          userProjectPermission.userId,
        );
        return userProjectPermission;
      } else {
        throw new Error(`Failed to Find User Project Permission ${id}`);
      }
    } catch (error) {
      if (error instanceof ForbiddenException) throw error;
      throw new Error(
        error.message || `Failed to Find User Project Permission ${id}`,
      );
    }
  }

  async update(
    id: number,
    updateUserProjectPermissionDto: UpdateUserProjectPermissionDto,
    requesterId?: number,
  ) {
    try {
      const existingPermission =
        await this.prisma.prismaClient.userProjectPermission.findFirst({
          where: { id },
        });
      if (!existingPermission) {
        throw new Error(`Failed to Find User Project Permission ${id}`);
      }
      await this.ensureCanManageProjectPermissions(
        Number(requesterId),
        updateUserProjectPermissionDto.projectId ??
          existingPermission.projectId,
        updateUserProjectPermissionDto.userId ?? existingPermission.userId,
      );
      const userProjectPermission =
        await this.prisma.prismaClient.userProjectPermission.update({
          where: { id },
          data: updateUserProjectPermissionDto,
        });
      await this.notifyPermissionChange(
        userProjectPermission.userId,
        userProjectPermission.projectId,
        `Vos droits dans ce projet ont ete modifies.`,
      );
      return userProjectPermission.id;
    } catch (error) {
      if (error instanceof ForbiddenException) throw error;
      throw new Error(
        error.message || `Failed to Update User Project Permission ${id}`,
      );
    }
  }

  async remove(id: number, requesterId?: number) {
    try {
      const existingPermission =
        await this.prisma.prismaClient.userProjectPermission.findFirst({
          where: { id },
        });
      if (!existingPermission) {
        throw new Error(`Failed to Find User Project Permission ${id}`);
      }
      await this.ensureCanManageProjectPermissions(
        Number(requesterId),
        existingPermission.projectId,
        existingPermission.userId,
      );
      await this.prisma.prismaClient.userProjectPermission.delete({
        where: { id },
      });
      await this.notifyPermissionChange(
        existingPermission.userId,
        existingPermission.projectId,
        `Un droit vous a ete retire dans ce projet.`,
      );
      return id;
    } catch (error) {
      if (error instanceof ForbiddenException) throw error;
      throw new Error(
        error.message || `Failed to Delete User Project Permission ${id}`,
      );
    }
  }

  private async ensureAdmin(requesterId: number) {
    const requester = await this.prisma.prismaClient.user.findUnique({
      where: { id: requesterId },
      select: { isAdmin: true },
    });

    if (requester?.isAdmin !== true) {
      throw new ForbiddenException(
        "Vous n'avez pas le droit d'effectuer cette action.",
      );
    }
  }

  private async ensureCanManageProjectPermissions(
    requesterId: number,
    projectId: number,
    targetUserId?: number,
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
        where: { userId: requesterId, projectId, status: 'active' },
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

    if (!targetUserId) {
      return;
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

    const targetProject = await this.prisma.prismaClient.userProject.findFirst({
      where: { userId: targetUserId, projectId },
      select: { id: true },
    });

    if (!targetProject) {
      throw new ForbiddenException(
        "Vous n'avez pas le droit d'effectuer cette action.",
      );
    }
  }

  private async notifyPermissionChange(
    userId: number,
    projectId: number,
    message: string,
  ) {
    try {
      const project = await this.prisma.prismaClient.project.findUnique({
        where: { id: projectId },
        select: { name: true },
      });
      const projectName = project?.name ? ` "${project.name}"` : '';
      await this.notificationService.addNotifications(
        [userId],
        'permission',
        projectId,
        message.replace('ce projet', `le projet${projectName}`),
        'info',
        true,
        'Droits modifies',
      );
    } catch (error) {
      console.error('Error creating permission notification:', error);
    }
  }
}
