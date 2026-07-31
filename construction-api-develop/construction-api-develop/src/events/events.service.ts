import { Injectable } from '@nestjs/common';
import { CreateEventDto } from './dto/create-event.dto';
import { UpdateEventDto } from './dto/update-event.dto';
import { PrismaService } from '../prisma/prisma.service';
import { format } from 'date-fns';
import { fr } from 'date-fns/locale';
import { NotificationService } from 'src/notification/notification.service';
import { MailService } from '../mail/mail.service';

@Injectable()
export class EventsService {
  constructor(
    private prisma: PrismaService,
    private readonly notificationService: NotificationService,
    private readonly mailService: MailService,
  ) {}

  async create(createEventDto: CreateEventDto) {
    try {
      const {
        eventUsers = [],
        eventSections = [],
        eventActivities = [],
        activityIds = [],
        participantIds = [],
        projectId,
        ...eventData
      } = createEventDto;
      const selectedEventUsersByPayload = participantIds
        .filter((userId) => Number.isInteger(userId))
        .map((userId) => ({ userId }));
      const selectedEventUsers = [
        ...eventUsers.filter((user) => Number.isInteger(user?.userId)),
        ...selectedEventUsersByPayload,
      ].filter(
        (user, index, users) =>
          users.findIndex((item) => item.userId === user.userId) === index,
      );
      const selectedEventActivities = eventActivities.filter((activity) =>
        Number.isInteger(activity?.activityId),
      );
      const selectedTaskIds = activityIds.filter((activityId) =>
        Number.isInteger(activityId),
      );
      const projectConnect = Number.isInteger(projectId)
        ? { project: { connect: { id: projectId } } }
        : {};
      const processedActivityIdList: number[] = [];
      const processedActivityIds = new Set<number>();

      for (const taskId of selectedTaskIds) {
        const activityId = await this.createActivityFromTask(
          taskId,
          projectId || 0,
        );
        if (activityId && !processedActivityIds.has(activityId)) {
          processedActivityIds.add(activityId);
          processedActivityIdList.push(activityId);
        }
      }

      for (const ea of selectedEventActivities) {
        if (ea.isPredefined) {
          const activityId = await this.createActivityFromTask(
            ea.activityId,
            projectId || 0,
            ea.taskControlIds,
          );
          if (activityId && !processedActivityIds.has(activityId)) {
            processedActivityIds.add(activityId);
            processedActivityIdList.push(activityId);
          }
          continue;
        }

        const existingActivity =
          await this.prisma.prismaClient.activity.findUnique({
            where: { id: ea.activityId },
          });
        if (
          existingActivity &&
          !processedActivityIds.has(existingActivity.id)
        ) {
          processedActivityIds.add(existingActivity.id);
          processedActivityIdList.push(existingActivity.id);
        } else {
          const activityId = await this.createActivityFromTask(
            ea.activityId,
            projectId || 0,
            ea.taskControlIds,
          );
          if (activityId && !processedActivityIds.has(activityId)) {
            processedActivityIds.add(activityId);
            processedActivityIdList.push(activityId);
          }
        }
      }

      const event = await this.prisma.prismaClient.event.create({
        data: {
          ...eventData,
          ...projectConnect,
          eventActivities:
            processedActivityIdList.length > 0
              ? {
                  create: processedActivityIdList.map((activityId) => ({
                    activity: {
                      connect: { id: activityId },
                    },
                  })),
                }
              : undefined,
          eventUsers:
            selectedEventUsers.length > 0
              ? {
                  create: selectedEventUsers.map((eventUser) => ({
                    user: {
                      connect: { id: eventUser.userId },
                    },
                  })),
                }
              : undefined,
        },
      });

      if (eventSections.length > 0) {
        const eventSectionsData = eventSections.map((section) => ({
          ...section,
          eventId: event.id,
        }));
        await this.prisma.prismaClient.eventSection.createMany({
          data: eventSectionsData,
        });
      }

      await this.sendEventInvitation(selectedEventUsers, event);
      await this.notificationService.addNotifications(
        selectedEventUsers.map((user) => user.userId),
        'event',
        event.id,
        `Vous avez été invité à l'événement ${event.name}`,
      );
      return event.id;
    } catch (error) {
      throw new Error(error.message || 'Failed to create event');
    }
  }

