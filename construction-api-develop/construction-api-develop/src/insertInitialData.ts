import { PrismaClient } from '@prisma/client';
import * as fs from 'fs';
import * as dotenv from 'dotenv';
import { MailService } from './mail/mail.service';

dotenv.config();

const prisma = new PrismaClient();
const mailService = new MailService();

interface TaskControlJsonItem {
  name?: string;
  description?: string;
  referencePath?: string;
}

interface TaskJsonItem {
  task?: {
    name?: string;
    description?: string;
    taskControls?: TaskControlJsonItem[];
  };
}

interface ProjectJsonItem {
  id?: number;
  name?: string;
  description?: string;
  startDate?: string;
  endDate?: string;
  budget?: number | string;
  address?: string;
  latitude?: number | string;
  longitude?: number | string;
  isActive?: boolean;
  createdAt?: string;
  userId?: number | string;
  role?: string;
  status?: string;
}

interface OrganisationJsonItem {
  organisation?: {
    name?: string;
    description?: string;
    organismeType?: string;
  };
}

interface LotJsonItem {
  name?: string;
  description?: string;
}

interface LotsJsonFile {
  lots: LotJsonItem[];
}

function readJsonFile<T>(filePath: string): T {
  const fileContent = fs.readFileSync(filePath, 'utf-8');
  return JSON.parse(fileContent) as T;
}

function toDate(value?: string): Date | null {
  if (!value || value.trim() === '') return null;
  const date = new Date(value);
  return isNaN(date.getTime()) ? null : date;
}

function toNumber(value?: number | string): number | null {
  if (value === undefined || value === null || value === '') return null;
  const parsed = Number(value);
  return Number.isNaN(parsed) ? null : parsed;
}

const EXISTING_PROJECT_IDS = [1, 2, 4];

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

function normalizeName(value?: string | null): string {
  return (value ?? '')
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .replace(/[œŒ]/g, 'oe')
    .toLowerCase()
    .trim();
}

function getLotKeyForTask(taskName: string): string | null {
  const normalizedTaskName = normalizeName(taskName);

  for (const [lotKey, taskNames] of Object.entries(TASKS_BY_LOT_KEY)) {
    const found = taskNames.some(
      (name) => normalizeName(name) === normalizedTaskName,
    );

    if (found) return lotKey;
  }

  return null;
}

