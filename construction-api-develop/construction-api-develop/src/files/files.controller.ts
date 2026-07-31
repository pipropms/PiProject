import {
  Body,
  Controller,
  Delete,
  Get,
  HttpException,
  HttpStatus,
  Param,
  Patch,
  Post,
  Res,
  UploadedFile,
  UseInterceptors,
} from '@nestjs/common';
import { FileInterceptor } from '@nestjs/platform-express';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { Multer } from 'multer';

import { CreateFileDto } from './dto/create-file.dto';
import { UpdateFileDto } from './dto/update-file.dto';
import { FilesService } from './files.service';
import { sanitizeDatabaseUrlForLog } from 'src/prisma/prisma.service';

@ApiTags('files')
@Controller('files')
export class FilesController {
  constructor(private readonly filesService: FilesService) { }

  @Post('upload')
  @UseInterceptors(FileInterceptor('file'))
  async uploadFile(@UploadedFile() file: Multer.File, @Res() res) {
    console.log('🔥🔥🔥 FILES UPLOAD ENDPOINT HIT 🔥🔥🔥');
    console.log(
      'FILES CONTROLLER DATABASE_URL:',
      sanitizeDatabaseUrlForLog(process.env.DATABASE_URL),
    );
    console.log('UPLOADED FILE EXISTS:', !!file);
    console.log('UPLOADED FILE NAME:', file?.originalname);
    try {
      const result: any = await this.filesService.saveFile(
        file.buffer,
        file.originalname,
      );

      return res.status(HttpStatus.OK).json({
        id: result.id,
        fileId: result.id,
        path: result.path,
      });
    } catch (error) {
      throw new HttpException(error.message, HttpStatus.BAD_REQUEST);
    }
  }

  @Post()
  @ApiBearerAuth('access-token')
  @ApiOperation({ summary: 'Create a new file or folder' })
  async create(@Body() createFileDto: CreateFileDto) {
    return this.filesService.createFile(createFileDto);
  }

  @Get('folder/:folderId')
  @ApiBearerAuth('access-token')
  async getFilesByFolder(@Param('folderId') folderId: string) {
    return this.filesService.getFilesByFolder(folderId);
  }

  @Get('project/:projectId')
  @ApiBearerAuth('access-token')
  async getFilesByProject(@Param('projectId') projectId: string) {
    return this.filesService.getFilesByProject(Number(projectId));
  }

  @Patch(':id')
  @ApiBearerAuth('access-token')
  async updateFile(
    @Param('id') id: string,
    @Body() updatedFileDto: UpdateFileDto,
  ) {
    const updatedFile = await this.filesService.updateFile(id, updatedFileDto);
    return { message: 'File updated successfully', updatedFile };
  }

  @Delete(':id')
  @ApiBearerAuth('access-token')
  async deleteFile(@Param('id') id: string) {
    await this.filesService.deleteFile(id);
    return { message: 'File deleted successfully' };
  }
}