  private async createActivityFromTask(
    taskId: number,
    projectId: number,
    taskControlIds?: number[],
  ) {
    const task = await this.prisma.prismaClient.task.findUnique({
      where: { id: taskId },
      include: { taskControls: true },
    });

    if (!task) return null;

    const selectedTaskControlIds = new Set(
      (taskControlIds?.length
        ? taskControlIds
        : task.taskControls.map((taskControl) => taskControl.id)
      ).filter((taskControlId) => Number.isInteger(taskControlId)),
    );

    const matchingActivities = await this.prisma.prismaClient.activity.findMany({
      where: {
        projectId,
        name: task.name,
        lotId: task.lotId,
      },
      include: { taskControls: true },
    });
    let activity = matchingActivities.find((item) => {
      const existingControlIds = new Set(
        item.taskControls.map((link) => link.taskControlId),
      );
      return (
        existingControlIds.size === selectedTaskControlIds.size &&
        [...selectedTaskControlIds].every((controlId) =>
          existingControlIds.has(controlId),
        )
      );
    });

    if (!activity) {
      activity = await this.prisma.prismaClient.activity.create({
        data: {
          name: task.name,
          description: task.description || '',
          project: {
            connect: { id: projectId },
          },
          lotId: task.lotId,
        },
        include: { taskControls: true },
      });
    }

    const existingTaskControlIds = new Set(
      activity.taskControls.map((link) => link.taskControlId),
    );
    const missingTaskControls = task.taskControls
      .filter((taskControl) => selectedTaskControlIds.has(taskControl.id))
      .filter((taskControl) => !existingTaskControlIds.has(taskControl.id))
      .map((taskControl) => ({
        activityId: activity.id,
        taskControlId: taskControl.id,
        status: 'notTraited',
      }));

    if (missingTaskControls.length > 0) {
      await this.prisma.prismaClient.activityTaskControlStatus.createMany({
        data: missingTaskControls,
        skipDuplicates: true,
      });
    }

    return activity.id;
  }

  async sendEventInvitation(eventUsers, event) {
    try {
      // Check if eventUsers is not empty
      if (eventUsers.length === 0) {
        console.log('No event users to send invitation to.');
        return; // Do nothing if eventUsers is empty
      }

      const inviter = await this.prisma.prismaClient.user.findUnique({
        where: { id: event.userId },
        select: { firstname: true, lastname: true },
      });

      const inviterName = inviter
        ? `${inviter.firstname} ${inviter.lastname}`
        : "L'organisateur";

      const userIds = eventUsers
        .map((user) => user.userId)
        .filter((userId) => Number.isInteger(userId));
      const userEmails = await this.prisma.prismaClient.user.findMany({
        where: { id: { in: userIds } },
        select: { email: true },
      });

      const recipientEmails = userEmails
        .map((user) => user.email)
        .filter((email): email is string => Boolean(email));

      if (recipientEmails.length === 0) {
        console.log('No recipient emails found for event invitation.');
        return;
      }

      // Use the mail service to send the invitation
      await this.mailService.sendEventInvitation(
        recipientEmails,
        event,
        inviterName,
      );
      console.log('Invitation email sent successfully.');
    } catch (error) {
      console.error('Error sending invitation email:', error);
    }
  }

  async findAll() {
    try {
      const events = await this.prisma.prismaClient.event.findMany({
        include: {
          eventUsers: {
            include: {
              user: true,
            },
          },
          eventActivities: {
            include: {
              activity: true,
            },
          },

          eventSections: {
            include: {
              eventItems: true,
            },
          },
        },
        orderBy: {
          createdAt: 'desc', // Sort by createdAt in descending order
        },
      });
      return events;
    } catch (error) {
      throw new Error(error.message || `Failed to Find All Events`);
    }
  }

