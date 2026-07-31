import { ApiProperty, PartialType } from '@nestjs/swagger';
import { CreateLotDto } from './create-lot.dto';
import { IsOptional, IsString, IsInt } from 'class-validator';

// ✅ Recommended UpdateLotDto
export class UpdateLotDto {
  @ApiProperty({ required: false })
  @IsOptional()
  @IsString()
  name?: string;

  @ApiProperty({ required: false })
  @IsOptional()
  @IsString()
  description?: string;

  @ApiProperty({ required: false })
  @IsOptional()
  @IsInt()
  projectId?: number; // ✅ Allow re-assigning lot to a different project
}
