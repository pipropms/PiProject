import { PartialType } from '@nestjs/swagger';
import { CreateOrganizationDto } from './create-organization.dto';
import { ApiProperty } from '@nestjs/swagger';
import { IsString, IsOptional, IsEnum, Matches } from 'class-validator';
import { OrganismeType } from './create-organization.dto';

export class UpdateOrganizationDto extends PartialType(CreateOrganizationDto) {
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
