import { Module } from '@nestjs/common';
import { UserProjectPermissionsService } from './user-project-permissions.service';
import { UserProjectPermissionsController } from './user-project-permissions.controller';
import { PrismaService } from '../prisma/prisma.service';
import { NotificationModule } from '../notification/notification.module';

@Module({
  imports: [NotificationModule],
  controllers: [UserProjectPermissionsController],
  providers: [UserProjectPermissionsService, PrismaService],
})
export class UserProjectPermissionsModule {}
