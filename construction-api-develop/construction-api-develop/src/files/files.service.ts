import {
  BadRequestException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import * as fs from 'fs';
import * as path from 'path';

import {
  PrismaService,
  sanitizeDatabaseUrlForLog,
} from 'src/prisma/prisma.service';
import { CreateFileDto } from './dto/create-file.dto';
import { UpdateFileDto } from './dto/update-file.dto';

@Injectable()
export class FilesService {
  constructor(private readonly prisma: PrismaService) {}

  async createFile(createFileDto: CreateFileDto) {
    const { name, folderId, path, size } = createFileDto;

    return this.prisma.prismaClient.file.create({
      data: {
        name,
        path,
        size,
        folder: folderId
          ? {
              connect: { id: Number(folderId) },
            }
          : undefined,
      },
    });
  }

  async getFilesByFolder(folderId: string) {
    const parsedFolderId = Number(folderId);

    if (!Number.isInteger(parsedFolderId)) {
      throw new BadRequestException('Invalid folderId');
    }

    return this.prisma.prismaClient.file.findMany({
      where: { folderId: parsedFolderId },
    });
  }

  async updateFile(id: string, updatedFileDto: UpdateFileDto) {
    const fileId = Number(id);

    if (!Number.isInteger(fileId)) {
      throw new BadRequestException('Invalid file id');
    }

    try {
      return await this.prisma.prismaClient.file.update({
        where: { id: fileId },
        data: updatedFileDto,
      });
    } catch {
      throw new NotFoundException(`File with id=${fileId} not found`);
    }
  }

  async deleteFile(id: string) {
    const fileId = Number(id);

    if (!Number.isInteger(fileId)) {
      throw new BadRequestException('Invalid file id');
    }

    try {
      return await this.prisma.prismaClient.file.delete({
        where: { id: fileId },
      });
    } catch {
      throw new NotFoundException(`File with id=${fileId} not found`);
    }
  }

  async getFilesByProject(projectId: number) {
    if (!Number.isInteger(projectId)) {
      throw new BadRequestException('Invalid projectId');
    }

    return this.prisma.prismaClient.file.findMany({
      where: {
        folder: {
          projectId,
        },
      },
    });
  }

  async saveFile(file: Buffer, originalname: string) {
    if (!file) {
      throw new BadRequestException('No file buffer received');
    }

    if (!originalname) {
      throw new BadRequestException('No original file name received');
    }

    const safeOriginalName = originalname.replace(/[^\w.\-]/g, '_');
    const fileName = `${Date.now()}_${safeOriginalName}`;
    const uploadDir = path.join(process.cwd(), 'uploads');

    if (!fs.existsSync(uploadDir)) {
      fs.mkdirSync(uploadDir, { recursive: true });
    }

    const absoluteFilePath = path.join(uploadDir, fileName);
    const dbFilePath = `uploads/${fileName}`;

    try {
      fs.writeFileSync(absoluteFilePath, file);

      const newFile = await this.prisma.prismaClient.file.create({
        data: {
          name: originalname,
          path: dbFilePath,
          size: file.length.toString(),
        },
      });

      const checkFile = await this.prisma.prismaClient.file.findUnique({
        where: { id: newFile.id },
      });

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

      console.log('========== FILE UPLOAD DEBUG ==========');
      console.log(
        'DATABASE_URL:',
        sanitizeDatabaseUrlForLog(process.env.DATABASE_URL),
      );
      console.log('ORIGINAL NAME:', originalname);
      console.log('SAFE FILE NAME:', fileName);
      console.log('ABSOLUTE FILE PATH:', absoluteFilePath);
      console.log('DB FILE PATH:', dbFilePath);
      console.log('FILE CREATED:', newFile);
      console.log('FILE CHECK AFTER CREATE:', checkFile);
      console.log('LAST 5 FILES:', lastFiles);
      console.log('=======================================');

      return {
        id: newFile.id,
        fileId: newFile.id,
        path: dbFilePath,
        name: newFile.name,
        size: newFile.size,
      };
    } catch (error) {
      console.error('SAVE FILE ERROR:', error);

      if (fs.existsSync(absoluteFilePath)) {
        fs.unlinkSync(absoluteFilePath);
      }

      throw new BadRequestException(
        error?.message || 'Failed to upload file',
      );
    }
  }
}
