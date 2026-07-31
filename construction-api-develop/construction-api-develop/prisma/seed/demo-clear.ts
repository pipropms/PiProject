import { PrismaClient } from '@prisma/client';
import * as fs from 'fs';
import * as path from 'path';

const prisma = new PrismaClient();
const demoDataPath = path.resolve(__dirname, '../demo-data/pfe-demo.json');
const demoData = JSON.parse(fs.readFileSync(demoDataPath, 'utf8'));

export async function clearDemoData(log = true) {
  const tag = demoData.tag;
  const userEmails = demoData.users.map((user: any) => user.email);

  const projects = await prisma.project.findMany({
    where: {
      OR: [
        { name: { contains: 'PFE Demo' } },
        { description: { contains: tag } },
      ],
    },
    select: { id: true },
  });
  const projectIds = projects.map((project) => project.id);

  const users = await prisma.user.findMany({
    where: { email: { in: userEmails } },
    select: { id: true },
  });
  const userIds = users.map((user) => user.id);

  const organizations = await prisma.organization.findMany({
    where: {
      OR: [
        { name: { contains: 'PFE Demo' } },
        { description: { contains: tag } },
      ],
    },
    select: { id: true },
  });
  const organizationIds = organizations.map((organization) => organization.id);

  const companies = await prisma.company.findMany({
    where: { name: { contains: 'PFE Demo' } },
    select: { id: true },
  });
  const companyIds = companies.map((company) => company.id);

  if (projectIds.length) {
    const events = await prisma.event.findMany({
      where: { projectId: { in: projectIds } },
      select: { id: true },
    });
    const eventIds = events.map((event) => event.id);

    const pvComments = await prisma.pVComment.findMany({
      where: { projectId: { in: projectIds } },
      select: { id: true },
    });
    const pvCommentIds = pvComments.map((pvComment) => pvComment.id);

    const pvs = await prisma.pV.findMany({
      where: { projectId: { in: projectIds } },
      select: { id: true },
    });
    const pvIds = pvs.map((pv) => pv.id);

    const reserves = await prisma.reserve.findMany({
      where: { projectId: { in: projectIds } },
      select: { id: true },
    });
    const reserveIds = reserves.map((reserve) => reserve.id);

    const activities = await prisma.activity.findMany({
      where: { projectId: { in: projectIds } },
      select: { id: true },
    });
    const activityIds = activities.map((activity) => activity.id);

    const lots = await prisma.lot.findMany({
      where: { projectId: { in: projectIds } },
      select: { id: true },
    });
    const lotIds = lots.map((lot) => lot.id);

    const taskControls = await prisma.taskControl.findMany({
      where: { task: { lotId: { in: lotIds } } },
      select: { id: true },
    });
    const taskControlIds = taskControls.map((control) => control.id);

    const folders = await prisma.folder.findMany({
      where: { projectId: { in: projectIds } },
      select: { id: true },
    });
    const folderIds = folders.map((folder) => folder.id);

    await prisma.marker.deleteMany({ where: { reserveId: { in: reserveIds } } });
    await prisma.reserve.deleteMany({ where: { id: { in: reserveIds } } });
    await prisma.objectionList.deleteMany({ where: { pvId: { in: pvIds } } });
    await prisma.pVUser.deleteMany({ where: { pvId: { in: pvIds } } });
    await prisma.pV.deleteMany({ where: { id: { in: pvIds } } });
    await prisma.comment.deleteMany({ where: { pvCommentId: { in: pvCommentIds } } });
    await prisma.pVCommentUser.deleteMany({ where: { pvId: { in: pvCommentIds } } });
    await prisma.pVComment.deleteMany({ where: { id: { in: pvCommentIds } } });
    await prisma.eventActivity.deleteMany({ where: { eventId: { in: eventIds } } });
    await prisma.eventUser.deleteMany({ where: { eventId: { in: eventIds } } });
    await prisma.eventItem.deleteMany({ where: { eventSection: { eventId: { in: eventIds } } } });
    await prisma.eventSectionFile.deleteMany({ where: { eventSection: { eventId: { in: eventIds } } } });
    await prisma.eventSection.deleteMany({ where: { eventId: { in: eventIds } } });
    await prisma.event.deleteMany({ where: { id: { in: eventIds } } });
    await prisma.activityTaskControlStatus.deleteMany({
      where: {
        OR: [
          { activityId: { in: activityIds } },
          { taskControlId: { in: taskControlIds } },
        ],
      },
    });
    await prisma.activityUser.deleteMany({ where: { activityId: { in: activityIds } } });
    await prisma.activity.deleteMany({ where: { id: { in: activityIds } } });
    await prisma.taskControl.deleteMany({ where: { id: { in: taskControlIds } } });
    await prisma.task.deleteMany({ where: { lotId: { in: lotIds } } });
    await prisma.projectLot.deleteMany({ where: { projectId: { in: projectIds } } });
    await prisma.lot.deleteMany({ where: { id: { in: lotIds } } });
    await prisma.file.deleteMany({ where: { folderId: { in: folderIds } } });
    await prisma.folder.deleteMany({ where: { id: { in: folderIds } } });
    await prisma.zone.deleteMany({ where: { projectId: { in: projectIds } } });
    await prisma.journalChantier.deleteMany({ where: { projectId: { in: projectIds } } });
    await prisma.planning.deleteMany({ where: { projectId: { in: projectIds } } });
    await prisma.subscriptionCode.deleteMany({ where: { projectId: { in: projectIds } } });
    await prisma.subscriptionUser.deleteMany({ where: { subscription: { projectId: { in: projectIds } } } });
    await prisma.paymentHistory.deleteMany({ where: { subscription: { projectId: { in: projectIds } } } });
    await prisma.subscription.deleteMany({ where: { projectId: { in: projectIds } } });
    await prisma.userProjectPermission.deleteMany({ where: { projectId: { in: projectIds } } });
    await prisma.userProject.deleteMany({ where: { projectId: { in: projectIds } } });
    await prisma.project.deleteMany({ where: { id: { in: projectIds } } });
  }

  await prisma.userPermission.deleteMany({ where: { userId: { in: userIds } } });
  await prisma.userCompany.deleteMany({ where: { userId: { in: userIds } } });
  await prisma.companyOrganization.deleteMany({
    where: {
      OR: [
        { companyId: { in: companyIds } },
        { organizationId: { in: organizationIds } },
      ],
    },
  });
  await prisma.subscriptionUser.deleteMany({ where: { userId: { in: userIds } } });
  await prisma.notification.deleteMany({ where: { userId: { in: userIds } } });
  await prisma.user.deleteMany({ where: { id: { in: userIds } } });
  await prisma.company.deleteMany({ where: { id: { in: companyIds } } });
  await prisma.organization.deleteMany({ where: { id: { in: organizationIds } } });

  if (log) {
    console.log(`Demo data removed: ${projectIds.length} project(s), ${userIds.length} user(s).`);
  }
}

if (require.main === module) {
  clearDemoData()
    .catch((error) => {
      console.error(error);
      process.exit(1);
    })
    .finally(async () => {
      await prisma.$disconnect();
    });
}
