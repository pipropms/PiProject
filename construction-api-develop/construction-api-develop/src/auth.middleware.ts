import { HttpStatus, Injectable, NestMiddleware } from '@nestjs/common';
import { ApiBearerAuth } from '@nestjs/swagger';
import { Request, Response, NextFunction } from 'express';
import * as jwt from 'jsonwebtoken';
import { UsersService } from './users/users.service';

const globalPermissions = {};
const projectPermissions = {};

@Injectable()
@ApiBearerAuth('access-token')
export class AuthMiddleware implements NestMiddleware {
  constructor(private readonly usersService: UsersService) {}

  async use(req: Request, res: Response, next: NextFunction) {
    console.log('AUTH MIDDLEWARE PATH:', req.method, req.path);

    const publicRoutes = [
      '/files/upload',
      '/organizations',

      '/users/login',
      '/users/create-pro-user',
      '/users/send-activation-code',
      '/users/validate-activation-code',
      '/users/resend-activation-code',
      '/users/reset-password',
      '/users/send-reset-password-email',
      '/users/validate-reset-code',

      '/users/google-login',
      '/users/google-register',
      '/users/microsoft-login',
      '/users/microsoft-register',
      '/users/apple-login',
      '/users/apple-register',
    ];

    const isPublicUserCreateRoute = req.method === 'POST' && req.path === '/users';

    if (
      isPublicUserCreateRoute ||
      publicRoutes.includes(req.path) ||
      req.path.startsWith('/subscriptions/public/')
    ) {
      console.log('PUBLIC ROUTE PASSED:', req.method, req.path);

      if (req.path.startsWith('/subscriptions/public/')) {
        const internalSecret = req.headers['x-internal-secret'];

        if (internalSecret !== process.env.INTERNAL_API_SECRET) {
          return res.status(HttpStatus.UNAUTHORIZED).json({
            statusCode: HttpStatus.UNAUTHORIZED,
            message: 'Invalid internal secret',
          });
        }
      }

      return next();
    }

    const authHeader = req.headers.authorization;

    if (!authHeader || !authHeader.startsWith('Bearer ')) {
      return res.status(HttpStatus.UNAUTHORIZED).json({
        statusCode: HttpStatus.UNAUTHORIZED,
        message: 'No token provided',
      });
    }

    const token = authHeader.replace('Bearer ', '').trim();

    try {
      const decoded = jwt.verify(token, process.env.JWT_TOKEN) as any;

      const userId = decoded?.userId ?? decoded?.sub ?? decoded?.id;

      if (!userId) {
        return res.status(HttpStatus.UNAUTHORIZED).json({
          statusCode: HttpStatus.UNAUTHORIZED,
          message: 'Unauthorized: no userId found',
        });
      }

      req['userId'] = userId;
      req['user'] = decoded;

      return next();
    } catch (error) {
      return res.status(HttpStatus.UNAUTHORIZED).json({
        statusCode: HttpStatus.UNAUTHORIZED,
        message: 'Invalid token',
      });
    }
  }
}
