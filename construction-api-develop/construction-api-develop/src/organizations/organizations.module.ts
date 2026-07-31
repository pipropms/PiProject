import { Module }                       from '@nestjs/common';
import { ConfigModule, ConfigService }  from '@nestjs/config';
import { JwtModule }                    from '@nestjs/jwt';

import { OrganizationsController }  from './organizations.controller';
import { OrganizationsService }     from './organizations.service';
import { PrismaService }            from '../prisma/prisma.service';

@Module({
  imports: [
    ConfigModule,
    JwtModule.registerAsync({          // ✅ keep — service still uses JwtService
      imports:    [ConfigModule],
      inject:     [ConfigService],
      useFactory: (config: ConfigService) => ({
        secret:      config.get<string>('JWT_SECRET'),
        signOptions: {
          expiresIn: config.get<string>('JWT_EXPIRES_IN', '1d') as any,
        },
      }),
    }),
  ],
  controllers: [OrganizationsController],
  providers:   [
    OrganizationsService,
    PrismaService,
    ConfigService,             // ✅ keep — service uses ConfigService
  ],
})
export class OrganizationsModule {}
