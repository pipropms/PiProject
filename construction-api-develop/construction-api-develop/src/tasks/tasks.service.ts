import { Injectable, HttpException, HttpStatus } from '@nestjs/common';
import { CreateTaskDto } from './dto/create-task.dto';
import { UpdateTaskDto } from './dto/update-task.dto';
import { PrismaService } from 'src/prisma/prisma.service';
import { WinstonLogger } from 'src/winston-logger.config';

const TASK_NAMES_BY_LOT_KEY: Record<string, string[]> = {
  grosOeuvre: [
    'Installation de chantier',
    'Terrassement',
    'Remblais',
    'Fondation',
    'Fouille',
    'Betonnage',
    'Bétonnage',
    'Ferraillage',
    'Coffrage',
  ],
  vrd: ['Assainissement', 'Regard', 'Bordure', 'Caniveau', 'Voiries'],
};

@Injectable()
export class TasksService {
  private readonly logger = new WinstonLogger();

  constructor(private prisma: PrismaService) {}

  private normalize(value?: string | null): string {
    return (value ?? '')
      .normalize('NFD')
      .replace(/[\u0300-\u036f]/g, '')
      .replace(/[œŒ]/g, 'oe')
      .toLowerCase()
      .trim();
  }

  private lotKeyFromName(lotName?: string | null): string | null {
    const normalizedLotName = this.normalize(lotName);

    if (
      normalizedLotName.includes('gros') ||
      normalizedLotName.includes('oeuvre')
    ) {
      return 'grosOeuvre';
    }

    if (
      normalizedLotName.includes('vrd') ||
      normalizedLotName.includes('voirie')
    ) {
      return 'vrd';
    }

    return null;
  }

  private taskLotKey(taskName?: string | null): string | null {
    const normalizedTaskName = this.normalize(taskName);

    for (const [lotKey, taskNames] of Object.entries(TASK_NAMES_BY_LOT_KEY)) {
      if (
        taskNames.some(
          (taskNameItem) => this.normalize(taskNameItem) === normalizedTaskName,
        )
      ) {
        return lotKey;
      }
    }

    return null;
  }

  private async repairPredefinedTaskLots(): Promise<void> {
    const lots = await this.prisma.prismaClient.lot.findMany({
      select: { id: true, name: true },
    });
    const lotIdByKey = new Map<string, number>();

    for (const lot of lots) {
      const key = this.lotKeyFromName(lot.name);
      if (key && !lotIdByKey.has(key)) {
        lotIdByKey.set(key, lot.id);
      }
    }

    if (lotIdByKey.size === 0) return;

    const tasks = await this.prisma.prismaClient.task.findMany({
      select: { id: true, name: true, lotId: true },
    });

    for (const task of tasks) {
      const key = this.taskLotKey(task.name);
      const lotId = key ? lotIdByKey.get(key) : null;

      if (lotId && task.lotId !== lotId) {
        await this.prisma.prismaClient.task.update({
          where: { id: task.id },
          data: { lotId },
        });
      }
    }
  }

  async create(createTaskDto: CreateTaskDto) {
    try {
      const { taskControlIds, ...taskData } = createTaskDto;

      // Create task with proper relationship handling
      const task = await this.prisma.prismaClient.task.create({
        data: {
          ...taskData,
          // Only include taskControls if taskControlIds is provided and not empty
          ...(taskControlIds && taskControlIds.length > 0
            ? {
                taskControls: {
                  connect: taskControlIds.map((id) => ({ id })),
                },
              }
            : {}),
        },
        include: {
          taskControls: true,
          lot: true, // Include lot relationship
        },
      });

      this.logger.info('Task created successfully');
      return { status: 200, message: 'Tâche créée avec succès', data: task };
    } catch (error) {
      this.logger.error(`Failed to create task ${error.message}`);
      throw new HttpException(
        'Échec de la création de la tâche',
        HttpStatus.BAD_REQUEST,
      );
    }
  }

