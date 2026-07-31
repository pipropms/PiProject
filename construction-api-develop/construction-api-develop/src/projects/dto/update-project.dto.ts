import { ApiProperty } from '@nestjs/swagger';
import { CreateActivityProjectDto } from '../../activity-projects/dto/create-activity-project.dto';
import { CreateUserProjectPermissionsDto } from '../../user-project-permissions/dto/create-user-project-permissions.dto';
import { IsOptional, IsString, Matches, ValidateIf, IsArray, IsInt } from 'class-validator';
import { CreateUserProjectDto } from 'src/user-projects/dto/create-user-project.dto';
import { Type } from 'class-transformer';

export class UpdateProjectDto {
  @ApiProperty({ required: false })
  @ValidateIf((_, value) => value !== undefined && value !== null && String(value).trim() !== '')
  @IsOptional()
  @IsString()
  @Matches(/^(?!\s+$).*$/, { message: 'Name cannot be only spaces' })
  name: string;

  @ApiProperty({ required: false })
  @ValidateIf((_, value) => value !== undefined && value !== null && String(value).trim() !== '')
  @IsOptional()
  @IsString()
  @Matches(/^(?!\s+$).*$/, { message: 'Description cannot be only spaces' })
  description: string;

  @ApiProperty({ required: false })
  color: string;

  @IsOptional()
  @Matches(/^\d{4}-\d{2}-\d{2}$/, { message: 'startDate must be in YYYY-MM-DD format' })
  startDate: string;

  @IsOptional()
  @Matches(/^\d{4}-\d{2}-\d{2}$/, { message: 'endDate must be in YYYY-MM-DD format' })
  endDate: string;

  @ApiProperty({ required: false })
  budget: number;

  @ApiProperty({ required: false })
  @ValidateIf((_, value) => value !== undefined && value !== null && String(value).trim() !== '')
  @IsOptional()
  @IsString()
  @Matches(/^(?!\s+$).*$/, { message: 'Localisation cannot be only spaces' })
  localisation: string;

  @ApiProperty({ required: false })
  latitude: string;

  @ApiProperty({ required: false })
  longitude: string;

  @ApiProperty({ required: false })
  @ValidateIf((_, value) => value !== undefined && value !== null && String(value).trim() !== '')
  @IsOptional()
  @IsString()
  @Matches(/^(?!\s+$).*$/, { message: 'delai_unity cannot be only spaces' })
  delai_unity: string;

  @ApiProperty({ required: false })
  delai: number;

  @ApiProperty({ required: false })
  parentId: number;

  @ApiProperty({ required: false })
  organizationId: number;

  @ApiProperty({ required: false, type: [CreateActivityProjectDto] })
  activityProjects: CreateActivityProjectDto[];

  @ApiProperty({ required: false, type: [CreateUserProjectPermissionsDto] })
  userProjectPermissions: CreateUserProjectPermissionsDto[];

  @ApiProperty({ required: false, type: [CreateUserProjectDto] })
  userProjects: CreateUserProjectDto[];

  @ApiProperty({ type: [Number], required: false })
  listIdPlanning: number[];

  // ✅ NEW — lot IDs to sync for this project
  @ApiProperty({ type: [Number], required: false, description: 'IDs of lots to link to this project' })
  @IsOptional()
  @IsArray()
  @IsInt({ each: true })
  @Type(() => Number)
  lotIds: number[];
}
