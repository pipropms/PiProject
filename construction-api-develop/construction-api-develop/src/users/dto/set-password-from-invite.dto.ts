import { ApiProperty } from '@nestjs/swagger';
import { IsNotEmpty, IsString, MinLength } from 'class-validator';

export class SetPasswordFromInviteDto {
  @ApiProperty({
    example: 'a1b2c3d4e5f6g7h8i9j0',
    description: 'Invitation token received by email',
  })
  @IsString()
  @IsNotEmpty()
  token: string;

  @ApiProperty({
    example: 'StrongPassword123',
    description: 'New password chosen by the invited user',
  })
  @IsString()
  @IsNotEmpty()
  @MinLength(6)
  password: string;
}
