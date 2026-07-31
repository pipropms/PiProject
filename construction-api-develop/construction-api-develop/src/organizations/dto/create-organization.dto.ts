import { ApiProperty } from '@nestjs/swagger';
import { IsNotEmpty, IsString, IsOptional, IsEnum, Matches } from 'class-validator';

export enum OrganismeType {
  BUREAU_ETUDE = 'Bureau d\'Étude',
  BUREAU_CONTROLE = 'Bureau de Contrôle',
  ENTREPRISE_EXECUTION = 'Entreprise d\'Exécution',
  AUTRE = 'Autre'
}

export class CreateOrganizationDto {
    @ApiProperty()
    @IsNotEmpty()
    @IsString()
    @Matches(/^(?!\s+$).*$/, { message: 'Name cannot be only spaces' })
    name: string;

    @ApiProperty({ 
      required: false,
      description: 'Description of the organization'
    })
    @IsOptional()
    @IsString()
    description?: string;

    @ApiProperty({ 
      required: false,
      enum: Object.values(OrganismeType),
      description: 'Type of organization'
    })
    @IsOptional()
    @IsEnum(OrganismeType, { message: 'Invalid organisme type' })
    organismeType?: string;
}
