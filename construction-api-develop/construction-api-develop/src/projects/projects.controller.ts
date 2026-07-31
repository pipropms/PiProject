import {
  Controller,
  Get,
  Post,
  Body,
  Patch,
  Put,
  Param,
  Delete,
  Req,
  HttpException,
  HttpStatus,
  Res,
  Query,
  UseGuards,
} from '@nestjs/common';
import { ProjectsService } from './projects.service';
import { CreateProjectDto } from './dto/create-project.dto';
import { UpdateProjectDto } from './dto/update-project.dto';
import { ApiBearerAuth, ApiParam, ApiTags } from '@nestjs/swagger';
import { JwtAuthGuard } from '../auth/jwt-auth.guard';

function getErrorMessage(error: unknown): string {
  return error instanceof Error ? error.message : 'Unknown error';
}

function getErrorStatus(error: unknown): number {
  return error instanceof HttpException
    ? error.getStatus()
    : HttpStatus.BAD_REQUEST;
}

@ApiTags('projects')
@Controller('projects')
export class ProjectsController {
  constructor(private readonly projectsService: ProjectsService) {}

@UseGuards(JwtAuthGuard)
@Get()
@ApiBearerAuth('access-token')
async findAll(
  @Query('parentId') parentId: string,
  @Query('page') page: string,
  @Query('limit') limit: string,
  @Req() req,
  @Res() res,
) {
  try {
    const userId =
      req['userId'] ??
      req.user?.id ??
      req.user?.userId ??
      req.user?.sub;

    const parsedParentId =
      parentId !== undefined && parentId !== '' && !isNaN(Number(parentId))
        ? Number(parentId)
        : undefined;

    const parsedPage =
      page !== undefined && page !== '' && !isNaN(Number(page))
        ? Number(page)
        : undefined;
    const parsedLimit =
      limit !== undefined && limit !== '' && !isNaN(Number(limit))
        ? Number(limit)
        : undefined;

    const projects = await this.projectsService.findAll(
      userId ? Number(userId) : undefined,
      parsedParentId,
      {
        page: parsedPage,
        limit: parsedLimit,
      },
    );

    return res.status(HttpStatus.OK).json({
      statusCode: HttpStatus.OK,
      data: projects,
    });
  } catch (error) {
    throw new HttpException(getErrorMessage(error), getErrorStatus(error));
  }
}

  @Post()
  @ApiBearerAuth('access-token')
  async create(
    @Body() createProjectDto: CreateProjectDto,
    @Req() req,
    @Res() res,
  ) {
    try {
      const userId = req['userId'] ?? req.user?.id;
      console.log(`📦 POST /projects — userId: ${userId}`);

      const project = await this.projectsService.create(
        createProjectDto,
        userId,
      );
      return res.status(HttpStatus.OK).json({
        statusCode: HttpStatus.OK,
        status: 'OK',
        message: 'Project Created Successfully',
        data: project,
      });
    } catch (error) {
      throw new HttpException(getErrorMessage(error), HttpStatus.BAD_REQUEST);
    }
  }

  @Get(':id/admin-detail')
  @ApiBearerAuth('access-token')
  async findAdminDetail(@Param('id') id: string, @Res() res) {
    try {
      const detail = await this.projectsService.findAdminDetail(+id);
      return res.status(HttpStatus.OK).json({
        statusCode: HttpStatus.OK,
        data: detail,
      });
    } catch (error) {
      throw new HttpException(getErrorMessage(error), HttpStatus.BAD_REQUEST);
    }
  }

  @Get(':id/members')
  @ApiBearerAuth('access-token')
  async findProjectMembers(@Param('id') id: string, @Req() req, @Res() res) {
    try {
      const requesterId = req['userId'] ?? req.user?.userId ?? req.user?.id;
      const members = await this.projectsService.getProjectMembers(
        +id,
        requesterId,
      );
      return res.status(HttpStatus.OK).json({
        statusCode: HttpStatus.OK,
        data: members,
      });
    } catch (error) {
      throw new HttpException(getErrorMessage(error), getErrorStatus(error));
    }
  }

  @Get(':id')
  @ApiBearerAuth('access-token')
  async findOne(@Param('id') id: string, @Req() req, @Res() res) {
    try {
      const requesterId = req['userId'] ?? req.user?.userId ?? req.user?.id;
      const project = await this.projectsService.findOne(+id, requesterId);
      return res.status(HttpStatus.OK).json({
        statusCode: HttpStatus.OK,
        data: project,
      });
    } catch (error) {
      throw new HttpException(getErrorMessage(error), HttpStatus.BAD_REQUEST);
    }
  }