  async findOne(id: number) {
    try {
      // Fetch event data with relations
      const event = await this.prisma.prismaClient.event.findFirst({
        where: { id },
        include: {
          project: true, // Include project details
          eventActivities: {
            include: {
              activity: {
                include: {
                  taskControls: {
                    include: {
                      taskControl: {
                        include: {
                          task: true, // Include task details
                        },
                      },
                    },
                  },
                },
              },
            },
          },
          eventUsers: {
            include: {
              user: true,
            },
          },
        },
      });

      if (!event) {
        throw new Error(`Event with ID ${id} not found.`);
      }

      // Process data to structure activities with tasks and taskControls
      const activityMap = new Map<number, any>();

      event.eventActivities.forEach((eventActivity) => {
        const { activity } = eventActivity;

        if (!activityMap.has(activity.id)) {
          activityMap.set(activity.id, {
            activity: {
              id: activity.id,
              name: activity.name,
              description: activity.description,
              zone: activity.zone,
            },
            tasks: new Map<number, any>(),
            statusCounts: {
              notTraited: 0,
              conforme: 0,
              notConforme: 0,
            },
          });
        }

        const activityEntry = activityMap.get(activity.id);

        activity.taskControls.forEach((taskControlLink) => {
          const { taskControl } = taskControlLink;
          const { task } = taskControl;

          if (!activityEntry.tasks.has(task.id)) {
            activityEntry.tasks.set(task.id, {
              task: {
                id: task.id,
                name: task.name,
                description: task.description,
              },
              taskControls: [],
              taskControlCounts: {
                notTraited: 0,
                conforme: 0,
                notConforme: 0,
              },
            });
          }

          const taskEntry = activityEntry.tasks.get(task.id);

          // Add taskControl details
          taskEntry.taskControls.push({
            id: taskControl.id,
            name: taskControl.name,
            description: taskControl.description,
            status: taskControlLink.status,
            descriptionTaskControl: taskControlLink.description,
            evidencePath: taskControlLink.evidencePath,
            idTaskControlStatus: taskControlLink.id,
          });

          // Update taskControlCounts and activity statusCounts
          const status = taskControlLink.status;
          if (status === 'notTraited') {
            taskEntry.taskControlCounts.notTraited += 1;
            activityEntry.statusCounts.notTraited += 1;
          } else if (status === 'conforme') {
            taskEntry.taskControlCounts.conforme += 1;
            activityEntry.statusCounts.conforme += 1;
          } else if (status === 'notConforme') {
            taskEntry.taskControlCounts.notConforme += 1;
            activityEntry.statusCounts.notConforme += 1;
          }
        });
      });

      // Format the response
      const activities = [...activityMap.values()].map((activityEntry) => ({
        activity: activityEntry.activity,
        tasks: [...activityEntry.tasks.values()].map((taskEntry) => ({
          task: taskEntry.task,
          taskControls: taskEntry.taskControls,
          taskControlCounts: taskEntry.taskControlCounts,
        })),
        statusCounts: activityEntry.statusCounts,
      }));

      return {
        id: event.id,
        userId: event.userId,
        title: event.title,
        description: event.description,
        zone: event.zone,
        name: event.name,
        date: event.date,
        startHour: event.startHour,
        endHour: event.endHour,
        project: event.project
          ? { id: event.project.id, name: event.project.name }
          : null,
        eventUsers: event.eventUsers,
        activities,
      };
    } catch (error) {
      throw new Error(error.message || `Failed to process event with ID ${id}`);
    }
  }

