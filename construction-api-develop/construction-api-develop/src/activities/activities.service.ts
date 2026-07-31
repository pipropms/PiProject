import {
  Injectable,
  NotFoundException,
  HttpException,
  HttpStatus,
} from '@nestjs/common';
import * as fs from 'fs';
import * as path from 'path';
import { PrismaService } from '../prisma/prisma.service';
import { CreateActivityDto } from './dto/create-activity.dto';
import { UpdateActivityDto } from './dto/update-activity.dto';
import { WinstonLogger } from 'src/winston-logger.config';
import { tr } from 'date-fns/locale';
import { NotificationService } from 'src/notification/notification.service';

type JsonTaskControl = {
  name?: string;
  description?: string;
  referencePath?: string;
};

type JsonTaskItem = {
  task?: {
    name?: string;
    description?: string;
    taskControls?: JsonTaskControl[];
  };
};

type ProjectLotItem = {
  id: number;
  name: string;
};

const TASKS_BY_LOT_KEY: Record<string, string[]> = {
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
export class ActivitiesService {
  private readonly logger = new WinstonLogger();

  constructor(
    private readonly prisma: PrismaService,
    private readonly notificationService: NotificationService,
  ) {}

  async create(createActivityDto: CreateActivityDto) {
    try {
      const newActivity = await this.prisma.prismaClient.activity.create({
        data: {
          name: createActivityDto.name,
          description: createActivityDto.description,
          projectId: createActivityDto.projectId,
          delai: createActivityDto.delai,
          delai_unity: createActivityDto.delai_unity,
          documentation: createActivityDto.documentation,
          zone: createActivityDto.zone,
          taskControlsIds: createActivityDto.taskControlsIds,
          lotId: createActivityDto.lotId ?? null,
        },
      });

      // Insert entries into the ActivityTaskControlStatus table
      await this.prisma.prismaClient.activityTaskControlStatus.createMany({
        data: createActivityDto.taskControlsIds.map((taskControlId) => ({
          activityId: newActivity.id,
          taskControlId,
          status: 'notTraited',
        })),
      });

      // Insert entries into the ActivityUser table
      if (
        createActivityDto.activityUsers &&
        createActivityDto.activityUsers.length > 0
      ) {
        await this.prisma.prismaClient.activityUser.createMany({
          data: createActivityDto.activityUsers.map((userId) => ({
            activityId: newActivity.id,
            userId,
          })),
        });
      }
      this.notificationService.addNotifications(
        createActivityDto.activityUsers.map((user) => user),
        'activity',
        newActivity.id,
        `Vous avez été invité à l'activité ${newActivity.name}`,
      );

      this.logger.info('Activity created successfully');
      return {
        status: 200,
        message: 'Activity created successfully',
        data: newActivity,
      };
    } catch (error) {
      this.logger.error(`Failed to create activity: ${error.message}`);
      throw new HttpException(
        'Failed to create activity',
        HttpStatus.BAD_REQUEST,
      );
    }
  }

  async findAll() {
    try {
      const activities = await this.prisma.prismaClient.activity.findMany({
        include: {
          defectActivities: true,
          eventItems: true,
          eventActivities: true,
          taskControls: true,
          activityUsers: {
            include: {
              user: {
                select: {
                  firstname: true,
                  lastname: true,
                  image: {
                    select: {
                      path: true, // Only selecting the path from the image field
                    },
                  },
                },
              },
            },
          },
        },
      });

      this.logger.info(
        `[Dashboard][activitiesByStatus][raw Activity] ${JSON.stringify(
          activities.map((activity) => ({
            id: activity.id,
            projectId: activity.projectId,
            taskControls: activity.taskControls.map((control) => ({
              id: control.id,
              status: control.status,
              activityId: control.activityId,
              taskControlId: control.taskControlId,
            })),
          })),
        )}`,
      );

      this.logger.info('Fetched all activities successfully');
      return activities;
    } catch (error) {
      this.logger.error(`Failed to fetch activities: ${error.message}`);
      throw new HttpException(
        'Failed to fetch activities',
        HttpStatus.INTERNAL_SERVER_ERROR,
      );
    }
  }
  async findByProjectId(projectId: number) {
    try {
      const activities = await this.prisma.prismaClient.activity.findMany({
        where: { projectId: projectId },
        include: {
          taskControls: {
            include: {
              taskControl: {
                include: {
                  task: {
                    include: {
                      lot: true,
                    },
                  },
                },
              },
            },
          },
        },
      });

      if (!activities.length) {
        this.logger.info(`No activities found for project ID ${projectId}`);
        return [];
      }

      this.logger.info(
        `Fetched ${activities.length} activities for project ID ${projectId}`,
      );
      return activities;
    } catch (error) {
      this.logger.error(
        `Failed to fetch activities for project ID ${projectId}: ${error.message}`,
      );
      throw new HttpException(
        'Failed to fetch activities',
        HttpStatus.INTERNAL_SERVER_ERROR,
      );
    }
  }
  async findByLotId(lotId: number) {
    try {
      const activities = await this.prisma.prismaClient.activity.findMany({
        where: { lotId },
        include: {
          taskControls: {
            include: {
              taskControl: {
                include: {
                  task: {
                    include: {
                      lot: true,
                    },
                  },
                },
              },
            },
          },
        },
      });

      if (!activities.length) {
        this.logger.info(`No activities found for lot ID ${lotId}`);
        return [];
      }

      this.logger.info(
        `Fetched ${activities.length} activities for lot ID ${lotId}`,
      );
      return activities;
    } catch (error) {
      this.logger.error(
        `Failed to fetch activities for lot ID ${lotId}: ${error.message}`,
      );
      throw new HttpException(
        'Failed to fetch activities by lot',
        HttpStatus.INTERNAL_SERVER_ERROR,
      );
    }
  }

  async findByProjectLots(projectId: number) {
    try {
      const [projectLots, directLots, childProjects] = await Promise.all([
        this.prisma.prismaClient.projectLot.findMany({
          where: { projectId },
          include: {
            lot: {
              select: {
                id: true,
                name: true,
              },
            },
          },
        }),
        this.prisma.prismaClient.lot.findMany({
          where: { projectId },
          select: { id: true, name: true },
        }),
        this.prisma.prismaClient.project.findMany({
          where: { parentId: projectId },
          select: { id: true, name: true },
        }),
      ]);

      let selectedLots = Array.from(
        new Map(
          [
            ...projectLots
              .map((projectLot) => projectLot.lot)
              .filter((lot): lot is ProjectLotItem => Boolean(lot)),
            ...directLots,
          ].map((lot) => [lot.id, lot]),
        ).values(),
      );

      if (selectedLots.length === 0 && childProjects.length > 0) {
        selectedLots = await this.ensureLotsForProjectChildren(
          projectId,
          childProjects,
        );
      }
      const lotIds = selectedLots.map((lot) => lot.id);

      this.logger.info(
        `Project ${projectId} selected lots: ${selectedLots
          .map((lot) => `${lot.id}:${lot.name}`)
          .join(', ')}`,
      );

      if (lotIds.length === 0) {
        this.logger.info(`No lots selected for project ID ${projectId}`);
        return [];
      }

      const tasks = await this.prisma.prismaClient.task.findMany({
        where: { lotId: { in: lotIds } },
        include: { taskControls: true, lot: true },
      });

      const sourceTasks =
        tasks.length > 0
          ? this.mapDbTasksToPredefinedActivities(projectId, tasks)
          : await this.findJsonTasksByProjectLots(projectId, selectedLots);

      this.logger.info(
        `Fetched ${sourceTasks.length} selected-lot activities for project ID ${projectId}`,
      );
      return sourceTasks;
    } catch (error) {
      this.logger.error(
        `Failed to fetch activities for project lots ${projectId}: ${error.message}`,
      );
      throw new HttpException(
        'Failed to fetch activities by project lots',
        HttpStatus.INTERNAL_SERVER_ERROR,
      );
    }
  }

  private mapDbTasksToPredefinedActivities(projectId: number, tasks: any[]) {
    return tasks.map((task) => ({
      id: task.id,
      name: task.name,
      isPredefined: true,
      description: task.description,
      projectId,
      lotId: task.lotId,
      lot: task.lot,
      zone: null,
      delai: null,
      delai_unity: null,
      taskControls: task.taskControls.map((tc) => ({
        taskControl: {
          id: tc.id,
          name: tc.name,
          description: tc.description,
          referencePath: tc.referencePath,
          taskId: tc.taskId,
          task: {
            id: task.id,
            name: task.name,
            description: task.description,
            lotId: task.lotId,
            lot: task.lot,
          },
        },
      })),
    }));
  }

  private async ensureLotsForProjectChildren(
    projectId: number,
    childProjects: ProjectLotItem[],
  ): Promise<ProjectLotItem[]> {
    const lots: ProjectLotItem[] = [];

    for (const child of childProjects) {
      const existingLot = await this.prisma.prismaClient.lot.findFirst({
        where: {
          projectId,
          name: child.name,
        },
        select: {
          id: true,
          name: true,
        },
      });

      if (existingLot) {
        lots.push(existingLot);
        continue;
      }

      const createdLot = await this.prisma.prismaClient.lot.create({
        data: {
          projectId,
          name: child.name,
          description: null,
        },
        select: {
          id: true,
          name: true,
        },
      });

      lots.push(createdLot);
    }

    return lots;
  }

  private async findJsonTasksByProjectLots(
    projectId: number,
    lots: ProjectLotItem[],
  ) {
    const tasksPath = path.resolve(process.cwd(), 'assets', 'tasks.json');

    if (!fs.existsSync(tasksPath)) {
      this.logger.warn(`Predefined tasks JSON not found at ${tasksPath}`);
      return [];
    }

    const tasksJson = JSON.parse(
      fs.readFileSync(tasksPath, 'utf-8'),
    ) as JsonTaskItem[];
    const selectedLotKeys = new Set(
      lots
        .map((lot) => this.getLotKeyForLotName(lot.name))
        .filter((lotKey): lotKey is string => Boolean(lotKey)),
    );

    const createdTasks = [];

    for (const item of tasksJson) {
      const taskData = item.task;
      if (!taskData?.name) continue;

      const lotKey = this.getLotKeyForTask(taskData.name);
      if (!lotKey || !selectedLotKeys.has(lotKey)) continue;

      const lot = lots.find(
        (itemLot) => this.getLotKeyForLotName(itemLot.name) === lotKey,
      );
      if (!lot) continue;

      const task = await this.prisma.prismaClient.task.upsert({
        where: { name: taskData.name },
        update: {
          description: taskData.description ?? null,
          lotId: lot.id,
        },
        create: {
          name: taskData.name,
          description: taskData.description ?? null,
          lotId: lot.id,
        },
      });

      for (const controlData of taskData.taskControls ?? []) {
        if (!controlData.name) continue;

        await this.prisma.prismaClient.taskControl.upsert({
          where: {
            name_taskId: {
              name: controlData.name,
              taskId: task.id,
            },
          },
          update: {
            description: controlData.description ?? null,
            referencePath: controlData.referencePath ?? null,
          },
          create: {
            name: controlData.name,
            description: controlData.description ?? null,
            referencePath: controlData.referencePath ?? null,
            taskId: task.id,
          },
        });
      }

      createdTasks.push(task);
    }

    const tasks = await this.prisma.prismaClient.task.findMany({
      where: { id: { in: createdTasks.map((task) => task.id) } },
      include: { taskControls: true, lot: true },
    });

    return this.mapDbTasksToPredefinedActivities(projectId, tasks);
  }

  private normalizeName(value?: string | null): string {
    return (value ?? '')
      .normalize('NFD')
      .replace(/[\u0300-\u036f]/g, '')
      .replace(/[ÅœŒœ]/g, 'oe')
      .toLowerCase()
      .trim();
  }

  private getLotKeyForTask(taskName: string): string | null {
    const normalizedTaskName = this.normalizeName(taskName);

    for (const [lotKey, taskNames] of Object.entries(TASKS_BY_LOT_KEY)) {
      const found = taskNames.some(
        (name) => this.normalizeName(name) === normalizedTaskName,
      );

      if (found) return lotKey;
    }

    return null;
  }

  private getLotKeyForLotName(lotName?: string | null): string | null {
    const normalizedLotName = this.normalizeName(lotName);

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

  /*
      const lotIds = [
        ...new Set([
          ...projectLots.map((pl) => pl.lotId),
          ...directLots.map((lot) => lot.id),
        ]),
      ];

      if (lotIds.length === 0) {
        this.logger.info(`No lots found for project ID ${projectId}`);
        return [];
      }

      const tasks = await this.prisma.prismaClient.task.findMany({
        where: { lotId: { in: lotIds } },
        include: { taskControls: true, lot: true },
      });

      const mapped = tasks.map((task) => ({
        id: task.id,
        name: task.name,
        isPredefined: true,
        description: task.description,
        projectId: projectId,
        lotId: task.lotId,
        lot: task.lot,
        zone: null,
        delai: null,
        delai_unity: null,
        taskControls: task.taskControls.map((tc) => ({
          taskControl: {
            id: tc.id,
            name: tc.name,
            description: tc.description,
            referencePath: tc.referencePath,
            taskId: tc.taskId,
            task: {
              id: task.id,
              name: task.name,
              description: task.description,
              lotId: task.lotId,
              lot: task.lot,
            },
          },
        })),
      }));

      this.logger.info(
        `Fetched ${mapped.length} tasks from project lots for project ID ${projectId}`,
      );
      return mapped;
    } catch (error) {
      this.logger.error(
        `Failed to fetch activities for project lots ${projectId}: ${error.message}`,
      );
      throw new HttpException(
        'Failed to fetch activities by project lots',
        HttpStatus.INTERNAL_SERVER_ERROR,
      );
    }
  }*/

  async findOne(id: number) {
    try {
      const activity = await this.prisma.prismaClient.activity.findUnique({
        where: { id },
        include: {
          project: true,
          defectActivities: true,
          eventItems: true,
          eventActivities: true,
        },
      });

      if (!activity) {
        this.logger.warn(`Activity with ID ${id} not found`);
        throw new NotFoundException(`Activity with ID ${id} not found`);
      }

      this.logger.info(`Fetched activity with ID ${id} successfully`);
      return activity;
    } catch (error) {
      this.logger.error(
        `Failed to fetch activity with ID ${id}: ${error.message}`,
      );
      throw new HttpException(
        'Failed to fetch activity',
        HttpStatus.INTERNAL_SERVER_ERROR,
      );
    }
  }

  async update(id: number, updateActivityDto: UpdateActivityDto) {
    try {
      await this.findOne(id); // Ensure the activity exists

      const updatedActivity = await this.prisma.prismaClient.activity.update({
        where: { id },
        data: {
          name: updateActivityDto.name,
          description: updateActivityDto.description,
          projectId: updateActivityDto.projectId,
          delai: updateActivityDto.delai,
          delai_unity: updateActivityDto.delai_unity,
          documentation: updateActivityDto.documentation,
          zone: updateActivityDto.zone,
          lotId: updateActivityDto.lotId ?? undefined,
        },
      });

      // Update entries in the ActivityTaskControlStatus table if taskControlsIds are provided
      if (
        updateActivityDto.taskControlsIds &&
        updateActivityDto.taskControlsIds.length > 0
      ) {
        // First, delete existing task control statuses for this activity
        await this.prisma.prismaClient.activityTaskControlStatus.deleteMany({
          where: { activityId: id },
        });

        // Then, create new task control statuses
        await this.prisma.prismaClient.activityTaskControlStatus.createMany({
          data: updateActivityDto.taskControlsIds.map((taskControlId) => ({
            activityId: id,
            taskControlId,
            status: 'notTraited',
          })),
        });
      }

      // Update entries in the ActivityUser table if activityUsers are provided
      if (
        updateActivityDto.activityUsers &&
        updateActivityDto.activityUsers.length > 0
      ) {
        // First, delete existing activity users for this activity
        await this.prisma.prismaClient.activityUser.deleteMany({
          where: { activityId: id },
        });

        // Then, create new activity users
        await this.prisma.prismaClient.activityUser.createMany({
          data: updateActivityDto.activityUsers.map((userId) => ({
            activityId: id,
            userId,
          })),
        });

        // Send notifications to users about the updated activity
        this.notificationService.addNotifications(
          updateActivityDto.activityUsers.map((user) => user),
          'activity',
          id,
          `L'activité ${updatedActivity.name} a été mise à jour et vous y êtes assigné(e)`,
        );
      }

      this.logger.info(`Activity with ID ${id} updated successfully`);
      return {
        status: 200,
        message: 'Activity updated successfully',
        data: updatedActivity,
      };
    } catch (error) {
      this.logger.error(
        `Failed to update activity with ID ${id}: ${error.message}`,
      );
      throw new HttpException(
        error.message || `Failed to update activity ${error.message}`,
        HttpStatus.BAD_REQUEST,
      );
    }
  }

  async remove(id: number) {
    try {
      await this.findOne(id); // Ensure the activity exists

      const deletedActivity = await this.prisma.prismaClient.activity.delete({
        where: { id },
      });

      this.logger.info(`Activity with ID ${id} deleted successfully`);
      return {
        status: 200,
        message: 'Activity deleted successfully',
        data: deletedActivity,
      };
    } catch (error) {
      this.logger.error(
        `Failed to delete activity with ID ${id}: ${error.message}`,
      );
      throw new HttpException(
        'Failed to delete activity',
        HttpStatus.INTERNAL_SERVER_ERROR,
      );
    }
  }
}
