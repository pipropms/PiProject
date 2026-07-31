import {
  Body,
  Controller,
  Get,
  HttpException,
  HttpStatus,
  Param,
  Patch,
  Post,
} from '@nestjs/common';
import {
  ApiBearerAuth,
  ApiOperation,
  ApiResponse,
  ApiTags,
} from '@nestjs/swagger';

import { CompanyService } from './company.service';
import { CreateCompanyDto } from './dto/create-company.dto';

@ApiTags('Company')
@Controller('company')
export class CompanyController {
  constructor(private readonly companyService: CompanyService) {}

  @Post()
  @ApiBearerAuth('access-token')
  @ApiOperation({ summary: 'Create a new company' })
  async createCompany(@Body() dto: CreateCompanyDto) {
    try {
      return await this.companyService.createCompany(dto);
    } catch (error) {
      throw new HttpException(error.message, HttpStatus.BAD_REQUEST);
    }
  }

  @Get()
  @ApiBearerAuth('access-token')
  @ApiOperation({ summary: 'Get all companies' })
  async findAll() {
    try {
      return await this.companyService.findAll();
    } catch (error) {
      throw new HttpException(error.message, HttpStatus.BAD_REQUEST);
    }
  }

  @Patch(':id')
  @ApiBearerAuth('access-token')
  @ApiOperation({ summary: 'Update company profile' })
  async updateCompany(
    @Param('id') id: string,
    @Body() body: any,
  ) {
    try {
      return await this.companyService.updateCompany(parseInt(id, 10), body);
    } catch (error) {
      throw new HttpException(error.message, HttpStatus.BAD_REQUEST);
    }
  }

  @Get(':id')
  @ApiBearerAuth('access-token')
  @ApiOperation({ summary: 'Get company by ID with members' })
  async findOne(@Param('id') id: string) {
    try {
      return await this.companyService.findOne(parseInt(id, 10));
    } catch (error) {
      throw new HttpException(error.message, HttpStatus.BAD_REQUEST);
    }
  }

  @Get(':id/members')
  @ApiBearerAuth('access-token')
  @ApiOperation({ summary: 'Get all members of a company' })
  async getCompanyMembers(@Param('id') id: string) {
    try {
      return await this.companyService.getCompanyMembers(parseInt(id, 10));
    } catch (error) {
      throw new HttpException(error.message, HttpStatus.BAD_REQUEST);
    }
  }
}