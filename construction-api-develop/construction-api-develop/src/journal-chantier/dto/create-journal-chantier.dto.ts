import { ApiProperty } from '@nestjs/swagger';
import {
  IsInt,
  IsNotEmpty,
  IsOptional,
  IsString,
  IsIn,
  IsNumber,
  Max,
  Min,
} from 'class-validator';

export class CreateJournalChantierDto {

  // ── Date fields ───────────────────────────────────────────────────────
  @ApiProperty({ example: 15 })
  @IsInt()
  @Min(1)
  @Max(31)
  @IsNotEmpty()
  jour: number;

  @ApiProperty({ example: 9 })
  @IsInt()
  @Min(1)
  @Max(12)
  @IsNotEmpty()
  mois: number;

  @ApiProperty({ example: 2025 })
  @IsInt()
  @Min(2000)
  @IsNotEmpty()
  annee: number;

  // ── Organisation ──────────────────────────────────────────────────────
  @ApiProperty({ required: false, description: 'Organization ID' })
  @IsInt()
  @IsOptional()
  organizationId?: number;

  @ApiProperty({
    required: false,
    description: "Type d'organisme",
    enum: ['Bureau de Contrôle', "Bureau d'Étude", "Entreprise d'Exécution", 'Autre'],
  })
  @IsString()
  @IsIn(['Bureau de Contrôle', "Bureau d'Étude", "Entreprise d'Exécution", 'Autre'])
  @IsOptional()
  organismeType?: string;

  // ── Location (used for weather fetch — not persisted) ─────────────────
  @ApiProperty({ required: false, description: 'Latitude for weather fetch' })
  @IsNumber()
  @IsOptional()
  latitude?: number;                    // ✅ restored

  @ApiProperty({ required: false, description: 'Longitude for weather fetch' })
  @IsNumber()
  @IsOptional()
  longitude?: number;                   // ✅ restored

  // ── Content fields ────────────────────────────────────────────────────
  @ApiProperty({ example: 'Ensoleillé', required: false })
  @IsString()
  @IsOptional()
  meteo?: string;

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
travauxTerminesOuEnCours?: string;

@ApiProperty({ required: false })
@IsString()
@IsOptional()
notesFluxTravail?: string;
}
