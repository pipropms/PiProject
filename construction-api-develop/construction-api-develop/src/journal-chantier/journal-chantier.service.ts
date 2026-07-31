import {
  Injectable,
  NotFoundException,
  BadRequestException,
  HttpException,
  HttpStatus,
  Logger,
} from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { CreateJournalChantierDto } from './dto/create-journal-chantier.dto';
import {
  UpdateJournalChantierDto,
  UpdateStatusDto,
} from './dto/update-journal-chantier.dto';
import axios from 'axios';

const EDITABLE_FIELDS = [
  'accidents',
  'materiaux',
  'ressources',
  'approvisionnement',
  'travaux',
  'essaisControle',
  'experience',
  'observations',
  'listeAssistants',
  'listeEquipements',
  'travauxTerminesOuEnCours',
  'notesFluxTravail',
] as const;

type EditableField = (typeof EDITABLE_FIELDS)[number];

export type OrganismeType =
  | 'bureau_controle'
  | 'bureau_etude'
  | 'entreprise_execution';

export const ORG_ALLOWED_FIELDS: Record<OrganismeType, string[]> = {
  entreprise_execution: [
    'accidents',
    'ressources',
    'approvisionnement',
    'listeAssistants',
    'listeEquipements',
  ],
  bureau_etude: ['travauxTerminesOuEnCours', 'materiaux'],
  bureau_controle: ['notesFluxTravail', 'essaisControle'],
};

const FORBIDDEN_DTO_KEYS = [
  'meteo',
  'organismeType',
  'organizationId',
  'userId',
  'projectId',
  'jour',
  'mois',
  'annee',
  'sentAt',
  'status',
  'manualOverride',
  'overrideByUserId',
  'overrideAt',
  'overrideReason',
  'createdAt',
  'updatedAt',
  'reminderSentAt',
] as const;

export type JournalTechnicalStatus = 'ACTIVE' | 'LOCKED';

export const JOURNAL_LOCKED_MESSAGE =
  'Ce journal est verrouillé et ne peut plus être modifié.';

const JOURNAL_ADMIN_ONLY_MESSAGE = 'Accès réservé aux administrateurs.';
const ACTIVE_STATUS: JournalTechnicalStatus = 'ACTIVE';
const LOCKED_STATUS: JournalTechnicalStatus = 'LOCKED';
const TZ =
  process.env.APP_TIME_ZONE ?? process.env.APP_TIMEZONE ?? process.env.TZ ?? 'Africa/Tunis';

function normalizeJournalStatus(status?: string | null): JournalTechnicalStatus {
  const value = (status ?? '').trim().toUpperCase();

  return value === LOCKED_STATUS ? LOCKED_STATUS : ACTIVE_STATUS;
}

function isJournalLocked(status?: string | null): boolean {
  return normalizeJournalStatus(status) === LOCKED_STATUS;
}

function withJournalAccess<T extends { status?: any }>(journal: T) {
  const status = normalizeJournalStatus(journal.status);
  const isEditable = status === ACTIVE_STATUS;

  return {
    ...journal,
    status,
    isEditable,
    lockedReason: isEditable ? null : JOURNAL_LOCKED_MESSAGE,
  };
}

export function normalizeOrgType(input?: string): OrganismeType | null {
  if (!input) return null;

  const v = input.trim().toLowerCase();

  if (v === 'bureau_controle' || v === 'bureau de contrôle') {
    return 'bureau_controle';
  }

  if (v === 'bureau_etude' || v === "bureau d'étude") {
    return 'bureau_etude';
  }

  if (v === 'entreprise_execution' || v === "entreprise d'exécution") {
    return 'entreprise_execution';
  }

  return null;
}

async function getWeatherSummary(
  latitude?: number,
  longitude?: number,
): Promise<string> {
  if (!latitude || !longitude) return 'Météo non disponible';

  try {
      const url =
        `https://api.open-meteo.com/v1/forecast` +
        `?latitude=${latitude}&longitude=${longitude}` +
        `&current_weather=true&timezone=${encodeURIComponent(TZ)}`;

    const { data } = await axios.get(url, { timeout: 5000 });

    if (data?.current_weather) {
      const { temperature, weathercode, windspeed } = data.current_weather;
      return `Température: ${temperature}°C, Vent: ${windspeed} km/h, Code météo: ${weathercode}`;
    }

    return 'Météo non disponible';
  } catch {
    return 'Météo non disponible';
  }
}

