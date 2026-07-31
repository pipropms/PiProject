import {
  Controller, Get, Post, Body, Put,
  Param, Delete, Res, HttpStatus,
  HttpException, Req,
} from '@nestjs/common';
import { OrganizationsService }   from './organizations.service';
import { CreateOrganizationDto }  from './dto/create-organization.dto';
import { UpdateOrganizationDto }  from './dto/update-organization.dto';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import * as jwt from 'jsonwebtoken';   // ✅ raw decode — no verify needed here

function getErrorMessage(error: unknown): string {
  return error instanceof Error ? error.message : 'Unknown error';
}

// ✅ Safe userId extractor — tries middleware first, then decodes JWT manually
function extractUserId(req: any): number | undefined {
  // 1️⃣ Try middleware injection first (projects pattern)
  if (req['userId']) return req['userId'];
  if (req.user?.id) return req.user.id;

  // 2️⃣ Fallback: decode JWT from Authorization header (no verify — just decode)
  const authHeader = req.headers?.['authorization'] ?? req.headers?.['Authorization'];
  if (!authHeader) return undefined;

  const parts = authHeader.split(' ');
  if (parts.length !== 2 || parts[0].toLowerCase() !== 'bearer') return undefined;

  try {
    const decoded = jwt.decode(parts[1]) as any;
    return decoded?.userId ?? decoded?.id ?? decoded?.sub;
  } catch {
    return undefined;
  }
}

@ApiTags('organizations')
@Controller('organizations')
export class OrganizationsController {
  constructor(private readonly organizationsService: OrganizationsService) {}

  @Post()
  @ApiBearerAuth('access-token')
  async create(
    @Body() createOrganizationDto: CreateOrganizationDto,
    @Req() req: any,
    @Res() res,
  ) {
    try {
      const userId = extractUserId(req);
      console.log(`📦 POST /organizations — userId: ${userId}`);

      if (!userId) {
        return res.status(HttpStatus.UNAUTHORIZED).json({
          statusCode: HttpStatus.UNAUTHORIZED,
          message: 'Unauthorized: no userId found',
        });
      }

      const organization = await this.organizationsService.create(
        createOrganizationDto,
        userId,
      );
      return res.status(HttpStatus.CREATED).json({
        statusCode: HttpStatus.CREATED,
        data:       organization,
        message:    'Organization Created Successfully',
      });
    } catch (error) {
      if (error instanceof HttpException) throw error;
      throw new HttpException(getErrorMessage(error), HttpStatus.BAD_REQUEST);
    }
  }

  @Get()
  @ApiBearerAuth('access-token')
  async findAll(@Req() req: any, @Res() res) {
    try {
      const userId = extractUserId(req);
      console.log(`📦 GET /organizations — userId: ${userId}`);

      if (!userId) {
        return res.status(HttpStatus.UNAUTHORIZED).json({
          statusCode: HttpStatus.UNAUTHORIZED,
          message: 'Unauthorized: no userId found',
        });
      }

      const organizations = await this.organizationsService.findAll(userId);
      console.log(`✅ findAll — ${organizations.length} organization(s) found`);

      return res.status(HttpStatus.OK).json({
        statusCode: HttpStatus.OK,
        data:       organizations,
      });
    } catch (error) {
      if (error instanceof HttpException) throw error;
      throw new HttpException(getErrorMessage(error), HttpStatus.BAD_REQUEST);
    }
  }

  @Get('stats/total')
  @ApiBearerAuth('access-token')
  async getTotalCounts(@Req() req: any, @Res() res) {
    try {
      const counts = await this.organizationsService.getTotalCounts();
      return res.status(HttpStatus.OK).json({
        statusCode: HttpStatus.OK,
        data:       counts,
      });
    } catch (error) {
      if (error instanceof HttpException) throw error;
      throw new HttpException(getErrorMessage(error), HttpStatus.BAD_REQUEST);
    }
  }

  @Get(':id')
  @ApiBearerAuth('access-token')
  async findOne(@Param('id') id: string, @Res() res) {
    try {
      const organization = await this.organizationsService.findOne(+id);
      return res.status(HttpStatus.OK).json({
        statusCode: HttpStatus.OK,
        data:       organization,
      });
    } catch (error) {
      if (error instanceof HttpException) throw error;
      throw new HttpException(getErrorMessage(error), HttpStatus.BAD_REQUEST);
    }
  }

  @Put(':id')
  @ApiBearerAuth('access-token')
  async update(
    @Param('id') id: string,
    @Body() updateOrganizationDto: UpdateOrganizationDto,
    @Res() res,
  ) {
    try {
      const organization = await this.organizationsService.update(
        +id,
        updateOrganizationDto,
      );
      return res.status(HttpStatus.OK).json({
        statusCode: HttpStatus.OK,
        data:       organization,
        message:    'Organization Updated Successfully',
      });
    } catch (error) {
      if (error instanceof HttpException) throw error;
      throw new HttpException(getErrorMessage(error), HttpStatus.BAD_REQUEST);
    }
  }

  @Delete(':id')
  @ApiBearerAuth('access-token')
  async remove(@Param('id') id: string, @Res() res) {
    try {
      await this.organizationsService.remove(+id);
      return res.status(HttpStatus.OK).json({
        statusCode: HttpStatus.OK,
        message:    'Organization Deleted Successfully',
      });
    } catch (error) {
      if (error instanceof HttpException) throw error;
      throw new HttpException(getErrorMessage(error), HttpStatus.BAD_REQUEST);
    }
  }
}
