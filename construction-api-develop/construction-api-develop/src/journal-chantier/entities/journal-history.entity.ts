import { ApiProperty } from '@nestjs/swagger';

export class JournalHistory {
  @ApiProperty({ description: 'Unique identifier (UUID)' })
  id: string;                           // ✅ String UUID

  @ApiProperty({ description: 'Journal ID (UUID)' })
  journalId: string;                    // ✅ String UUID — matches Prisma

  @ApiProperty({ description: 'User ID who made the change' })
  userId: number;                       // ✅

  @ApiProperty({ description: 'Action performed (created, updated, submitted...)' })
  action: string;                       // ✅

  @ApiProperty({ description: 'Changes snapshot in JSON format' })
  changes: Record<string, any>;         // ✅ matches Prisma Json type

  @ApiProperty({ description: 'Timestamp of the change' })
  timestamp: Date;                      // ✅ matches @default(now())
}