function pickAllowed(
  dto: any,
  allowed: string[],
): Partial<Record<EditableField, any>> {
  const allowedSet = new Set(allowed);
  const out: Partial<Record<EditableField, any>> = {};

  for (const key of EDITABLE_FIELDS) {
    if (!allowedSet.has(key)) continue;
    if (dto?.[key] !== undefined) out[key] = dto[key];
  }

  return out;
}

function getNowTunis(): Date {
  return new Date(new Date().toLocaleString('en-US', { timeZone: TZ }));
}

function diffChanges(
  before: any,
  after: any,
  keys: string[],
): Record<string, { before: any; after: any }> {
  const changes: Record<string, { before: any; after: any }> = {};

  for (const key of keys) {
    if (before?.[key] !== after?.[key]) {
      changes[key] = {
        before: before?.[key] ?? null,
        after: after?.[key] ?? null,
      };
    }
  }

  return changes;
}

function extractUserId(user: any): number | null {
  return user?.id ?? user?.userId ?? user?.user?.id ?? null;
}

function extractOrganizationId(user: any): number | null {
  return (
    user?.organizationId ??
    user?.organization?.id ??
    user?.user?.organizationId ??
    null
  );
}

function extractOrgType(user: any): string | undefined {
  return (
    user?.organization?.organismeType ??
    user?.organismeType ??
    user?.user?.organization?.organismeType
  );
}

@Injectable()
export class JournalChantierService {
  private readonly logger = new Logger(JournalChantierService.name);

  constructor(private readonly prisma: PrismaService) {}

  private assertJournalEditable(journal: { status?: string | null }) {
    if (isJournalLocked(journal.status)) {
      throw new HttpException(JOURNAL_LOCKED_MESSAGE, HttpStatus.FORBIDDEN);
    }
  }

  private async requireAdmin(user: any): Promise<number> {
    const actorId = extractUserId(user);

    if (!actorId) {
      throw new HttpException(
        'Utilisateur non authentifié.',
        HttpStatus.UNAUTHORIZED,
      );
    }

    if (user?.isAdmin === true || user?.user?.isAdmin === true) {
      return Number(actorId);
    }

    const actor = await this.prisma.prismaClient.user.findUnique({
      where: { id: Number(actorId) },
      select: { isAdmin: true },
    });

    if (actor?.isAdmin === true) {
      return Number(actorId);
    }

    throw new HttpException(JOURNAL_ADMIN_ONLY_MESSAGE, HttpStatus.FORBIDDEN);
  }

  async getOrCreateToday(projectId: number, user: any) {
    const userId = extractUserId(user);

    if (!userId) {
      throw new HttpException(
        'Utilisateur non authentifié.',
        HttpStatus.UNAUTHORIZED,
      );
    }

    const organizationId = extractOrganizationId(user);

    if (!organizationId) {
      throw new HttpException(
        'organizationId manquant pour cet utilisateur.',
        HttpStatus.BAD_REQUEST,
      );
    }

    const organismeType = normalizeOrgType(extractOrgType(user));

    const now = getNowTunis();
    const jour = now.getDate();
    const mois = now.getMonth() + 1;
    const annee = now.getFullYear();

    try {
      let journal = await this.prisma.prismaClient.journalChantier.findFirst({
        where: {
          projectId,
          jour,
          mois,
          annee,
          organizationId,
        },
        include: {
          user: {
            select: {
              id: true,
              firstname: true,
              lastname: true,
            },
          },
          project: {
            select: {
              id: true,
              name: true,
            },
          },
        },
      });

      if (!journal) {
        const project = await this.prisma.prismaClient.project.findUnique({
          where: { id: projectId },
          select: {
            latitude: true,
            longitude: true,
          },
        });

        const meteo = await getWeatherSummary(
          project?.latitude ? Number(project.latitude) : undefined,
          project?.longitude ? Number(project.longitude) : undefined,
        );

        journal = await this.prisma.prismaClient.journalChantier.create({
          data: {
            projectId,
            userId,
            organizationId,
            jour,
            mois,
            annee,
            organismeType: organismeType ?? null,
            status: ACTIVE_STATUS,
            meteo,
          },
          include: {
            user: {
              select: {
                id: true,
                firstname: true,
                lastname: true,
              },
            },
            project: {
              select: {
                id: true,
                name: true,
              },
            },
          },
        });
      }

      const isEditable = !isJournalLocked(journal.status);

      return {
        ...journal,
        status: normalizeJournalStatus(journal.status),
        isEditable,
        lockedReason: isEditable ? null : JOURNAL_LOCKED_MESSAGE,
      };
    } catch (error) {
      this.logger.error('[getOrCreateToday] Error:', error);

      if (error instanceof HttpException) throw error;

      throw new HttpException(
        'Erreur lors de la récupération/création du journal.',
        HttpStatus.INTERNAL_SERVER_ERROR,
      );
    }
  }