function getLotKeyForLotName(lotName?: string | null): string | null {
  const normalizedLotName = normalizeName(lotName);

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

export async function insertInitialData(): Promise<void> {
  try {
    const organisationsJson = readJsonFile<OrganisationJsonItem[]>(
      './assets/organisations.json',
    );

    const lotsFile = readJsonFile<LotsJsonFile>('./assets/lots.json');
    const tasksJson = readJsonFile<TaskJsonItem[]>('./assets/tasks.json');
    const projectsJson = readJsonFile<ProjectJsonItem[]>(
      './assets/projects.json',
    );

    // await insertOrganizations(organisationsJson);

    //await insertLots(lotsFile.lots);
    //await insertProjects(projectsJson);
    //await linkProjectsToLots();
    //await insertTasks(tasksJson);

    console.log('🎉 Insertion initiale terminée avec succès !');
  } catch (error) {
    console.error(
      `❌ Erreur lors de l'insertion des données : ${(error as Error).message}`,
    );
  } finally {
    await prisma.$disconnect();
  }
}

async function insertOrganizations(
  organisations: OrganisationJsonItem[],
): Promise<void> {
  console.log("🏗️ Début de l'insertion des organisations...");

  for (const item of organisations) {
    const org = item.organisation;

    if (!org?.name || org.name.trim() === '') {
      console.log('⚠️ Organisation ignorée : nom manquant.');
      continue;
    }

    const existing = await prisma.organization.findFirst({
      where: { name: org.name },
    });

    if (existing) {
      const organisation = await prisma.organization.update({
        where: { id: existing.id },
        data: {
          description: org.description ?? null,
          organismeType: org.organismeType ?? null,
        },
      });

      console.log(
        `🔄 Organisation mise à jour : ${organisation.name} [${organisation.organismeType}]`,
      );
    } else {
      const organisation = await prisma.organization.create({
        data: {
          name: org.name,
          description: org.description ?? null,
          organismeType: org.organismeType ?? null,
        },
      });

      console.log(
        `✅ Organisation créée : ${organisation.name} [${organisation.organismeType}]`,
      );
    }
  }

  console.log('🎉 Toutes les organisations ont été insérées avec succès !\n');
}

async function insertLots(lots: LotJsonItem[]): Promise<void> {
  console.log("🏗️ Début de l'insertion des lots...");

  for (const item of lots) {
    if (!item?.name || item.name.trim() === '') {
      console.log('⚠️ Lot ignoré : nom manquant.');
      continue;
    }

    const existing = await prisma.lot.findFirst({
      where: { name: item.name },
    });

    if (existing) {
      const updated = await prisma.lot.update({
        where: { id: existing.id },
        data: {
          description: item.description ?? null,
        },
      });

      console.log(`🔄 Lot mis à jour : ${updated.name}`);
    } else {
      const created = await prisma.lot.create({
        data: {
          name: item.name,
          description: item.description ?? null,
        },
      });

      console.log(`✅ Lot créé : ${created.name}`);
    }
  }

  console.log('🎉 Tous les lots ont été insérés avec succès !\n');
}

async function insertTasks(tasks: TaskJsonItem[]): Promise<void> {
  console.log('📋 Début de l’insertion des tâches...');

  const existingLots = await prisma.lot.findMany({
    select: {
      id: true,
      name: true,
    },
  });

  const existingLotIds = existingLots.map((lot) => lot.id);
  const lotIdByKey = new Map<string, number>();

  for (const lot of existingLots) {
    const lotKey = getLotKeyForLotName(lot.name);
    if (lotKey && !lotIdByKey.has(lotKey)) {
      lotIdByKey.set(lotKey, lot.id);
    }
  }

  console.log(`📦 Lots disponibles : ${existingLotIds.join(', ')}`);

  for (const taskJson of tasks) {
    const taskData = taskJson.task;

    if (!taskData?.name || taskData.name.trim() === '') {
      console.log('⚠️ Tâche ignorée : nom manquant.');
      continue;
    }

    const mappedLotKey = getLotKeyForTask(taskData.name);
    const mappedLotId = mappedLotKey ? lotIdByKey.get(mappedLotKey) : null;
    const validLotId =
      mappedLotId && existingLotIds.includes(mappedLotId) ? mappedLotId : null;

    const task = await prisma.task.upsert({
      where: {
        name: taskData.name,
      },
      update: {
        description: taskData.description ?? null,
        lotId: validLotId,
      },
      create: {
        name: taskData.name,
        description: taskData.description ?? null,
        lotId: validLotId,
      },
    });

    console.log(
      `✅ Tâche traitée : ${task.name} → lotId=${validLotId ?? 'aucun'}`,
    );

    const taskControls = taskData.taskControls;

    if (taskControls && taskControls.length > 0) {
      await insertTaskControls(task.id, taskControls);
    } else {
      console.log(
        `⚠️ Aucun contrôle de tâche trouvé pour la tâche : ${task.name}`,
      );
    }
  }

  console.log('🎉 Toutes les tâches ont été insérées avec succès !\n');
}

async function insertTaskControls(
  taskId: number,
  controls: TaskControlJsonItem[],
): Promise<void> {
  for (const control of controls) {
    if (!control.name || control.name.trim() === '') {
      continue;
    }

    await prisma.taskControl.upsert({
      where: {
        name_taskId: {
          name: control.name,
          taskId,
        },
      },
      update: {
        description: control.description ?? null,
        referencePath: control.referencePath ?? null,
      },
      create: {
        name: control.name,
        description: control.description ?? null,
        referencePath: control.referencePath ?? null,
        taskId,
      },
    });
  }
}

async function insertProjects(projects: ProjectJsonItem[]): Promise<void> {
  console.log('🏢 Début de l’insertion des projets...');

  for (const item of projects) {
    if (!item?.name || item.name.trim() === '') {
      console.log('⚠️ Projet ignoré : nom manquant.');
      continue;
    }

    const startDate = toDate(item.startDate);
    const endDate = toDate(item.endDate);
    const budget = toNumber(item.budget);
    const userId = toNumber(item.userId);
    const role = item.role?.trim() || 'OWNER';
    const status = item.status?.trim() || 'ACTIVE';

    try {
      await prisma.$transaction(async (tx) => {
        const existingProject = await tx.project.findFirst({
          where: {
            name: item.name,
          },
        });

        let project;

        if (existingProject) {
          project = await tx.project.update({
            where: {
              id: existingProject.id,
            },
            data: {
              description: item.description ?? null,
              startDate,
              endDate,
              budget,
              isActive: item.isActive ?? true,
            },
          });

          console.log(`🔄 Projet mis à jour : ${project.name}`);
        } else {
          project = await tx.project.create({
            data: {
              name: item.name,
              description: item.description ?? null,
              startDate,
              endDate,
              budget,
              isActive: item.isActive ?? true,
            },
          });

          console.log(`✅ Projet créé : ${project.name}`);
        }

        if (userId === null) {
          return;
        }

        const userExists = await tx.user.findUnique({
          where: { id: userId },
          select: { id: true },
        });

        if (!userExists) {
          return;
        }

        await tx.userProject.upsert({
          where: {
            userId_projectId_role: {
              userId,
              projectId: project.id,
              role,
            },
          },
          update: {
            status,
          },
          create: {
            userId,
            projectId: project.id,
            role,
            status,
          },
        });
      });
    } catch (error) {
      console.error(
        `❌ Erreur lors du traitement du projet "${item.name}" :`,
        error,
      );
    }
  }

  console.log('🎉 Tous les projets ont été traités avec succès !\n');
}

async function linkProjectsToLots(): Promise<void> {
  console.log('🔗 Début du lien projets → lots...');

  const lots = await prisma.lot.findMany({
    select: {
      id: true,
    },
  });

  const lotIds = lots.map((lot) => lot.id);

  if (lotIds.length === 0) {
    console.log('⚠️ Aucun lot trouvé, liaison ignorée.');
    return;
  }

  console.log(
    `📦 ${EXISTING_PROJECT_IDS.length} projets × ${lotIds.length} lots = ${
      EXISTING_PROJECT_IDS.length * lotIds.length
    } liens à créer\n`,
  );

  const data = EXISTING_PROJECT_IDS.flatMap((projectId) =>
    lotIds.map((lotId) => ({
      projectId,
      lotId,
    })),
  );

  const result = await prisma.projectLot.createMany({
    data,
    skipDuplicates: true,
  });

  console.log(`✅ ${result.count} liens créés avec succès !`);
  console.log('🎉 Lien projets → lots terminé !\n');
}

async function sendSuccessEmail(): Promise<void> {
  const recipient = process.env.ERROR_EMAIL;

  if (!recipient) {
    console.warn("⚠️ ERROR_EMAIL n'est pas défini dans le fichier .env");
    return;
  }

  const emailHtml = `
  <html>
    <body>
      <div style="max-width: 600px; margin: 0 auto; padding: 20px; background-color: #eaf3f8; border-radius: 8px;">
        <h2 style="color: #4CAF50;">Insertion des données réussie</h2>
        <p>Toutes les tâches et les contrôles de tâches ont été insérés avec succès dans la base de données.</p>
      </div>
    </body>
  </html>
  `;

  try {
    await mailService.sendEmail(
      recipient,
      'Insertion des données réussie',
      emailHtml,
    );

    console.log('Email de succès envoyé avec succès.');
  } catch (error) {
    console.error("Échec de l'envoi de l'email de succès :", error);
  }
}

async function sendErrorEmail(): Promise<void> {
  const recipient = process.env.ERROR_EMAIL;

  if (!recipient) {
    console.warn("⚠️ ERROR_EMAIL n'est pas défini dans le fichier .env");
    return;
  }

  const emailHtml = `
  <html>
    <body>
      <div style="max-width: 600px; margin: 0 auto; padding: 20px; background-color: #f4f4f4; border-radius: 8px;">
        <h2 style="color: #d9534f;">Notification de Problème Backend</h2>
        <p>Nous avons détecté un problème lors de l'insertion des données dans le système backend.</p>
        <p>Merci pour votre patience.</p>
      </div>
    </body>
  </html>
  `;

  try {
    await mailService.sendEmail(
      recipient,
      'Notification de Problème Backend',
      emailHtml,
    );

    console.log("Email d'erreur envoyé avec succès.");
  } catch (error) {
    console.error("Échec de l'envoi de l'email d'erreur :", error);
  }
}
