import {
  BadRequestException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';

import {
  PrismaService,
  sanitizeDatabaseUrlForLog,
} from '../prisma/prisma.service';
import { CreateZoneDto } from './dto/create-zone.dto';
import { UpdateZoneDto } from './dto/update-zone.dto';

const zoneInclude = {
  project: true,
  file: {
    select: {
      id: true,
      path: true,
      name: true,
      folderId: true,
      size: true,
      createdAt: true,
      updatedAt: true,
    },
  },
};

@Injectable()
export class ZoneService {
  constructor(private readonly prisma: PrismaService) { }

  async create(createZoneDto: CreateZoneDto) {
    const projectId = Number(createZoneDto.projectId);
    const fileId =
      createZoneDto.fileId !== undefined && createZoneDto.fileId !== null
        ? Number(createZoneDto.fileId)
        : null;

    console.log('========== ZONE CREATE DEBUG ==========');
    console.log(
      'DATABASE_URL:',
      sanitizeDatabaseUrlForLog(process.env.DATABASE_URL),
    );
    console.log('ZONE DTO:', createZoneDto);
    console.log('PROJECT ID:', projectId);
    console.log('ZONE FILE ID:', fileId);

    const lastFiles = await this.prisma.prismaClient.file.findMany({
      select: {
        id: true,
        name: true,
        path: true,
        size: true,
        createdAt: true,
      },
      orderBy: { id: 'desc' },
      take: 5,
    });

    console.log('LAST 5 FILES SEEN BY ZONE SERVICE:', lastFiles);
    console.log('======================================');

    if (!Number.isInteger(projectId)) {
      throw new BadRequestException('projectId must be a valid number');
    }

    const project = await this.prisma.prismaClient.project.findUnique({
      where: { id: projectId },
      select: { id: true },
    });

    if (!project) {
      throw new BadRequestException(`Project introuvable avec id=${projectId}`);
    }

    if (fileId !== null) {
      if (!Number.isInteger(fileId)) {
        throw new BadRequestException('fileId must be a valid number');
      }

      const file = await this.prisma.prismaClient.file.findUnique({
        where: { id: fileId },
        select: { id: true },
      });

      console.log('FILE FOUND BY ZONE SERVICE:', file);

      if (!file) {
        throw new BadRequestException(`File introuvable avec id=${fileId}`);
      }
    }

    return this.prisma.prismaClient.zone.create({
      data: {
        name: createZoneDto.name,
        description: createZoneDto.description ?? null,
        projectId,
        fileId,
      },
      include: zoneInclude,
    });
  }

  async findAll() {
    return this.prisma.prismaClient.zone.findMany({
      include: zoneInclude,
    });
  }

  async findOne(id: number) {
    const zone = await this.prisma.prismaClient.zone.findUnique({
      where: { id: Number(id) },
      include: zoneInclude,
    });

    if (!zone) {
      throw new NotFoundException(`Zone with ID ${id} not found`);
    }

    return zone;
  }

  async update(id: number, updateZoneDto: UpdateZoneDto) {
    try {
      return await this.prisma.prismaClient.zone.update({
        where: { id: Number(id) },
        data: {
          name: updateZoneDto.name,
          description: updateZoneDto.description ?? undefined,
          projectId:
            updateZoneDto.projectId != null
              ? Number(updateZoneDto.projectId)
              : undefined,
          fileId:
            updateZoneDto.fileId != null
              ? Number(updateZoneDto.fileId)
              : undefined,
        },
        include: zoneInclude,
      });
    } catch (error) {
      throw new NotFoundException(`Zone with ID ${id} not found`);
    }
  }

  async remove(id: number) {
    try {
      return await this.prisma.prismaClient.zone.delete({
        where: { id: Number(id) },
      });
    } catch (error) {
      throw new NotFoundException(`Zone with ID ${id} not found`);
    }
  }

  async findByProject(projectId: number) {
    return this.prisma.prismaClient.zone.findMany({
      where: { projectId: Number(projectId) },
      include: zoneInclude,
    });
  }
}