  async create(projectId: number, dto: CreateJournalChantierDto, user: any) {
    const userId = extractUserId(user);

    if (!userId) {
      throw new BadRequestException('Utilisateur non authentifié.');
    }

    const organizationId = extractOrganizationId(user);

    if (!organizationId) {
      throw new BadRequestException(
        'organizationId manquant pour cet utilisateur.',
      );
    }

    const organismeType = normalizeOrgType(extractOrgType(user));

    try {
      const existing =
        await this.prisma.prismaClient.journalChantier.findFirst({
          where: {
            projectId,
            organizationId,
            jour: dto.jour,
            mois: dto.mois,
            annee: dto.annee,
          },
        });

      if (existing) {
        throw new BadRequestException(
          'Journal déjà existant pour ce jour et cette organisation.',
        );
      }

      const project = await this.prisma.prismaClient.project.findUnique({
        where: { id: projectId },
        select: {
          latitude: true,
          longitude: true,
        },
      });

      const meteo = await getWeatherSummary(
        project?.latitude ? Number(project.latitude) : dto.latitude,
        project?.longitude ? Number(project.longitude) : dto.longitude,
      );

      const journal = await this.prisma.prismaClient.journalChantier.create({
        data: {
          projectId,
          userId,
          organizationId,

          jour: dto.jour,
          mois: dto.mois,
          annee: dto.annee,

          organismeType: organismeType ?? null,
          status: ACTIVE_STATUS,
          meteo,

          accidents: dto.accidents ?? null,
          materiaux: dto.materiaux ?? null,
          essaisControle: dto.essaisControle ?? null,
          experience: dto.experience ?? null,
          observations: dto.observations ?? null,
          approvisionnement: dto.approvisionnement ?? null,
          ressources: dto.ressources ?? null,
          travaux: dto.travaux ?? null,

          listeAssistants: dto.listeAssistants ?? null,
          listeEquipements: dto.listeEquipements ?? null,
          travauxTerminesOuEnCours:
            dto.travauxTerminesOuEnCours ?? null,
          notesFluxTravail: dto.notesFluxTravail ?? null,
        },
        include: {
          user: {
            select: {
              id: true,
              firstname: true,
              lastname: true,
            },
          },
          project: {
            select: {
              id: true,
              name: true,
            },
          },
        },
      });

      this.logger.log(`[create] Journal created: id=${journal.id}`);

      return journal;
    } catch (error) {
      this.logger.error('[create] Error:', error);

      if (error instanceof BadRequestException) throw error;

      if (error?.code === 'P2002') {
        throw new BadRequestException(
          'Journal déjà existant pour ce jour et cette organisation.',
        );
      }

      throw new HttpException(
        'Erreur lors de la création du journal.',
        HttpStatus.INTERNAL_SERVER_ERROR,
      );
    }
  }

  async update(id: string, dto: UpdateJournalChantierDto, user: any) {
    const actorId = extractUserId(user);

    if (!actorId) {
      throw new HttpException(
        'Utilisateur non authentifié.',
        HttpStatus.UNAUTHORIZED,
      );
    }

    for (const key of FORBIDDEN_DTO_KEYS) {
      if ((dto as any)?.[key] !== undefined) {
        delete (dto as any)[key];
      }
    }

    try {
      const existingJournal =
        await this.prisma.prismaClient.journalChantier.findUnique({
          where: { id },
          include: { organization: true },
        });

      if (!existingJournal) {
        throw new NotFoundException(`Journal introuvable (ID: ${id}).`);
      }

      const actor = await this.prisma.prismaClient.user.findUnique({
        where: { id: actorId },
        include: { organization: true },
      });

      if (!actor) {
        throw new HttpException(
          'Utilisateur non trouvé.',
          HttpStatus.UNAUTHORIZED,
        );
      }

      if (
        existingJournal.organizationId &&
        actor.organizationId !== existingJournal.organizationId
      ) {
        throw new HttpException(
          `Vous ne pouvez pas modifier le journal d'une autre organisation.`,
          HttpStatus.FORBIDDEN,
        );
      }

      this.assertJournalEditable(existingJournal);

      const org = normalizeOrgType(actor.organization?.organismeType);
      const allowed = org ? ORG_ALLOWED_FIELDS[org] : [];
      const filtered = pickAllowed(dto, allowed);

      if (Object.keys(filtered).length === 0) {
        throw new HttpException(
          `Vous n'avez pas le droit de modifier ces champs.`,
          HttpStatus.FORBIDDEN,
        );
      }

      const updatedJournal =
        await this.prisma.prismaClient.journalChantier.update({
          where: { id },
          data: filtered,
        });

      const changes = diffChanges(
        existingJournal,
        updatedJournal,
        Object.keys(filtered),
      );

      if (Object.keys(changes).length > 0) {
        await this.prisma.prismaClient.journalHistory.create({
          data: {
            journalId: id,
            userId: actorId,
            action: 'UPDATE',
            changes,
          },
        });
      }

      return updatedJournal;
    } catch (error) {
      this.logger.error('[update] Error:', error);

      if (error instanceof HttpException || error instanceof NotFoundException) {
        throw error;
      }

      if (error?.code === 'P2025') {
        throw new NotFoundException(`Journal introuvable (ID: ${id}).`);
      }

      throw new HttpException(
        'Erreur lors de la mise à jour du journal.',
        HttpStatus.INTERNAL_SERVER_ERROR,
      );
    }
  }

