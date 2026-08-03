import {
  CanActivate,
  ExecutionContext,
  ForbiddenException,
  Injectable,
  UnauthorizedException,
} from '@nestjs/common';
import { Request } from 'express';
import * as jwt from 'jsonwebtoken';
import { PrismaService } from '../prisma/prisma.service';

export const SUBSCRIPTION_EXPIRED_MESSAGE = 'Votre abonnement a expiré.';

type AuthenticatedRequest = Request & {
  user?: any;
  userId?: number | string;
};

@Injectable()
export class SubscriptionGuard implements CanActivate {
  constructor(private readonly prisma: PrismaService) {}

  async canActivate(context: ExecutionContext): Promise<boolean> {
    const request = context.switchToHttp().getRequest<AuthenticatedRequest>();

    if (this.isRouteAllowedWithoutActiveSubscription(request)) {
      return true;
    }

    const isPaymentStatusRoute = this.isPaymentStatusRoute(request);
    const userId = this.resolveUserId(request);
    if (!userId) {
      if (isPaymentStatusRoute) {
        throw new UnauthorizedException();
      }

      throw new ForbiddenException(SUBSCRIPTION_EXPIRED_MESSAGE);
    }

    if (isPaymentStatusRoute) {
      return true;
    }

    const hasActiveSubscription =
      await this.hasActiveSubscriptionForUser(userId);

    if (hasActiveSubscription) {
      return true;
    }

    throw new ForbiddenException(SUBSCRIPTION_EXPIRED_MESSAGE);
  }

  private async hasActiveSubscriptionForUser(userId: number): Promise<boolean> {
    const now = new Date();
    const subscriptions = await this.prisma.prismaClient.subscription.findMany({
      where: {
        OR: [
          { subscriptionUsers: { some: { userId } } },
          { userIds: { has: userId } },
          {
            company: {
              userCompanies: {
                some: {
                  userId,
                  status: 'active',
                },
              },
            },
          },
          {
            project: {
              userProjects: {
                some: {
                  userId,
                },
              },
            },
          },
        ],
      },
      select: {
        status: true,
        currentPeriodEnd: true,
        project: {
          select: {
            endDate: true,
          },
        },
      },
    });

    return subscriptions.some((subscription) =>
      this.isActiveSubscription(subscription, now),
    );
  }

  private isActiveSubscription(
    subscription: {
      status?: string | null;
      currentPeriodEnd?: Date | null;
      project?: {
        endDate?: Date | null;
      } | null;
    },
    now: Date,
  ): boolean {
    const status = (subscription.status ?? '').trim().toLowerCase();
    const endDate = subscription.currentPeriodEnd ?? subscription.project?.endDate;

    return status === 'active' && !!endDate && endDate.getTime() > now.getTime();
  }

  private resolveUserId(request: AuthenticatedRequest): number | null {
    const existingUserId =
      request.user?.userId ?? request.user?.id ?? request.userId;
    const parsedExistingUserId = this.toPositiveNumber(existingUserId);

    if (parsedExistingUserId) {
      return parsedExistingUserId;
    }

    const authorizationHeader = request.headers.authorization;
    if (!authorizationHeader?.startsWith('Bearer ')) {
      return null;
    }

    const token = authorizationHeader.replace('Bearer ', '').trim();

    try {
      const decoded = jwt.verify(token, process.env.JWT_TOKEN) as any;
      return this.toPositiveNumber(
        decoded?.userId ?? decoded?.sub ?? decoded?.id,
      );
    } catch (_) {
      return null;
    }
  }

  private toPositiveNumber(value: unknown): number | null {
    const numberValue = Number(value);
    return Number.isInteger(numberValue) && numberValue > 0
      ? numberValue
      : null;
  }

  private isRouteAllowedWithoutActiveSubscription(
    request: AuthenticatedRequest,
  ): boolean {
    const method = request.method.toUpperCase();
    let path = this.normalizePath(request.path || request.url || '');

    if (method === 'OPTIONS') {
      return true;
    }

    if (path.startsWith('/api/')) {
      path = this.normalizePath(path.substring('/api'.length));
    }

    if (
      path === '/' ||
      path === '/api' ||
      path === '/api-json' ||
      path === '/api-yaml' ||
      path.startsWith('/assets') ||
      path.startsWith('/uploads')
    ) {
      return true;
    }

    const publicRoutes = new Set([
      '/users/login',
      '/users/register',
      '/users/register-pro',
      '/users/register-free',
      '/users/create-pro-user',
      '/users/send-activation-code',
      '/users/validate-activation-code',
      '/users/resend-activation-code',
      '/users/forgot-password',
      '/users/reset-password',
      '/users/send-reset-password-email',
      '/users/validate-reset-code',
      '/users/google-login',
      '/users/google-register',
      '/users/microsoft-login',
      '/users/microsoft-register',
      '/users/apple-login',
      '/users/apple-register',
      '/users/set-password-from-invite',
      '/users/accept-company-invite',
    ]);

    if (publicRoutes.has(path)) {
      return true;
    }

    if (method === 'GET' && path === '/users/get-me') {
      return true;
    }

    if (path.startsWith('/subscriptions')) {
      return true;
    }

    if (method === 'GET' && path.startsWith('/payment-history')) {
      return true;
    }

    if (
      (method === 'GET' && path.startsWith('/subscription-codes/verify/')) ||
      (method === 'POST' && path.startsWith('/subscription-codes/use/'))
    ) {
      return true;
    }

    return false;
  }

  private isPaymentStatusRoute(request: AuthenticatedRequest): boolean {
    const method = request.method.toUpperCase();
    let path = this.normalizePath(request.path || request.url || '');

    if (path.startsWith('/api/')) {
      path = this.normalizePath(path.substring('/api'.length));
    }

    return method === 'PUT' && path === '/user-subscription/payment-status';
  }

  private normalizePath(path: string): string {
    const cleanPath = path.split('?')[0];
    return cleanPath.startsWith('/') ? cleanPath : `/${cleanPath}`;
  }
}
