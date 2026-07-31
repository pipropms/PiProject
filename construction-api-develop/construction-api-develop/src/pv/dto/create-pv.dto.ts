import { ApiProperty } from '@nestjs/swagger';
import {
  IsArray,
  IsIn,
  IsInt,
  IsNotEmpty,
  IsOptional,
  IsString,
  ValidateNested,
} from 'class-validator';
import { Type } from 'class-transformer';

export class PvParticipantStatusDto {
  @IsInt()
  id: number;

  @IsIn(['present', 'absent'])
  status: 'present' | 'absent';
}

export class CreatePvDto {
  @ApiProperty({
    description: 'The name of the PV',
    example: 'Sample PV',
  })
  @IsString()
  @IsNotEmpty()
  nom: string;

  @ApiProperty({
    description: 'The zone of the PV',
    example: 'Zone 1',
  })
  @IsString()
  @IsNotEmpty()
  zone: string;

  @ApiProperty({
    description: 'The event ID associated with the PV',
    example: 123,
  })
  @IsInt()
  @IsNotEmpty()
  eventId: number;

  @ApiProperty({
    description: 'The project ID associated with the PV',
    example: 456,
  })
  @IsInt()
  @IsNotEmpty()
  projectId: number;

  @ApiProperty({
    description: 'Comment or large message for the PV',
    example: 'This is a detailed comment about the PV that can contain a lot of information...',
    required: false,
  })
  @IsString()
  @IsOptional()
  comment?: string;

 // Optional array of tasks to be updated
 @ApiProperty({
  description: 'List of tasks to be updated in the ActivityTaskControlStatus',
  type: [Object],
  required: false,
})
@IsOptional()
@IsArray()
@ValidateNested({ each: true })
@Type(() => PvParticipantStatusDto)
userStatut?: PvParticipantStatusDto[];

  @ApiProperty({
    description: 'List of tasks to be updated in the ActivityTaskControlStatus',
    type: [Object],
    required: false,
  })
  @IsOptional()
  parcourir?: Array<{
    id: number;
    status: string;
    preuvePath?: string | null;
    description?: string | null;
  }>;
}