  async adminCreate(projectId: number, dto: CreateJournalChantierDto, user: any) {
    const actorId = extractUserId(user) ?? (dto as any).userId;

    if (!actorId) {
      throw new BadRequestException('Utilisateur admin non authentifiÃ©.');
    }

    const project = await this.prisma.prismaClient.project.findUnique({
      where: { id: projectId },
      select: { latitude: true, longitude: true },
    });

    if (!project) {
      throw new NotFoundException(`Project with id "${projectId}" not found`);
    }

    const meteo = await getWeatherSummary(
      project.latitude ? Number(project.latitude) : dto.latitude,
      project.longitude ? Number(project.longitude) : dto.longitude,
    );

    return this.prisma.prismaClient.journalChantier.create({
      data: {
        projectId,
        userId: Number(actorId),
        organizationId: dto.organizationId ?? null,
        jour: dto.jour,
        mois: dto.mois,
        annee: dto.annee,
        organismeType: dto.organismeType ?? null,
        status: ACTIVE_STATUS,
        meteo,
        accidents: dto.accidents ?? null,
        materiaux: dto.materiaux ?? null,
        essaisControle: dto.essaisControle ?? null,
        experience: dto.experience ?? null,
        observations: dto.observations ?? null,
        approvisionnement: dto.approvisionnement ?? null,
        ressources: dto.ressources ?? null,
        travaux: dto.travaux ?? null,
        listeAssistants: dto.listeAssistants ?? null,
        listeEquipements: dto.listeEquipements ?? null,
        travauxTerminesOuEnCours: dto.travauxTerminesOuEnCours ?? null,
        notesFluxTravail: dto.notesFluxTravail ?? null,
      },
    });
  }

  async adminUpdate(id: string, dto: UpdateJournalChantierDto, user: any) {
    const actorId = extractUserId(user);

    const existingJournal =
      await this.prisma.prismaClient.journalChantier.findUnique({
        where: { id },
      });

    if (!existingJournal) {
      throw new NotFoundException(`Journal introuvable (ID: ${id}).`);
    }

    this.assertJournalEditable(existingJournal);

    const data: any = {};
    for (const key of EDITABLE_FIELDS) {
      if ((dto as any)?.[key] !== undefined) data[key] = (dto as any)[key];
    }

    const updatedJournal = await this.prisma.prismaClient.journalChantier.update({
      where: { id },
      data,
    });

    const changes = diffChanges(existingJournal, updatedJournal, Object.keys(data));

    if (actorId && Object.keys(changes).length > 0) {
      await this.prisma.prismaClient.journalHistory.create({
        data: {
          journalId: id,
          userId: actorId,
          action: 'ADMIN_UPDATE',
          changes,
        },
      });
    }

    return updatedJournal;
  }

  async adminRemove(id: string, user: any) {
    const existingJournal =
      await this.prisma.prismaClient.journalChantier.findUnique({
        where: { id },
      });

    if (!existingJournal) {
      throw new NotFoundException(`Journal introuvable (ID: ${id}).`);
    }

    await this.prisma.prismaClient.journalHistory.deleteMany({
      where: { journalId: id },
    });
    await this.prisma.prismaClient.journalChantier.delete({ where: { id } });
    return id;
  }

