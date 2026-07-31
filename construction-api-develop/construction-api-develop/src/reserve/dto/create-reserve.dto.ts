import { ApiProperty } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import {
  IsArray,
  IsNumber,
  IsOptional,
  IsString,
  ValidateNested,
} from 'class-validator';

import { CreateMarkerDto } from './create-marker.dto';

export class CreateReserveDto {
  @ApiProperty({ description: 'Name of the reserve' })
  @IsString()
  nom: string;

  @ApiProperty({ description: 'Localisation of the reserve', required: false })
  @IsOptional()
  @IsString()
  localisation?: string;

  @ApiProperty({ description: 'Project ID' })
  @Type(() => Number)
  @IsNumber()
  projectId: number;

  @ApiProperty({ description: 'User ID' })
  @Type(() => Number)
  @IsNumber()
  userId: number;

  @ApiProperty({ description: 'Declaration of the reserve' })
  @IsString()
  declaration: string;

  @ApiProperty({ description: 'Priority level' })
  @IsString()
  priority: string;

  @ApiProperty({ description: 'Status of the reserve', required: false })
  @IsOptional()
  @IsString()
  status?: string;

  @ApiProperty({ description: 'List of image URLs or identifiers' })
  @IsArray()
  @IsString({ each: true })
  images: string[];

  @ApiProperty({
    description: 'List of markers associated with the reserve',
    type: [CreateMarkerDto],
    required: false,
  })
  @IsOptional()
  @IsArray()
  @ValidateNested({ each: true })
  @Type(() => CreateMarkerDto)
  markers?: CreateMarkerDto[];

  @ApiProperty({ description: 'File plan ID', required: false })
  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  idFilePlan?: number;

  @ApiProperty({
    description: 'AI detected defect label',
    required: false,
    example: 'major_crack',
  })
  @IsOptional()
  @IsString()
  aiDefectLabel?: string;

  @ApiProperty({
    description: 'AI confidence percentage',
    required: false,
    example: 0.92,
  })
  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  aiConfidence?: number;
}