  async update(id: number, updateEventDto: UpdateEventDto) {
    try {
      const {
        eventUsers = [],
        eventSections = [],
        eventActivities = [],
        activityIds = [],
        participantIds = [],
        ...eventData
      } = updateEventDto;
      const selectedEventUsersByPayload = participantIds
        .filter((userId) => Number.isInteger(userId))
        .map((userId) => ({ userId }));
      const selectedEventUsers = [
        ...eventUsers.filter((user) => Number.isInteger(user?.userId)),
        ...selectedEventUsersByPayload,
      ].filter(
        (user, index, users) =>
          users.findIndex((item) => item.userId === user.userId) === index,
      );
      const selectedEventActivities = eventActivities.filter((activity) =>
        Number.isInteger(activity?.activityId),
      );
      const previousEventUsers =
        await this.prisma.prismaClient.eventUser.findMany({
          where: { eventId: id },
          select: { userId: true },
        });
      const previousUserIds = new Set(
        previousEventUsers.map((user) => user.userId),
      );

      // Update main event data
      const event = await this.prisma.prismaClient.event.update({
        where: { id: id },
        data: { ...eventData },
      });

      // Update eventUsers: clear existing users and add new ones
      if (selectedEventUsers.length > 0) {
        await this.prisma.prismaClient.eventUser.deleteMany({
          where: { eventId: id },
        });
        const eventUsersData = selectedEventUsers.map((user) => ({
          ...user,
          eventId: event.id,
        }));
        await this.prisma.prismaClient.eventUser.createMany({
          data: eventUsersData,
        });
        const newEventUserIds = selectedEventUsers
          .map((user) => user.userId)
          .filter((userId) => !previousUserIds.has(userId));
        if (newEventUserIds.length > 0) {
          await this.notificationService.addNotifications(
            newEventUserIds,
            'event',
            event.id,
            `Vous avez ete invite a l'evenement ${event.name}`,
            'pending',
            true,
            'Invitation evenement',
          );
        }
      }

      // Update eventActivities: clear existing activities and add new ones
      if (selectedEventActivities.length > 0) {
        await this.prisma.prismaClient.eventActivity.deleteMany({
          where: { eventId: id },
        });
        const processedActivityIds = new Set<number>();
        const eventActivitiesData = [];

        for (const activity of selectedEventActivities) {
          let activityId: number | null = null;

          if (activity.isPredefined) {
            activityId = await this.createActivityFromTask(
              activity.activityId,
              event.projectId || 0,
              activity.taskControlIds,
            );
          } else {
            const existingActivity =
              await this.prisma.prismaClient.activity.findUnique({
                where: { id: activity.activityId },
              });
            activityId = existingActivity
              ? existingActivity.id
              : await this.createActivityFromTask(
                  activity.activityId,
                  event.projectId || 0,
                  activity.taskControlIds,
                );
          }

          if (activityId && !processedActivityIds.has(activityId)) {
            processedActivityIds.add(activityId);
            eventActivitiesData.push({
              activityId,
              eventId: event.id,
            });
          }
        }

        await this.prisma.prismaClient.eventActivity.createMany({
          data: eventActivitiesData,
        });
      }

      // Update eventSections: clear existing sections and add new ones
      if (eventSections.length > 0) {
        await this.prisma.prismaClient.eventSection.deleteMany({
          where: { eventId: id },
        });
        const eventSectionsData = eventSections.map((section) => ({
          ...section,
          eventId: event.id,
        }));
        await this.prisma.prismaClient.eventSection.createMany({
          data: eventSectionsData,
        });
      }

      return event.id;
    } catch (error) {
      throw new Error(error.message || `Failed to update event`);
    }
  }

  async remove(id: number) {
    try {
      await this.prisma.prismaClient.eventUser.deleteMany({
        where: { eventId: id },
      });
      await this.prisma.prismaClient.eventFile.deleteMany({
        where: { eventId: id },
      });
      await this.prisma.prismaClient.eventSection.deleteMany({
        where: { eventId: id },
      });
      await this.prisma.prismaClient.event.delete({ where: { id } });
      return id;
    } catch (error) {
      throw new Error(error.message || `Failed to Delete Event ${id}`);
    }
  }

  async findAllByProjectId(projectId: number) {
    try {
      const events = await this.prisma.prismaClient.event.findMany({
        where: {
          projectId,
        },
        include: {
          project: {
            select: {
              name: true, // Only return the project name
            },
          },
          eventUsers: {
            include: {
              user: true,
            },
          },
          eventSections: true,
        },
      });

      // Return 200 with an empty list if no events found
      return events;
    } catch (error) {
      throw new Error(
        error.message || `Failed to retrieve events for projectId ${projectId}`,
      );
    }
  }

  async findAllByUserId(userId: number) {
    try {
      const events = await this.prisma.prismaClient.event.findMany({
        where: {
          userId,
        },
        include: {
          project: {
            select: {
              name: true, // Only return the project name
            },
          },
          eventUsers: {
            include: {
              user: true,
            },
          },
          eventSections: true,
        },
      });

      // Return 200 with an empty list if no events found
      return events;
    } catch (error) {
      throw new Error(
        error.message || `Failed to retrieve events for userId ${userId}`,
      );
    }
  }
}