  @Patch('archiveProject/:id')
  @ApiBearerAuth('access-token')
  async archiveProject(@Param('id') id: string, @Req() req, @Res() res) {
    try {
      const project = await this.projectsService.archiveProject(+id);
      return res.status(HttpStatus.OK).json({
        statusCode: HttpStatus.OK,
        id: project,
      });
    } catch (error) {
      throw new HttpException(getErrorMessage(error), HttpStatus.BAD_REQUEST);
    }
  }

  @Patch('subproject/:id')
  @ApiBearerAuth('access-token')
  @ApiParam({ name: 'id', description: 'ID of the subproject to update' })
  async updateSubProject(
    @Param('id') id: string,
    @Body() updateProjectDto: UpdateProjectDto,
    @Req() req,
    @Res() res,
  ) {
    try {
      const subProject = await this.projectsService.updateSubProject(
        +id,
        updateProjectDto,
      );
      return res.status(HttpStatus.OK).json({
        statusCode: HttpStatus.OK,
        data: subProject,
      });
    } catch (error) {
      throw new HttpException(getErrorMessage(error), HttpStatus.BAD_REQUEST);
    }
  }

  @Patch(':id')
  @ApiBearerAuth('access-token')
  async update(
    @Param('id') id: string,
    @Body() updateProjectDto: UpdateProjectDto,
    @Req() req,
    @Res() res,
  ) {
    try {
      const userId = req['userId'] ?? req.user?.userId ?? req.user?.id;
      const project = await this.projectsService.update(
        +id,
        updateProjectDto,
        userId,
      );
      return res.status(HttpStatus.OK).json({
        statusCode: HttpStatus.OK,
        data: project,
      });
    } catch (error) {
      throw new HttpException(getErrorMessage(error), getErrorStatus(error));
    }
  }

  @Put(':id')
  @ApiBearerAuth('access-token')
  async updateWithPut(
    @Param('id') id: string,
    @Body() updateProjectDto: UpdateProjectDto,
    @Req() req,
    @Res() res,
  ) {
    try {
      const userId = req['userId'] ?? req.user?.userId ?? req.user?.id;
      const project = await this.projectsService.update(
        +id,
        updateProjectDto,
        userId,
      );
      return res.status(HttpStatus.OK).json({
        statusCode: HttpStatus.OK,
        data: project,
      });
    } catch (error) {
      throw new HttpException(getErrorMessage(error), getErrorStatus(error));
    }
  }

  @Delete(':id')
  @ApiBearerAuth('access-token')
  async remove(@Param('id') id: string, @Req() req, @Res() res) {
    try {
      const project = await this.projectsService.remove(+id);
      return res.status(HttpStatus.OK).json({
        statusCode: HttpStatus.OK,
        id: project,
      });
    } catch (error) {
      throw new HttpException(getErrorMessage(error), HttpStatus.BAD_REQUEST);
    }
  }

  @Get(':projectId/permissions/:userId')
  @ApiBearerAuth('access-token')
  @ApiParam({ name: 'projectId', description: 'ID of the project' })
  @ApiParam({ name: 'userId', description: 'ID of the user' })
  async getProjectNameAndPermissions(
    @Param('projectId') projectId: string,
    @Param('userId') userId: string,
    @Req() req,
    @Res() res,
  ) {
    try {
      const requesterId = req['userId'] ?? req.user?.userId ?? req.user?.id;
      const projectData =
        await this.projectsService.getProjectNameAndPermissions(
          +projectId,
          +userId,
          requesterId,
        );
      return res.status(HttpStatus.OK).json({
        statusCode: HttpStatus.OK,
        data: {
          projectName: projectData.projectName,
          permissionSlugs: projectData.permissionSlugs,
          idOwner: projectData.idOwner,
        },
      });
    } catch (error) {
      throw new HttpException(getErrorMessage(error), getErrorStatus(error));
    }
  }

  @Get(':id/available-company-members')
@ApiBearerAuth('access-token')
async getAvailableCompanyMembersForProject(
  @Param('id') id: string,
) {
  try {
    return {
      statusCode: HttpStatus.OK,
      data: await this.projectsService.getAvailableCompanyMembersForProject(+id),
    };
  } catch (error) {
    throw new HttpException(getErrorMessage(error), HttpStatus.BAD_REQUEST);
  }
}


}
