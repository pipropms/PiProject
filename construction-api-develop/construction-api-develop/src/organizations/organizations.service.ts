import { HttpException, HttpStatus, Injectable } from '@nestjs/common';
import { CreateOrganizationDto } from './dto/create-organization.dto';
import { UpdateOrganizationDto } from './dto/update-organization.dto';
import { PrismaService } from '../prisma/prisma.service';

function getErrorMessage(error: unknown): string {
  return error instanceof Error ? error.message : 'Unknown error';
}

@Injectable()
export class OrganizationsService {
  constructor(
    private readonly prisma: PrismaService,
  ) { }

  // ─────────────────────────────────────────────────────────
  // PRIVATE HELPER — get user's active company
  // ─────────────────────────────────────────────────────────
  private async getActiveUserCompany(userId: number) {
    return this.prisma.prismaClient.userCompany.findFirst({
      where: { userId, status: 'active' },
      orderBy: { joinedAt: 'asc' },
    });
  }

  // ─────────────────────────────────────────────────────────
  // CREATE
  // ─────────────────────────────────────────────────────────
  async create(
    createOrganizationDto: CreateOrganizationDto,
    userId: number,
  ) {
    try {
      const organization = await this.prisma.prismaClient.organization.create({
        data: {
          name: createOrganizationDto.name,
          description: createOrganizationDto.description,
          organismeType: createOrganizationDto.organismeType,
        },
        select: {
          id: true,
          name: true,
          description: true,
          organismeType: true,
          createdAt: true,
        },
      });

      const userCompany = await this.getActiveUserCompany(userId);

      if (userCompany) {
        await this.prisma.prismaClient.companyOrganization.create({
          data: {
            companyId: userCompany.companyId,
            organizationId: organization.id,
            addedByUserId: userId,
          },
        });
      }

      return {
        ...organization,
        companyId: userCompany?.companyId ?? null,
      };

    } catch (error) {
      if (error instanceof HttpException) throw error;

      // ✅ THIS is what catches the unique constraint error
      if (error?.code === 'P2002') {
        throw new HttpException(
          `An organization with the name "${createOrganizationDto.name}" already exists. Please choose a different name.`,
          HttpStatus.CONFLICT,   // 409
        );
      }

      throw new HttpException(
        getErrorMessage(error) || 'Failed to create organization',
        HttpStatus.BAD_REQUEST,
      );
    }
  }


  // ─────────────────────────────────────────────────────────
  // FIND ALL
  // ─────────────────────────────────────────────────────────
  async findAll(userId: number) {                // ✅ direct param — no req
    try {
      const userCompany = await this.getActiveUserCompany(userId);
      if (!userCompany) return [];

      const companyOrgs = await this.prisma.prismaClient.companyOrganization.findMany({
        where: { companyId: userCompany.companyId },
        include: {
          organization: {
            select: {
              id: true,
              name: true,
              description: true,
              organismeType: true,
              createdAt: true,
            },
          },
        },
      });

      return companyOrgs
        .map((co) => ({
          ...co.organization,
          companyId: userCompany.companyId,
        }))
        .sort(
          (a, b) =>
            new Date(b.createdAt).getTime() -
            new Date(a.createdAt).getTime(),
        );

    } catch (error) {
      if (error instanceof HttpException) throw error;
      throw new HttpException(
        getErrorMessage(error) || 'Failed to fetch organizations',
        HttpStatus.BAD_REQUEST,
      );
    }
  }

  // ─────────────────────────────────────────────────────────
  // FIND ONE
  // ─────────────────────────────────────────────────────────
  async findOne(id: number) {
    try {
      const organization =
        await this.prisma.prismaClient.organization.findFirst({
          where: { id },
          select: {
            id: true,
            name: true,
            description: true,
            organismeType: true,
            createdAt: true,
          },
        });

      if (!organization) {
        throw new HttpException(
          `Organization ${id} not found`,
          HttpStatus.NOT_FOUND,
        );
      }

      return organization;

    } catch (error) {
      if (error instanceof HttpException) throw error;
      throw new HttpException(
        getErrorMessage(error) || `Failed to find organization ${id}`,
        HttpStatus.BAD_REQUEST,
      );
    }
  }

  // ─────────────────────────────────────────────────────────
  // UPDATE
  // ─────────────────────────────────────────────────────────
  async update(id: number, updateOrganizationDto: UpdateOrganizationDto) {
    try {
      const organization =
        await this.prisma.prismaClient.organization.update({
          where: { id },
          data: updateOrganizationDto,
          select: {
            id: true,
            name: true,
            description: true,
            organismeType: true,
            createdAt: true,
          },
        });
      return organization;

    } catch (error) {
      if (error.code === 'P2025') {
        throw new HttpException(
          `Organization ${id} not found`,
          HttpStatus.NOT_FOUND,
        );
      }
      throw new HttpException(
        getErrorMessage(error) || `Failed to update organization ${id}`,
        HttpStatus.BAD_REQUEST,
      );
    }
  }

  // ─────────────────────────────────────────────────────────
  // DELETE
  // ─────────────────────────────────────────────────────────
  async remove(id: number) {
    try {
      await this.prisma.prismaClient.companyOrganization.deleteMany({
        where: { organizationId: id },
      });
      await this.prisma.prismaClient.organization.delete({ where: { id } });
      return id;

    } catch (error) {
      if (error.code === 'P2025') {
        throw new HttpException(
          `Organization ${id} not found`,
          HttpStatus.NOT_FOUND,
        );
      }
      throw new HttpException(
        getErrorMessage(error) || `Failed to delete organization ${id}`,
        HttpStatus.BAD_REQUEST,
      );
    }
  }

  // ─────────────────────────────────────────────────────────
  // STATS
  // ─────────────────────────────────────────────────────────
  async getTotalCounts() {
    try {
      const [organizationCount, userCount, projectCount, subscriptions] =
        await Promise.all([
          this.prisma.prismaClient.organization.count(),
          this.prisma.prismaClient.user.count(),
          this.prisma.prismaClient.project.count(),
          this.prisma.prismaClient.subscription.findMany(),
        ]);

      const totalRevenue = subscriptions
        .filter((s) => s.status === 'paid')
        .reduce((sum, s) => sum + (s.priceTotal || 0), 0);

      return { organizationCount, userCount, projectCount, totalRevenue };

    } catch (error) {
      throw new HttpException(
        getErrorMessage(error) || 'Failed to get total counts',
        HttpStatus.BAD_REQUEST,
      );
    }
  }
}
