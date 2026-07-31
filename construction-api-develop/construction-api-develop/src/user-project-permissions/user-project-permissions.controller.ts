import { Controller, Get, Post, Body, Patch, Param, Delete, HttpException, HttpStatus, Res, Req, Query } from '@nestjs/common';
import { UserProjectPermissionsService } from './user-project-permissions.service';
import { CreateUserProjectPermissionDto } from './dto/create-user-project-permission.dto';
import { UpdateUserProjectPermissionDto } from './dto/update-user-project-permission.dto';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
@ApiTags('user-project-permissions')
@Controller('user-project-permissions')
export class UserProjectPermissionsController {
  constructor(private readonly userProjectPermissionsService: UserProjectPermissionsService) {}

  @Post()
  @ApiBearerAuth('access-token')
  async create(@Body() createUserProjectPermissionDto: CreateUserProjectPermissionDto, @Req() req, @Res() res) {
    try {
      const requesterId = req['userId'] ?? req.user?.userId ?? req.user?.id;
      const userProjectPermission = await this.userProjectPermissionsService.create(createUserProjectPermissionDto, requesterId);
      return res.status(HttpStatus.OK).json({ statusCode: HttpStatus.OK, id: userProjectPermission, message: "User Project Permissions Created Successfully" });
    } catch (error) {
      throw new HttpException(error.message, error instanceof HttpException ? error.getStatus() : HttpStatus.BAD_REQUEST);
    }
  }

  @Get()
  @ApiBearerAuth('access-token')
  async findAll(@Req() req, @Query('projectId') projectId: string, @Res() res) {
    try {
      const requesterId = req['userId'] ?? req.user?.userId ?? req.user?.id;
      const userProjectPermissions = await this.userProjectPermissionsService.findAll(requesterId, projectId ? +projectId : undefined);
      return res.status(HttpStatus.OK).json({ statusCode: HttpStatus.OK, data: userProjectPermissions});
    } catch (error) {
      throw new HttpException(error.message, error instanceof HttpException ? error.getStatus() : HttpStatus.BAD_REQUEST);
    }
  }

  @Get(':id')
  @ApiBearerAuth('access-token')
  async findOne(@Param('id') id: string, @Req() req, @Res() res) {
    try {
      const requesterId = req['userId'] ?? req.user?.userId ?? req.user?.id;
      const userProjectPermission = await this.userProjectPermissionsService.findOne(+id, requesterId);
      return res.status(HttpStatus.OK).json({ statusCode: HttpStatus.OK, data: userProjectPermission});
    } catch (error) {
      throw new HttpException(error.message, error instanceof HttpException ? error.getStatus() : HttpStatus.BAD_REQUEST);
    }
  }

  @Patch(':id')
  @ApiBearerAuth('access-token')
  async update(@Param('id') id: string, @Body() updateUserProjectPermissionDto: UpdateUserProjectPermissionDto, @Req() req, @Res() res) {
    try {
      const requesterId = req['userId'] ?? req.user?.userId ?? req.user?.id;
      const userProjectPermission = await this.userProjectPermissionsService.update(+id, updateUserProjectPermissionDto, requesterId);
      return res.status(HttpStatus.OK).json({ statusCode: HttpStatus.OK, id: userProjectPermission, message: "User Project Permissions Updated Successfully"});
    } catch (error) {
      throw new HttpException(error.message, error instanceof HttpException ? error.getStatus() : HttpStatus.BAD_REQUEST);
    }
  }

  @Delete(':id')
  @ApiBearerAuth('access-token')
  async remove(@Param('id') id: string, @Req() req, @Res() res) {
    try {
      const requesterId = req['userId'] ?? req.user?.userId ?? req.user?.id;
      const userProjectPermission = await this.userProjectPermissionsService.remove(+id, requesterId);
      return res.status(HttpStatus.OK).json({ statusCode: HttpStatus.OK, id: userProjectPermission, message: "User Project Permissions Deleted Successfully"});
    } catch (error) {
      throw new HttpException(error.message, error instanceof HttpException ? error.getStatus() : HttpStatus.BAD_REQUEST);
    }
  }
}
