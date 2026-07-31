// src/journal-chantier/dto/update-journal-chantier.dto.ts

import { ApiProperty } from '@nestjs/swagger';
import { IsIn, IsNotEmpty, IsOptional, IsString } from 'class-validator';

export type JournalStatus = 'ACTIVE' | 'LOCKED';

export class UpdateStatusDto {
  @ApiProperty({
    description: 'Nouvel état technique du journal',
    enum: ['ACTIVE', 'LOCKED'],
    example: 'LOCKED',
  })
  @IsNotEmpty()
  @IsIn(['ACTIVE', 'LOCKED'])
  status: JournalStatus;
}

export class UpdateJournalChantierDto {
  @ApiProperty({ required: false })
  @IsString()
  @IsOptional()
  accidents?: string;

  @ApiProperty({ required: false })
  @IsString()
  @IsOptional()
  materiaux?: string;

  @ApiProperty({ required: false })
  @IsString()
  @IsOptional()
  essaisControle?: string;

  @ApiProperty({ required: false })
  @IsString()
  @IsOptional()
  experience?: string;

  @ApiProperty({ required: false })
  @IsString()
  @IsOptional()
  observations?: string;

  @ApiProperty({ required: false })
  @IsString()
  @IsOptional()
  approvisionnement?: string;

  @ApiProperty({ required: false })
  @IsString()
  @IsOptional()
  ressources?: string;

  @ApiProperty({ required: false })
  @IsString()
  @IsOptional()
  travaux?: string;
  @ApiProperty({ required: false })
 @IsString()
 @IsOptional()
 listeAssistants?: string;

 @ApiProperty({ required: false })
 @IsString()
 @IsOptional()
 listeEquipements?: string;
@ApiProperty({ required: false })
@IsString()
@IsOptional()
travauxTerminesOuEnCours?: string
@ApiProperty({ required: false })
@IsString()
@IsOptional()
notesFluxTravail?: string;
}
