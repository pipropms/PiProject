import {
  BadRequestException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';

import { PrismaService } from 'src/prisma/prisma.service';
import { NotificationService } from 'src/notification/notification.service';

import { CreateReserveDto } from './dto/create-reserve.dto';
import { UpdateReserveDto } from './dto/update-reserve.dto';
import { CreateObjectionDto } from './dto/create-objection.dto';
import { AiReserveService } from './ai-reserve.service';

const aiDefectSolutions = {
  "Présence d'humidité": {
    steps: [
      "Identifier la source d'humidité.",
      'Nettoyer la surface touchée.',
      'Traiter avec un produit anti-humidité.',
      'Laisser sécher complètement.',
      'Appliquer une protection adaptée.',
    ],
    pdf: 'assets/humidite.pdf',
  },
  'Fissure importante': {
    steps: [
      'Sécuriser la zone.',
      'Mesurer la fissure.',
      'Vérifier si elle est structurelle.',
      'Appliquer une réparation adaptée.',
      'Contrôler après séchage.',
    ],
    pdf: 'assets/fissure_importante.pdf',
  },
  'Fissure légère': {
    steps: [
      'Nettoyer la fissure.',
      'Appliquer un enduit.',
      'Laisser sécher.',
      'Poncer la surface.',
      'Repeindre si nécessaire.',
    ],
    pdf: 'assets/fissure_legere.pdf',
  },
  'Aucun défaut': {
    steps: [
      'Aucun défaut détecté.',
      'Effectuer une vérification visuelle.',
      'Archiver la réserve.',
      'Continuer le suivi normal.',
    ],
    pdf: 'assets/aucun_defaut.pdf',
  },
  'Dégradation de surface': {
    steps: [
      'Retirer les parties abîmées.',
      'Nettoyer la surface.',
      'Appliquer un primaire.',
      'Réparer avec un enduit.',
      'Appliquer la finition.',
    ],
    pdf: 'assets/degradation_surface.pdf',
  },
  'Détérioration du béton': {
    steps: [
      'Retirer les parties friables.',
      'Nettoyer le béton.',
      'Traiter les armatures visibles.',
      'Appliquer un mortier de réparation.',
      'Protéger la surface.',
    ],
    pdf: 'assets/deterioration_beton_new.pdf',
  },
  'Trace ou tache': {
    steps: [
      "Identifier l'origine de la tache.",
      'Nettoyer avec un produit adapté.',
      'Rincer la surface.',
      'Vérifier la disparition complète.',
      'Appliquer une protection si nécessaire.',
    ],
    pdf: 'assets/trace_tache.pdf',
  },
};

@Injectable()
export class ReserveService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly notificationService: NotificationService,
    private readonly aiReserveService: AiReserveService,
  ) {}

  private getAiResolution(label?: string | null) {
    if (!label) {
      return { steps: [], pdf: null };
    }

    return aiDefectSolutions[label] ?? { steps: [], pdf: null };
  }

  async create(createReserveDto: CreateReserveDto) {
    const { markers, ...reserveData } = createReserveDto;
    const imageIds = (reserveData.images ?? [])
      .map((img) => img?.toString())
      .filter((img): img is string => Boolean(img));

    if (imageIds.length === 0) {
      throw new BadRequestException('At least one reserve image is required');
    }

    let aiResult: { label?: string; confidence?: number } | null = null;

    if (imageIds.length > 0) {
      const firstImageId = Number(imageIds[0]);

      if (!isNaN(firstImageId)) {
        const file = await this.prisma.prismaClient.file.findUnique({
          where: { id: firstImageId },
        });

        if (file?.path) {
          aiResult = await this.aiReserveService.predictImage(file.path);
        }
      }
    }

    return this.prisma.prismaClient.reserve.create({
      data: {
        nom: reserveData.nom,
        localisation: reserveData.localisation || null,
        projectId: reserveData.projectId,
        userId: reserveData.userId,
        declaration: reserveData.declaration,
        priority: reserveData.priority,
        status: 'En cours',
        images: imageIds,
        idFilePlan: reserveData.idFilePlan,

        aiDefectLabel: aiResult?.label ?? reserveData.aiDefectLabel ?? null,
        aiConfidence: aiResult?.confidence ?? reserveData.aiConfidence ?? null,

        markers: {
          create:
            markers?.map((marker) => ({
              pageNumber: marker.pageNumber,
              positionX: marker.positionX,
              positionY: marker.positionY,
            })) || [],
        },
      },
      include: {
        markers: true,
      },
    });
  }

  async findAll() {
    const reserves = await this.prisma.prismaClient.reserve.findMany({
      include: {
        markers: true,
        user: {
          select: {
            id: true,
            firstname: true,
            lastname: true,
            email: true,
            function: true,
            image: {
              select: {
                path: true,
              },
            },
          },
        },
        filePlan: {
          select: {
            id: true,
            path: true,
            name: true,
          },
        },
      },
    });

    console.log(
      '[Dashboard][reservesByPriority][raw Reserve]',
      reserves.map((reserve) => ({
        id: reserve.id,
        projectId: reserve.projectId,
        priority: reserve.priority,
      })),
    );

    return reserves ?? [];
  }

  async findByProject(projectId: number) {
    const reserves = await this.prisma.prismaClient.reserve.findMany({
      where: { projectId },
      include: {
        markers: true,
        user: {
          select: {
            id: true,
            firstname: true,
            lastname: true,
            email: true,
            function: true,
            image: {
              select: {
                path: true,
              },
            },
          },
        },
        filePlan: {
          select: {
            id: true,
            path: true,
            name: true,
          },
        },
      },
    });

    console.log(
      '[Dashboard][reservesByPriority][raw Reserve]',
      reserves.map((reserve) => ({
        id: reserve.id,
        projectId: reserve.projectId,
        priority: reserve.priority,
      })),
    );

    const reservesWithPaths = await Promise.all(
      reserves.map(async (reserve) => {
        const imageIds = reserve.images
          .map((id) => parseInt(id, 10))
          .filter((id) => !isNaN(id));

        const files = await this.prisma.prismaClient.file.findMany({
          where: {
            id: {
              in: imageIds,
            },
          },
          select: {
            id: true,
            path: true,
          },
        });

        const pathMap = new Map(
          files.map((file) => [file.id.toString(), file.path]),
        );

        return {
          ...reserve,
          images: reserve.images.map((id) => pathMap.get(id) || id),
        };
      }),
    );

    return reservesWithPaths ?? [];
  }

  async findOne(id: number) {
    const reserve = await this.prisma.prismaClient.reserve.findUnique({
      where: { id },
      include: {
        markers: true,
        filePlan: {
          select: {
            id: true,
            path: true,
            name: true,
          },
        },
        user: {
          select: {
            id: true,
            firstname: true,
            lastname: true,
            email: true,
            function: true,
          },
        },
      },
    });

    if (!reserve) return null;

    const imageIds = reserve.images
      .map((imageId) => parseInt(imageId, 10))
      .filter((imageId) => !isNaN(imageId));

    const files = await this.prisma.prismaClient.file.findMany({
      where: {
        id: {
          in: imageIds,
        },
      },
      select: {
        id: true,
        path: true,
      },
    });

    const pathMap = new Map(
      files.map((file) => [file.id.toString(), file.path]),
    );

    return {
      ...reserve,
      images: reserve.images.map((imageId) => pathMap.get(imageId) || imageId),
      aiResolution: this.getAiResolution(reserve.aiDefectLabel),
    };
  }

  async update(id: number, updateReserveDto: UpdateReserveDto) {
    const { markers, ...reserveData } = updateReserveDto;

    await this.prisma.prismaClient.marker.deleteMany({
      where: { reserveId: id },
    });

    return this.prisma.prismaClient.reserve.update({
      where: { id },
      data: {
        nom: reserveData.nom,
        localisation: reserveData.localisation || null,
        projectId: reserveData.projectId,
        userId: reserveData.userId,
        declaration: reserveData.declaration,
        priority: reserveData.priority,
        status: reserveData.status || undefined,
        images: reserveData.images?.map((img) => img.toString()),
        idFilePlan: reserveData.idFilePlan,

        aiDefectLabel: reserveData.aiDefectLabel,
        aiConfidence: reserveData.aiConfidence,

        markers: {
          create:
            markers?.map((marker) => ({
              pageNumber: marker.pageNumber,
              positionX: marker.positionX,
              positionY: marker.positionY,
            })) || [],
        },
      },
      include: {
        markers: true,
      },
    });
  }

  async remove(id: number) {
    await this.prisma.prismaClient.marker.deleteMany({
      where: { reserveId: id },
    });

    return this.prisma.prismaClient.reserve.delete({
      where: { id },
    });
  }

  async addObjection(createObjectionDto: CreateObjectionDto) {
    const { objection, userId, pvId } = createObjectionDto;

    const pv = await this.prisma.prismaClient.pV.findUnique({
      where: { id: pvId },
      include: {
        pvUsers: {
          include: {
            user: true,
          },
        },
      },
    });

    if (!pv) {
      throw new NotFoundException(`PV with ID ${pvId} not found`);
    }

    const user = await this.prisma.prismaClient.user.findUnique({
      where: { id: userId },
      select: {
        id: true,
        firstname: true,
        lastname: true,
      },
    });

    if (!user) {
      throw new NotFoundException(`User with ID ${userId} not found`);
    }

    const createdObjection =
      await this.prisma.prismaClient.objectionList.create({
        data: {
          objection,
          user: {
            connect: { id: userId },
          },
          pv: {
            connect: { id: pvId },
          },
        },
        include: {
          user: {
            select: {
              id: true,
              firstname: true,
              lastname: true,
              email: true,
            },
          },
          pv: {
            select: {
              id: true,
              nom: true,
            },
          },
        },
      });

    try {
      const userIds = pv.pvUsers.map((pvUser) => pvUser.user.id);
      const recipientUserIds = userIds.filter((id) => id !== userId);

      if (recipientUserIds.length > 0) {
        const notificationMessage = `${user.firstname} ${user.lastname} a ajouté une objection au PV "${pv.nom}": "${objection}"`;

        await this.notificationService.addNotifications(
          recipientUserIds,
          'objection',
          createdObjection.id,
          notificationMessage,
          'pending',
          true,
          'Nouvelle Objection',
        );
      }
    } catch (error) {
      console.error('Error sending notifications:', error);
    }

    return createdObjection;
  }

  async getObjectionsByPV(pvId: number) {
    return this.prisma.prismaClient.objectionList.findMany({
      where: { pvId },
      include: {
        user: {
          select: {
            id: true,
            firstname: true,
            lastname: true,
            email: true,
          },
        },
      },
      orderBy: {
        createdAt: 'desc',
      },
    });
  }

  async getDocumentsByProjectId(projectId: number) {
    const reserves = await this.prisma.prismaClient.reserve.findMany({
      where: { projectId },
      select: {
        id: true,
        nom: true,
        images: true,
        createdAt: true,
        projectId: true,
        user: {
          select: {
            id: true,
            firstname: true,
            lastname: true,
          },
        },
      },
    });

    const allImageIds = reserves
      .flatMap((reserve) => reserve.images.map((id) => parseInt(id, 10)))
      .filter((id) => !isNaN(id));

    const files = await this.prisma.prismaClient.file.findMany({
      where: {
        id: {
          in: allImageIds,
        },
      },
      select: {
        id: true,
        path: true,
        name: true,
        createdAt: true,
        updatedAt: true,
      },
    });

    const fileMap = new Map(files.map((file) => [file.id, file]));

    const galleryItems = [];

    reserves.forEach((reserve) => {
      reserve.images.forEach((imageId) => {
        const id = parseInt(imageId, 10);
        const file = fileMap.get(id);

        if (file) {
          galleryItems.push({
            id: file.id,
            path: file.path,
            name: file.name,
            createdAt: file.createdAt,
            updatedAt: file.updatedAt,
            reserve: {
              id: reserve.id,
              nom: reserve.nom,
              createdAt: reserve.createdAt,
              projectId: reserve.projectId,
              user: reserve.user,
            },
          });
        }
      });
    });

    return galleryItems.sort(
      (a, b) =>
        new Date(b.createdAt).getTime() - new Date(a.createdAt).getTime(),
    );
  }

  async getDocumentsByParentProjectId(parentProjectId: number) {
    const projects = await this.prisma.prismaClient.project.findMany({
      where: {
        OR: [{ id: parentProjectId }, { parentId: parentProjectId }],
      },
      select: {
        id: true,
      },
    });

    const projectIds = projects.map((project) => project.id);

    const reserves = await this.prisma.prismaClient.reserve.findMany({
      where: {
        projectId: {
          in: projectIds,
        },
      },
      select: {
        id: true,
        nom: true,
        images: true,
        createdAt: true,
        projectId: true,
        user: {
          select: {
            id: true,
            firstname: true,
            lastname: true,
          },
        },
      },
    });

    const allImageIds = reserves
      .flatMap((reserve) => reserve.images.map((id) => parseInt(id, 10)))
      .filter((id) => !isNaN(id));

    const files = await this.prisma.prismaClient.file.findMany({
      where: {
        id: {
          in: allImageIds,
        },
      },
      select: {
        id: true,
        path: true,
        name: true,
        createdAt: true,
        updatedAt: true,
      },
    });

    const fileMap = new Map(files.map((file) => [file.id, file]));

    const galleryItems = [];

    reserves.forEach((reserve) => {
      reserve.images.forEach((imageId) => {
        const id = parseInt(imageId, 10);
        const file = fileMap.get(id);

        if (file) {
          galleryItems.push({
            id: file.id,
            path: file.path,
            name: file.name,
            createdAt: file.createdAt,
            updatedAt: file.updatedAt,
            reserve: {
              id: reserve.id,
              nom: reserve.nom,
              createdAt: reserve.createdAt,
              projectId: reserve.projectId,
              user: reserve.user,
            },
          });
        }
      });
    });

    return galleryItems.sort(
      (a, b) =>
        new Date(b.createdAt).getTime() - new Date(a.createdAt).getTime(),
    );
  }
}
