import { ApiProperty } from "@nestjs/swagger";
import { IsArray, IsInt, IsOptional, IsString } from "class-validator";

// ✅ Clean UpdateTaskControlDto — only real fields
export class UpdateTaskControlDto {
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
  @IsString()
  referencePath?: string;

  @ApiProperty({ required: false })
  @IsOptional()
  @IsInt()
  taskId?: number; // ✅ single taskId only
}
