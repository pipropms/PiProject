import { Injectable } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { CreateCompanyDto } from './dto/create-company.dto';

@Injectable()
export class CompanyService {
  constructor(private readonly prisma: PrismaService) {}

  async createCompany(dto: CreateCompanyDto): Promise<any> {
    try {
      const company = await this.prisma.prismaClient.company.create({
        data: {
          name: dto.name,
          organismeType: dto.organismeType ?? null,
          subscriptionStatus: 'pending',
        },
      });

      if (dto.ownerId) {
        const user = await this.prisma.prismaClient.user.findUnique({
          where: { id: dto.ownerId },
        });

        if (!user) {
          throw new Error('Owner user not found');
        }

        await this.prisma.prismaClient.userCompany.create({
          data: {
            userId: dto.ownerId,
            companyId: company.id,
            role: 'owner',
            status: 'active',
          },
        });
      }

      return {
        statusCode: 200,
        message: 'Company created successfully',
        data: company,
      };
    } catch (error) {
      throw new Error(error.message || 'Failed to create company');
    }
  }

  async updateCompany(id: number, data: any): Promise<any> {
    try {
      const company = await this.prisma.prismaClient.company.update({
        where: { id },
        data: {
          name: data.name,
          organismeType: data.organismeType,
        },
      });

      return {
        statusCode: 200,
        message: 'Company updated successfully',
        data: company,
      };
    } catch (error) {
      throw new Error(error.message || 'Failed to update company');
    }
  }

  async findAll(userId?: number, parsedParentId?: number) {
  try {
    let where: any = {};

    if (userId) {
      const user = await this.prisma.prismaClient.user.findUnique({
        where: { id: userId },
        select: {
          organizationId: true,
        },
      });

      where = {
        organizationId: user?.organizationId,
        ...(parsedParentId !== undefined
            ? { parentId: parsedParentId }
            : {}),
      };
    }

    return await this.prisma.prismaClient.project.findMany({
      where,
      include: {
        // your existing includes
      },
      orderBy: {
        createdAt: 'desc',
      },
    });

  } catch (e) {
    throw new Error('Failed to fetch projects');
  }
}

  async findOne(id: number): Promise<any> {
    try {
      const company = await this.prisma.prismaClient.company.findUnique({
        where: { id },
        include: {
          userCompanies: {
            include: {
              user: {
                select: {
                  id: true,
                  firstname: true,
                  lastname: true,
                  email: true,
                  isActive: true,
                },
              },
            },
          },
        },
      });

      if (!company) {
        throw new Error('Company not found');
      }

      return {
        statusCode: 200,
        data: company,
      };
    } catch (error) {
      throw new Error(error.message || 'Failed to fetch company');
    }
  }

  async getCompanyMembers(companyId: number): Promise<any> {
    try {
      const members = await this.prisma.prismaClient.userCompany.findMany({
        where: { companyId },
        include: {
          user: {
            select: {
              id: true,
              firstname: true,
              lastname: true,
              email: true,
              phone: true,
              isActive: true,
              isConfirmed: true,
            },
          },
        },
      });

      return {
        statusCode: 200,
        data: members,
      };
    } catch (error) {
      throw new Error(error.message || 'Failed to fetch company members');
    }
  }
}