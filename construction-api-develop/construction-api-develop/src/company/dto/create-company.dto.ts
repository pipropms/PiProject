import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { IsNotEmpty, IsOptional, IsString } from 'class-validator';

export class CreateCompanyDto {
  @ApiProperty({ example: 'Acme Corp' })
  @IsString()
  @IsNotEmpty()
  name: string;
@ApiPropertyOptional()
organismeType?: string;
  @ApiPropertyOptional({ example: 1, description: 'ID of the user who will be the owner' })
  @IsOptional()
  ownerId?: number;
}