  async remove(id: string, user: any) {
    const actorId = extractUserId(user);

    if (!actorId) {
      throw new HttpException(
        'Utilisateur non authentifié.',
        HttpStatus.UNAUTHORIZED,
      );
    }

    const existingJournal =
      await this.prisma.prismaClient.journalChantier.findUnique({
        where: { id },
      });

    if (!existingJournal) {
      throw new NotFoundException(`Journal introuvable (ID: ${id}).`);
    }

    const actor = await this.prisma.prismaClient.user.findUnique({
      where: { id: Number(actorId) },
      select: { organizationId: true },
    });

    if (
      existingJournal.organizationId &&
      actor?.organizationId !== existingJournal.organizationId
    ) {
      throw new HttpException(
        `Vous ne pouvez pas supprimer le journal d'une autre organisation.`,
        HttpStatus.FORBIDDEN,
      );
    }

    this.assertJournalEditable(existingJournal);

    await this.prisma.prismaClient.journalHistory.deleteMany({
      where: { journalId: id },
    });
    await this.prisma.prismaClient.journalChantier.delete({ where: { id } });
    return id;
  }

  async findAll() {
    try {
      const journals = await this.prisma.prismaClient.journalChantier.findMany({
        orderBy: [{ annee: 'desc' }, { mois: 'desc' }, { jour: 'desc' }],
      });

      this.logger.log(
        `[Dashboard][journalsByMonth][raw JournalChantier] ${JSON.stringify(
          journals.map((journal) => ({
            id: journal.id,
            projectId: journal.projectId,
            mois: journal.mois,
            annee: journal.annee,
            jour: journal.jour,
          })),
        )}`,
      );

      return (journals ?? []).map(withJournalAccess);
    } catch (error) {
      this.logger.error('[findAll] Error:', error);

      throw new HttpException(
        'Erreur lors de la recuperation des journaux.',
        HttpStatus.INTERNAL_SERVER_ERROR,
      );
    }
  }

  async findAllByProject(projectId: number) {
    try {
      const journals = await this.prisma.prismaClient.journalChantier.findMany({
        where: { projectId },
        orderBy: [{ annee: 'desc' }, { mois: 'desc' }, { jour: 'desc' }],
      });

      this.logger.log(
        `[Dashboard][journalsByMonth][raw JournalChantier] ${JSON.stringify(
          journals.map((journal) => ({
            id: journal.id,
            projectId: journal.projectId,
            mois: journal.mois,
            annee: journal.annee,
            jour: journal.jour,
          })),
        )}`,
      );

      return (journals ?? []).map(withJournalAccess);
    } catch (error) {
      this.logger.error('[findAllByProject] Error:', error);

      throw new HttpException(
        'Erreur lors de la récupération des journaux.',
        HttpStatus.INTERNAL_SERVER_ERROR,
      );
    }
  }

  async updateStatus(
    id: string,
    dto: UpdateStatusDto,
    adminUserId?: number,
  ) {
    const journal =
      await this.prisma.prismaClient.journalChantier.findUnique({
        where: { id },
      });

    if (!journal) {
      throw new NotFoundException(`Journal with id "${id}" not found`);
    }

    if (journal.status === dto.status) {
      return journal;
    }

    const updated = await this.prisma.prismaClient.journalChantier.update({
      where: { id },
      data: { status: dto.status },
    });

    await this.prisma.prismaClient.journalHistory.create({
      data: {
        journalId: id,
        userId: adminUserId ?? journal.userId,
        action: `STATUS_${dto.status}`,
        changes: {
          from: journal.status,
          to: dto.status,
        },
      },
    });

    return updated;
  }

  async lockJournal(id: string, adminUserId: number) {
    const journal =
      await this.prisma.prismaClient.journalChantier.findUnique({
        where: { id },
      });

    if (!journal) {
      throw new NotFoundException(`Journal with id "${id}" not found`);
    }

    if (journal.status === 'LOCKED') {
      return journal;
    }

    const updated = await this.prisma.prismaClient.journalChantier.update({
      where: { id },
      data: { status: 'LOCKED' },
    });

    await this.prisma.prismaClient.journalHistory.create({
      data: {
        journalId: id,
        userId: adminUserId,
        action: 'LOCKED_BY_ADMIN',
        changes: {
          from: journal.status,
          to: 'LOCKED',
        },
      },
    });

    return updated;
  }

  async unlockJournal(id: string, adminUserId: number) {
    const journal =
      await this.prisma.prismaClient.journalChantier.findUnique({
        where: { id },
      });

    if (!journal) {
      throw new NotFoundException(`Journal with id "${id}" not found`);
    }

    if (journal.status !== LOCKED_STATUS) {
      return journal;
    }

    const updated = await this.prisma.prismaClient.journalChantier.update({
      where: { id },
      data: { status: ACTIVE_STATUS },
    });

    await this.prisma.prismaClient.journalHistory.create({
      data: {
        journalId: id,
        userId: adminUserId,
        action: 'ACTIVE_BY_ADMIN',
        changes: {
          from: journal.status,
          to: ACTIVE_STATUS,
        },
      },
    });

    return updated;
  }
}
