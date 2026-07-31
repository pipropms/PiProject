import { ApiProperty } from '@nestjs/swagger';

export class JournalChantier {
  @ApiProperty({ description: 'Unique identifier (UUID)' })
  id: string;

  @ApiProperty({ description: 'Project ID' })
  projectId: number;

  @ApiProperty({ description: 'User ID who created the journal' })
  userId: number;                        // ✅ was 'createdBy' — fixed

  @ApiProperty({ description: 'Organization ID', required: false })
  organizationId?: number;

  @ApiProperty({ description: "Type d'organisme", required: false })
  organismeType?: string;

  @ApiProperty({ description: 'Day of the journal entry' })
  jour: number;                          // ✅ replaces 'date'

  @ApiProperty({ description: 'Month of the journal entry' })
  mois: number;                          // ✅ replaces 'date'

  @ApiProperty({ description: 'Year of the journal entry' })
  annee: number;                         // ✅ replaces 'date'

  @ApiProperty({ description: 'Weather conditions', required: false })
  meteo?: string;

  @ApiProperty({ description: 'Accidents', required: false })
  accidents?: string;

  @ApiProperty({ description: 'Matériaux', required: false })
  materiaux?: string;

  @ApiProperty({ description: 'Essais et contrôle', required: false })
  essaisControle?: string;

  @ApiProperty({ description: 'Expérience', required: false })
  experience?: string;

  @ApiProperty({ description: 'Observations', required: false })
  observations?: string;

  @ApiProperty({ description: 'Approvisionnement', required: false })
  approvisionnement?: string;

  @ApiProperty({ description: 'Ressources', required: false })
  ressources?: string;

  @ApiProperty({ description: 'Travaux', required: false })
  travaux?: string;

  @ApiProperty({
    description: 'Status du journal',
    enum: ['ACTIVE', 'LOCKED'],
    default: 'ACTIVE',
  })
status: 'ACTIVE' | 'LOCKED';

  @ApiProperty({ description: "Modification manuelle de l'état", default: false })
  manualOverride: boolean;

  @ApiProperty({
    description: "Administrateur ayant modifié l'état",
    required: false,
  })
  overrideByUserId?: number;

  @ApiProperty({ description: 'Date de modification manuelle', required: false })
  overrideAt?: Date;

  @ApiProperty({
    description: 'Raison de modification manuelle',
    required: false,
  })
  overrideReason?: string;

  @ApiProperty({ description: 'Date de création' })
  createdAt: Date;

  @ApiProperty({ description: 'Date de mise à jour' })
  updatedAt: Date;

  @ApiProperty({ description: 'Date of submission', required: false })
  sentAt?: Date;

  @ApiProperty({ description: 'Date of reminder', required: false })
  reminderSentAt?: Date;

  @ApiProperty({
    description: 'Historique des actions',
    type: 'array',
    required: false,
  })
  history?: any[];
  
}
