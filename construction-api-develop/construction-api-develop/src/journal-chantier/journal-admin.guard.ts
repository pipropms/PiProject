import {
  CanActivate,
  ExecutionContext,
  ForbiddenException,
  Injectable,
  UnauthorizedException,
} from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';

@Injectable()
export class JournalAdminGuard implements CanActivate {
  constructor(private readonly prisma: PrismaService) {}

  async canActivate(context: ExecutionContext): Promise<boolean> {
    const request = context.switchToHttp().getRequest();
    const user = request.user;
    const userId = user?.id ?? user?.userId ?? user?.user?.id;

    if (!userId) {
      throw new UnauthorizedException('Utilisateur non authentifié.');
    }

    if (user?.isAdmin === true || user?.user?.isAdmin === true) {
      return true;
    }

    const dbUser = await this.prisma.prismaClient.user.findUnique({
      where: { id: Number(userId) },
      select: { isAdmin: true },
    });

    if (dbUser?.isAdmin === true) {
      return true;
    }

    throw new ForbiddenException('Accès réservé aux administrateurs.');
  }
}