  async findAll() {
    try {
      await this.repairPredefinedTaskLots();

      const tasks = await this.prisma.prismaClient.task.findMany({
        include: {
          taskControls: true,
          lot: true,
        },
      });
      const activityStatusRows =
        await this.prisma.prismaClient.activityTaskControlStatus.groupBy({
          by: ['status'],
          _count: {
            _all: true,
          },
        });

      this.logger.info(
        `[Dashboard][activitiesByStatus][raw ActivityTaskControlStatus] ${JSON.stringify(
          activityStatusRows,
        )}`,
      );
      this.logger.info(
        `[Dashboard][tasks][raw Task] ${JSON.stringify(
          tasks.map((task) => ({
            id: task.id,
            lotId: task.lotId,
            taskControlsCount: task.taskControls.length,
          })),
        )}`,
      );
      this.logger.info('Tasks retrieved successfully');
      return {
        status: 200,
        message: 'Liste des tâches récupérée avec succès',
        data: tasks,
      };
    } catch (error) {
      this.logger.error(`Failed to retrieve tasks ${error.message}`);
      throw new HttpException(
        'Échec de la récupération des tâches',
        HttpStatus.BAD_REQUEST,
      );
    }
  }

  async findOne(id: number) {
    try {
      const task = await this.prisma.prismaClient.task.findUnique({
        where: { id },
        include: {
          taskControls: true,
          lot: true,
        },
      });
      if (!task) {
        this.logger.warn(`Task with ID ${id} not found`);
        throw new HttpException('Tâche non trouvée', HttpStatus.NOT_FOUND);
      }
      this.logger.info(`Task with ID ${id} retrieved successfully`);
      return {
        status: 200,
        message: 'Tâche récupérée avec succès',
        data: task,
      };
    } catch (error) {
      // ✅ Fix — Re-throw HttpException as-is
      if (error instanceof HttpException) throw error; // ✅ preserve NOT_FOUND
      this.logger.error(`Failed to retrieve task with ID ${id}`);
      throw new HttpException(
        'Échec de la récupération de la tâche',
        HttpStatus.BAD_REQUEST,
      );
    }
  }

  async update(id: number, updateTaskDto: UpdateTaskDto) {
    try {
      const { taskControlIds, ...taskData } = updateTaskDto;

      // Update task with proper relationship handling
      const task = await this.prisma.prismaClient.task.update({
        where: { id },
        data: {
          ...taskData,
          // Handle taskControls relationship only when taskControlIds is provided and non-empty
          ...(Array.isArray(taskControlIds) && taskControlIds.length > 0
            ? {
                taskControls: {
                  // Set to exactly these connections when non-empty
                  set: taskControlIds.map((id) => ({ id })),
                },
              }
            : {}),
        },
        include: {
          taskControls: true,
          lot: true,
        },
      });

      this.logger.info(`Task with ID ${id} updated successfully`);
      return {
        status: 200,
        message: 'Tâche mise à jour avec succès',
        data: task,
      };
    } catch (error) {
      this.logger.error(
        `Failed to update task with ID ${id}: ${error.message}`,
      );
      throw new HttpException(
        'Échec de la mise à jour de la tâche',
        HttpStatus.BAD_REQUEST,
      );
    }
  }

  // ✅ Fix — delete in correct order
  async remove(id: number) {
    try {
      // 1️⃣ Delete ActivityTaskControlStatus first
      const taskControls = await this.prisma.prismaClient.taskControl.findMany({
        where: { taskId: id },
        select: { id: true },
      });

      const taskControlIds = taskControls.map((tc) => tc.id);

      await this.prisma.prismaClient.activityTaskControlStatus.deleteMany({
        where: { taskControlId: { in: taskControlIds } },
      });

      // 2️⃣ Then delete TaskControls
      await this.prisma.prismaClient.taskControl.deleteMany({
        where: { taskId: id },
      });

      // 3️⃣ Finally delete the Task
      await this.prisma.prismaClient.task.delete({
        where: { id },
      });

      this.logger.info(`Task with ID $${id} deleted successfully`);
      return { status: 200, message: 'Tâche supprimée avec succès' };
    } catch (error) {
      if (error instanceof HttpException) throw error;
      this.logger.error(`Failed to delete task with ID ${id}`);
      throw new HttpException(
        'Échec de la suppression de la tâche',
        HttpStatus.BAD_REQUEST,
      );
    }
  }
}
