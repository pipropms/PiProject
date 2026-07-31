import { Module } from '@nestjs/common';

import { ReserveService } from './reserve.service';
import { ReserveController } from './reserve.controller';
import { PrismaService } from 'src/prisma/prisma.service';
import { NotificationModule } from 'src/notification/notification.module';
import { AiReserveService } from './ai-reserve.service';

@Module({
  imports: [NotificationModule],

  controllers: [ReserveController],

  providers: [
    ReserveService,
    PrismaService,
    AiReserveService,
  ],
})
export class ReserveModule {}