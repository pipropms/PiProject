import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import {
  IsEmail,
  IsNotEmpty,
  IsOptional,
  IsString,
  Matches,
  IsNumber,
  IsArray,
  ValidateNested,
} from 'class-validator';
import { Type } from 'class-transformer';
import { CreateUserProjectPermissionsDto } from '../../user-project-permissions/dto/create-user-project-permissions.dto';

export class CreateUserDto {
  @ApiProperty({ example: 'John' })
  @IsString()
  @Matches(/^(?!\s+$).*$/, { message: 'Firstname cannot be only spaces' })
  firstname: string;

  @ApiProperty({ example: 'Doe' })
  @IsString()
  @Matches(/^(?!\s+$).*$/, { message: 'Lastname cannot be only spaces' })
  lastname: string;

  @ApiProperty({ example: 'Developer' })
  @IsString()
  @IsNotEmpty()
  function: string;

  @ApiProperty({ example: 'john@example.com' })
  @IsNotEmpty()
  @IsEmail({}, { message: 'Invalid email format' })
  email: string;

  @ApiPropertyOptional({ example: '+21612345678' })
  @IsOptional()
  @IsString()
  phone?: string;

  @ApiPropertyOptional({ example: 'reset_token_here' })
  @IsOptional()
  @IsString()
  resetToken?: string;

  @ApiProperty({ example: 'StrongPassword123!' })
  @IsString()
  @IsNotEmpty()
  password: string;

  @ApiPropertyOptional({ example: 1 })
  @IsOptional()
  @IsNumber()
  imageId?: number;

  @ApiPropertyOptional({ example: 2 })
  @IsOptional()
  @IsNumber()
  organizationId?: number;

  @ApiPropertyOptional({
    type: [CreateUserProjectPermissionsDto],
    example: [
      {
        projectId: 1,
        userId: 1,
        permissionSlugs: ['read-project', 'edit-project']
      }
    ]
  })
  @IsOptional()
  @IsArray()
  @ValidateNested({ each: true })
  @Type(() => CreateUserProjectPermissionsDto)
  userProjectPermissions?: CreateUserProjectPermissionsDto[];
}
