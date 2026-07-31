import { Controller, Get, Post, Body, Patch, Param, Delete, HttpException, HttpStatus, Res, Query, UseGuards, Req } from '@nestjs/common';
import { UserProjectsService } from './user-projects.service';
import { CreateUserProjectDto } from './dto/create-user-project.dto';
import { UpdateUserProjectDto } from './dto/update-user-project.dto';
import { CreateUserProjectsDto } from './dto/create-user-projects.dto';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { JwtAuthGuard } from 'src/auth/jwt-auth.guard';
@ApiTags('user-projects')
@Controller('user-project-s')
export class UserProjectsController {
  constructor(private readonly userProjectsService: UserProjectsService) { }

  @Post()
  @ApiBearerAuth('access-token')
  async create(@Body() createUserProjectDto: CreateUserProjectDto, @Req() req, @Res() res) {
    try {
      const requesterId = req['userId'] ?? req.user?.userId ?? req.user?.id;
      const userProject = await this.userProjectsService.create(createUserProjectDto, requesterId);
      return res.status(HttpStatus.OK).json({ statusCode: HttpStatus.OK, id: userProject, message: "User Project s Created Successfully" });
    } catch (error) {
      throw new HttpException(error.message, error instanceof HttpException ? error.getStatus() : HttpStatus.BAD_REQUEST);
    }
  }

  @Post("create-many")
  @ApiBearerAuth('access-token')
  async createMany(@Body() CreateUserProjectsDto: CreateUserProjectsDto, @Req() req, @Res() res) {
    try {
      const requesterId = req['userId'] ?? req.user?.userId ?? req.user?.id;
      const userProjects = await this.userProjectsService.createMany(CreateUserProjectsDto, requesterId);
      return res.status(HttpStatus.OK).json({ statusCode: HttpStatus.OK, message: "User Project s Created Successfully" });
    } catch (error) {
      throw new HttpException(error.message, error instanceof HttpException ? error.getStatus() : HttpStatus.BAD_REQUEST);
    }
  }

  @Get()
  @ApiBearerAuth('access-token')
  @UseGuards(JwtAuthGuard)                      // ✅ activer le guard JWT
  async findAll(@Req() req, @Res() res) {       // ✅ ajouter @Req()
    try {
      const userId = req.user?.userId;           // ✅ extraire userId du token
      const projects = await this.userProjectsService.findAll(userId);
      return res.status(HttpStatus.OK).json({
        statusCode: HttpStatus.OK,
        data: projects,                          // ✅ Flutter lira response.data['data']
      });
    } catch (error) {
      throw new HttpException(error.message, HttpStatus.BAD_REQUEST);
    }
  }

  // ✅ NOUVEAU endpoint — tous les projets sans exception
  @Get('all')
  @ApiBearerAuth('access-token')
  async findAllProjects(@Res() res) {
    try {
      const projects = await this.userProjectsService.findAllProjects();
      return res.status(HttpStatus.OK).json({
        statusCode: HttpStatus.OK,
        data: projects,
      });
    } catch (error) {
      throw new HttpException(error.message, HttpStatus.BAD_REQUEST);
    }
  }

  @Get(':id')
  @ApiBearerAuth('access-token')
  async findOne(@Param('id') id: string, @Req() req, @Res() res) {
    try {
      const requesterId = req['userId'] ?? req.user?.userId ?? req.user?.id;
      const userProject = await this.userProjectsService.findOne(+id, requesterId);
      return res.status(HttpStatus.OK).json({ statusCode: HttpStatus.OK, data: userProject });
    } catch (error) {
      throw new HttpException(error.message, error instanceof HttpException ? error.getStatus() : HttpStatus.BAD_REQUEST);
    }
  }

  @Patch('accept-invitation')
  @ApiBearerAuth('access-token')
  async acceptInvitation(@Query('userId') userId: string, @Query('projectId') projectId: string, @Res() res) {
    try {
      const result = await this.userProjectsService.acceptInvitation(+userId, +projectId);
      return res.status(HttpStatus.OK).json(result);
    } catch (error) {
      throw new HttpException(error.message, HttpStatus.BAD_REQUEST);
    }
  }

  @Patch('reject-invitation')
  @ApiBearerAuth('access-token')
  async rejectInvitation(@Query('userId') userId: string, @Query('projectId') projectId: string, @Res() res) {
    try {
      const result = await this.userProjectsService.rejectInvitation(+userId, +projectId);
      return res.status(HttpStatus.OK).json(result);
    } catch (error) {
      throw new HttpException(error.message, HttpStatus.BAD_REQUEST);
    }
  }

  @Patch(':id')
  @ApiBearerAuth('access-token')
  async update(@Param('id') id: string, @Body() updateUserProjectDto: UpdateUserProjectDto, @Req() req, @Res() res) {
    try {
      const requesterId = req['userId'] ?? req.user?.userId ?? req.user?.id;
      const userProject = await this.userProjectsService.update(+id, updateUserProjectDto, requesterId);
      return res.status(HttpStatus.OK).json({ statusCode: HttpStatus.OK, id: userProject, message: "User Project s Updated Successfully" });
    } catch (error) {
      throw new HttpException(error.message, error instanceof HttpException ? error.getStatus() : HttpStatus.BAD_REQUEST);
    }
  }

  @Delete(':id')
  @ApiBearerAuth('access-token')
  async remove(@Param('id') id: string, @Req() req, @Res() res) {
    try {
      const requesterId = req['userId'] ?? req.user?.userId ?? req.user?.id;
      const userProject = await this.userProjectsService.remove(+id, requesterId);
      return res.status(HttpStatus.OK).json({ statusCode: HttpStatus.OK, id: userProject, message: "User Project s Deleted Successfully" });
    } catch (error) {
      throw new HttpException(error.message, error instanceof HttpException ? error.getStatus() : HttpStatus.BAD_REQUEST);
    }
  }
}
