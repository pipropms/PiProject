import { PrismaClient } from '@prisma/client';
import * as bcrypt from 'bcryptjs';
import * as fs from 'fs';
import * as path from 'path';
import { clearDemoData } from './demo-clear';

const prisma = new PrismaClient();
const demoDataPath = path.resolve(__dirname, '../demo-data/pfe-demo.json');
const demoData = JSON.parse(fs.readFileSync(demoDataPath, 'utf8'));

async function main() {
  await clearDemoData(false);

  const passwordHash = await bcrypt.hash(demoData.loginPassword, 10);
  const adminData = demoData.users.find((user: any) => user.isAdmin) ?? demoData.users[0];

  const organization = await prisma.organization.create({
    data: demoData.organization,
  });

  const users = new Map<string, any>();
  for (const user of demoData.users) {
    const createdUser = await prisma.user.create({
      data: {
        firstname: user.firstname,
        lastname: user.lastname,
        email: user.email,
        phone: user.phone,
        function: user.function,
        isActive: true,
        isConfirmed: true,
        isAdmin: Boolean(user.isAdmin),
        password: passwordHash,
        organizationId: organization.id,
      },
    });
    users.set(user.email, createdUser);
  }

  const admin = users.get(adminData.email);
  const company = await prisma.company.create({
    data: {
      name: demoData.company.name,
      organismeType: demoData.company.organismeType,
      billingEmail: demoData.company.billingEmail,
      subscriptionStatus: 'active',
      plan: 'pfe-demo',
      seats: demoData.users.length,
    },
  });

  await prisma.companyOrganization.create({
    data: {
      companyId: company.id,
      organizationId: organization.id,
      addedByUserId: admin.id,
    },
  });

  for (const user of demoData.users) {
    const createdUser = users.get(user.email);
    await prisma.userCompany.create({
      data: {
        userId: createdUser.id,
        companyId: company.id,
        role: user.role ?? 'member',
        status: 'active',
      },
    });
  }

  const project = await prisma.project.create({
    data: {
      ...demoData.project,
      startDate: new Date(demoData.project.startDate),
      endDate: new Date(demoData.project.endDate),
      organizationId: organization.id,
    },
  });

  for (const user of demoData.users) {
    const createdUser = users.get(user.email);
    await prisma.userProject.create({
      data: {
        userId: createdUser.id,
        projectId: project.id,
        role: user.role ?? 'member',
        status: 'accepted',
      },
    });
  }

  const taskControlsByTaskName = new Map<string, any[]>();
  for (const lotData of demoData.lots) {
    const lot = await prisma.lot.create({
      data: {
        name: lotData.name,
        description: lotData.description,
        projectId: project.id,
      },
    });

    await prisma.projectLot.create({
      data: {
        projectId: project.id,
        lotId: lot.id,
      },
    });

    for (const taskData of lotData.tasks) {
      const task = await prisma.task.create({
        data: {
          name: taskData.name,
          description: taskData.description,
          lotId: lot.id,
        },
      });

      const controls = [];
      for (const controlName of taskData.controls) {
        const control = await prisma.taskControl.create({
          data: {
            name: controlName,
            description: `Controle demo pour ${taskData.name}`,
            taskId: task.id,
          },
        });
        controls.push(control);
      }
      taskControlsByTaskName.set(taskData.name, controls);
    }
  }

  const activities = new Map<string, any>();
  for (const activityData of demoData.activities) {
    const controls = taskControlsByTaskName.get(activityData.taskName) ?? [];
    const activity = await prisma.activity.create({
      data: {
        name: activityData.name,
        description: activityData.description,
        zone: activityData.zone,
        projectId: project.id,
        delai: activityData.delai,
        delai_unity: activityData.delai_unity,
        taskControlsIds: controls.map((control) => control.id),
      },
    });
    activities.set(activityData.name, activity);

    const assignee = users.get(activityData.assigneeEmail);
    if (assignee) {
      await prisma.activityUser.create({
        data: {
          activityId: activity.id,
          userId: assignee.id,
        },
      });
    }

    for (const control of controls) {
      await prisma.activityTaskControlStatus.create({
        data: {
          activityId: activity.id,
          taskControlId: control.id,
          status: activityData.status,
          description: `Statut demo: ${activityData.status}`,
        },
      });
    }
  }

  for (const folderData of demoData.folders) {
    const folder = await prisma.folder.create({
      data: {
        name: folderData.name,
        projectId: project.id,
      },
    });

    for (const fileData of folderData.files) {
      await prisma.file.create({
        data: {
          name: fileData.name,
          path: fileData.path,
          size: fileData.size,
          folderId: folder.id,
        },
      });
    }
  }

  for (const zoneData of demoData.zones) {
    await prisma.zone.create({
      data: {
        name: zoneData.name,
        description: zoneData.description,
        projectId: project.id,
      },
    });
  }

  for (const eventData of demoData.events) {
    const event = await prisma.event.create({
      data: {
        title: eventData.title,
        name: eventData.title,
        description: eventData.description,
        zone: eventData.zone,
        date: new Date(eventData.date),
        startHour: eventData.startHour,
        endHour: eventData.endHour,
        projectId: project.id,
        userId: admin.id,
      },
    });

    for (const user of users.values()) {
      await prisma.eventUser.create({
        data: {
          eventId: event.id,
          userId: user.id,
        },
      });
    }

    for (const activity of activities.values()) {
      await prisma.eventActivity.create({
        data: {
          eventId: event.id,
          activityId: activity.id,
        },
      });
    }

    for (const sectionData of eventData.sections) {
      const section = await prisma.eventSection.create({
        data: {
          userId: admin.id,
          eventId: event.id,
          title: sectionData.title,
          description: sectionData.description,
        },
      });

      let order = 1;
      for (const itemTitle of sectionData.items) {
        await prisma.eventItem.create({
          data: {
            eventSectionId: section.id,
            title: itemTitle,
            description: `Point demo: ${itemTitle}`,
            order,
          },
        });
        order += 1;
      }
    }

    const pv = await prisma.pV.create({
      data: {
        nom: eventData.pv.nom,
        zone: eventData.pv.zone,
        comment: eventData.pv.comment,
        eventId: event.id,
        projectId: project.id,
      },
    });

    for (const user of users.values()) {
      await prisma.pVUser.create({
        data: {
          pvId: pv.id,
          userId: user.id,
          approved: user.id === admin.id,
          statut: user.id === admin.id ? 'present' : 'absent',
        },
      });
    }

    for (const objection of eventData.pv.objections ?? []) {
      await prisma.objectionList.create({
        data: {
          objection,
          pvId: pv.id,
          userId: admin.id,
        },
      });
    }
  }

  for (const reserveData of demoData.reserves) {
    const reserve = await prisma.reserve.create({
      data: {
        nom: reserveData.nom,
        projectId: project.id,
        userId: admin.id,
        declaration: reserveData.declaration,
        priority: reserveData.priority,
        status: reserveData.status,
        localisation: reserveData.localisation,
        aiConfidence: reserveData.aiConfidence,
        aiDefectLabel: reserveData.aiDefectLabel,
        images: [],
      },
    });

    for (const markerData of reserveData.markers ?? []) {
      await prisma.marker.create({
        data: {
          ...markerData,
          reserveId: reserve.id,
        },
      });
    }
  }

  const today = new Date();
  await prisma.journalChantier.create({
    data: {
      projectId: project.id,
      userId: admin.id,
      organizationId: organization.id,
      jour: today.getDate(),
      mois: today.getMonth() + 1,
      annee: today.getFullYear(),
      organismeType: demoData.organization.organismeType,
      ...demoData.journal,
    },
  });

  console.log('Demo PFE data inserted.');
  console.log(`Login: ${adminData.email}`);
  console.log(`Password: ${demoData.loginPassword}`);
}

main()
  .catch((error) => {
    console.error(error);
    process.exit(1);
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
