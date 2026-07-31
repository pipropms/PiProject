import { Injectable, HttpException, HttpStatus } from '@nestjs/common';
import { CreateTaskControlDto } from './dto/create-task-control.dto';
import { UpdateTaskControlDto } from './dto/update-task-control.dto';
import { PrismaService } from 'src/prisma/prisma.service';
import { WinstonLogger } from 'src/winston-logger.config';

@Injectable()
export class TasksControlService {
  private readonly logger = new WinstonLogger();

  constructor(private readonly prisma: PrismaService) {}

  async create(createTaskControlDto: CreateTaskControlDto) {
    try {
      const { status, ...taskControlData } = createTaskControlDto;
      const taskControl = await this.prisma.prismaClient.taskControl.create({
        data: { ...taskControlData },
        include: { task: true },
      });
      this.logger.info('Task control created successfully');
      return { statusCode: 200, message: 'Contrôle de tâche créé avec succès', data: taskControl };
    } catch (error) {
      this.logger.error(`Failed to create task control: $${error.message}`);
      throw new HttpException(
        { statusCode: 400, message: 'Échec de la création du contrôle de tâche' },
        HttpStatus.BAD_REQUEST
      );
    }
  }

  async findAll() {
    try {
      const taskControls = await this.prisma.prismaClient.taskControl.findMany({
        include: { task: true, activities: true }, // ✅ include relations
      });
      this.logger.info('Task controls retrieved successfully');
      return { statusCode: 200, message: 'Liste des contrôles de tâches récupérée avec succès', data: taskControls };
    } catch (error) {
      this.logger.error(`Failed to retrieve task controls: $${error.message}`);
      throw new HttpException(
        { statusCode: 400, message: 'Échec de la récupération des contrôles de tâches' },
        HttpStatus.BAD_REQUEST
      );
    }
  }

  async findOne(id: number) {
    try {
      const taskControl = await this.prisma.prismaClient.taskControl.findUnique({
        where: { id },
        include: { task: true, activities: true },
      });
      if (!taskControl) {
        this.logger.warn(`Task control with ID $${id} not found`);
        throw new HttpException(
          { statusCode: 404, message: 'Contrôle de tâche non trouvé' },
          HttpStatus.NOT_FOUND
        );
      }
      this.logger.info(`Task control with ID $${id} retrieved successfully`);
      return { statusCode: 200, message: 'Contrôle de tâche récupéré avec succès', data: taskControl };
    } catch (error) {
      if (error instanceof HttpException) throw error; // ✅ preserve 404
      this.logger.error(`Failed to retrieve task control with ID $${id}: $${error.message}`);
      throw new HttpException(
        { statusCode: 400, message: 'Échec de la récupération du contrôle de tâche' },
        HttpStatus.BAD_REQUEST
      );
    }
  }

  async update(id: number, updateTaskControlDto: UpdateTaskControlDto) {
    try {
      const taskControl = await this.prisma.prismaClient.taskControl.update({
        where: { id },
        data: updateTaskControlDto,
        include: { task: true },
      });
      this.logger.info(`Task control with ID $${id} updated successfully`);
      return { statusCode: 200, message: 'Contrôle de tâche mis à jour avec succès', data: taskControl };
    } catch (error) {
      if (error instanceof HttpException) throw error; // ✅
      this.logger.error(`Failed to update task control with ID $${id}: $${error.message}`);
      throw new HttpException(
        { statusCode: 400, message: 'Échec de la mise à jour du contrôle de tâche: ' + error.message },
        HttpStatus.BAD_REQUEST
      );
    }
  }

  async remove(id: number) {
    try {
      const taskControl = await this.prisma.prismaClient.taskControl.findUnique({
        where: { id },
        include: { activities: true },
      });
      if (!taskControl) {
        throw new HttpException(
          { statusCode: 404, message: 'Contrôle de tâche non trouvé' },
          HttpStatus.NOT_FOUND
        );
      }
      if (taskControl.activities?.length > 0) {
        await this.prisma.prismaClient.activityTaskControlStatus.deleteMany({
          where: { taskControlId: id },
        });
      }
      await this.prisma.prismaClient.taskControl.delete({ where: { id } });
      this.logger.info(`Task control with ID $${id} deleted successfully`);
      return { statusCode: 200, message: 'Contrôle de tâche supprimé avec succès' };
    } catch (error) {
      if (error instanceof HttpException) throw error; // ✅ preserve 404
      this.logger.error(`Failed to delete task control with ID $${id}: ${error.message}`);
      throw new HttpException(
        { statusCode: 400, message: 'Échec de la suppression du contrôle de tâche: ' + error.message },
        HttpStatus.BAD_REQUEST
      );
    }
  }
}
