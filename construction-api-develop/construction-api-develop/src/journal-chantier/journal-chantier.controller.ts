import {
  Controller,
  Delete,
  Get,
  Post,
  Body,
  Patch,
  Param,
  ParseIntPipe,
  HttpException,
  HttpStatus,
  UseGuards,
} from '@nestjs/common';
import { ApiTags, ApiOperation, ApiParam, ApiBody } from '@nestjs/swagger';
import { User as UserDecorator } from '../common/decorators/user.decorator';
import { JwtAuthGuard } from '../auth/jwt-auth.guard';
import {
  JournalChantierService,
  ORG_ALLOWED_FIELDS,
  normalizeOrgType,
} from './journal-chantier.service';
import { CreateJournalChantierDto } from './dto/create-journal-chantier.dto';
import {
  UpdateStatusDto,
  UpdateJournalChantierDto,             // ✅ correct DTO for update
} from './dto/update-journal-chantier.dto';
import { JournalAdminGuard } from './journal-admin.guard';

@ApiTags('journal-chantier')
@UseGuards(JwtAuthGuard)
@Controller('journal-chantier')
export class JournalChantierController {
  constructor(
    private readonly journalChantierService: JournalChantierService,
  ) {}

  // ── POST /journal-chantier/project/:projectId ──────────────────────────

  @Post('project/:projectId')
  @ApiOperation({ summary: 'Create a new journal entry for a project' })
  @ApiParam({ name: 'projectId', type: 'number' })
  @ApiBody({ type: CreateJournalChantierDto })
  async create(
    @Param('projectId', ParseIntPipe) projectId: number,
    @Body()          dto : CreateJournalChantierDto,
    @UserDecorator() user: any,
  ) {
    const userId = user?.id ?? user?.userId ?? user?.user?.id;
    if (!userId) {
      throw new HttpException('Utilisateur non authentifié.', HttpStatus.UNAUTHORIZED);
    }

    const rawOrgType: string | undefined =
      user?.organization?.organismeType ??
      user?.organismeType ??
      user?.user?.organization?.organismeType;

    const orgType       = normalizeOrgType(rawOrgType);
    const allowedFields = orgType ? ORG_ALLOWED_FIELDS[orgType] : [];

    const filteredDto: any = {
      jour     : dto.jour,
      mois     : dto.mois,
      annee    : dto.annee,
      latitude : dto.latitude,
      longitude: dto.longitude,
    };

    for (const key of allowedFields) {
      if ((dto as any)[key] !== undefined) {
        filteredDto[key] = (dto as any)[key];
      }
    }

    return this.journalChantierService.create(projectId, filteredDto, user);
  }

  @Post('admin/project/:projectId')
  @UseGuards(JournalAdminGuard)
  @ApiOperation({ summary: 'Create a journal entry for a project as admin' })
  @ApiParam({ name: 'projectId', type: 'number' })
  @ApiBody({ type: CreateJournalChantierDto })
  async adminCreate(
    @Param('projectId', ParseIntPipe) projectId: number,
    @Body() dto: CreateJournalChantierDto,
    @UserDecorator() user: any,
  ) {
    return this.journalChantierService.adminCreate(projectId, dto, user);
  }

  // ── GET /journal-chantier/project/:projectId/today ─────────────────────

  @Get('project/:projectId/today')
  @ApiOperation({ summary: "Get or create today's journal for a project" })
  @ApiParam({ name: 'projectId', type: 'number' })
  async getOrCreateToday(
    @Param('projectId', ParseIntPipe) projectId: number,
    @UserDecorator() user: any,
  ) {
    return this.journalChantierService.getOrCreateToday(projectId, user);
  }

  // ── GET /journal-chantier/allowed-fields ───────────────────────────────

  @Get('allowed-fields')
  @ApiOperation({ summary: "Return editable fields for the caller's org type" })
  async getAllowedFields(@UserDecorator() user: any) {
    const rawOrgType: string | undefined =
      user?.organization?.organismeType ??
      user?.organismeType ??
      user?.user?.organization?.organismeType;

    const orgType = normalizeOrgType(rawOrgType);
    return {
      orgType      : orgType ?? null,
      allowedFields: orgType ? ORG_ALLOWED_FIELDS[orgType] : [],
    };
  }

  @Get()
  @ApiOperation({ summary: 'Get all journal entries' })
  findAll() {
    return this.journalChantierService.findAll();
  }

  // ── GET /journal-chantier/project/:projectId ───────────────────────────

  @Get('project/:projectId')
  @ApiOperation({ summary: 'Get all journal entries for a project' })
  @ApiParam({ name: 'projectId', type: 'number' })
  findAllByProject(@Param('projectId', ParseIntPipe) projectId: number) {
    return this.journalChantierService.findAllByProject(projectId);
  }

  // ── PATCH /journal-chantier/:id/status ─────────────────────────────────
  // ✅ MUST be declared BEFORE :id to avoid route conflict

  @Patch(':id/status')
  @UseGuards(JournalAdminGuard)
  @ApiOperation({ summary: 'Update journal status (admin)' })
  @ApiParam({ name: 'id', type: 'string' })
  @ApiBody({ type: UpdateStatusDto })
  async updateStatus(
    @Param('id')     id  : string,
    @Body()          dto : UpdateStatusDto,
    @UserDecorator() user: any,                              // ✅ added
  ) {
    const adminId = user?.id ?? user?.userId ?? user?.user?.id; // ✅ added
    const updated = await this.journalChantierService.updateStatus(id, dto, adminId);
    return {
      statusCode: 200,
      message:
        dto.status === 'ACTIVE'
          ? 'Journal activé avec succès.'
          : 'Journal verrouillé avec succès.',
      data: updated,
    };
  }

  @Patch(':id/verrouiller')
  @UseGuards(JournalAdminGuard)
  @ApiOperation({ summary: 'Verrouiller un journal (administrateur)' })
  @ApiParam({ name: 'id', type: 'string' })
  async verrouillerJournal(
    @Param('id') id: string,
    @UserDecorator() user: any,
  ) {
    const adminId = user?.id ?? user?.userId ?? user?.user?.id;
    const updated = await this.journalChantierService.lockJournal(id, adminId);
    return {
      statusCode: 200,
      message: 'Journal verrouillé avec succès.',
      data: updated,
    };
  }

  @Patch(':id/activer')
  @UseGuards(JournalAdminGuard)
  @ApiOperation({ summary: 'Activer un journal (administrateur)' })
  @ApiParam({ name: 'id', type: 'string' })
  async activerJournal(
    @Param('id') id: string,
    @UserDecorator() user: any,
  ) {
    const adminId = user?.id ?? user?.userId ?? user?.user?.id;
    const updated = await this.journalChantierService.unlockJournal(id, adminId);
    return {
      statusCode: 200,
      message: 'Journal activé avec succès.',
      data: updated,
    };
  }

  // ── PATCH /journal-chantier/:id/lock ───────────────────────────────────
  // ✅ MUST be declared BEFORE :id to avoid route conflict

  @Patch(':id/lock')
  @UseGuards(JournalAdminGuard)
  @ApiOperation({ summary: 'Lock a journal (admin — Verrouiller)' })
  @ApiParam({ name: 'id', type: 'string' })
  async lockJournal(
    @Param('id')     id  : string,
    @UserDecorator() user: any,
  ) {
    return this.verrouillerJournal(id, user);
  }

  // ── PATCH /journal-chantier/:id/unlock ─────────────────────────────────
  // ✅ MUST be declared BEFORE :id to avoid route conflict

  @Patch(':id/unlock')
  @UseGuards(JournalAdminGuard)
  @ApiOperation({ summary: 'Unlock a journal (admin — Activer)' })
  @ApiParam({ name: 'id', type: 'string' })
  async unlockJournal(
    @Param('id')     id  : string,
    @UserDecorator() user: any,
  ) {
    return this.activerJournal(id, user);
  }

  @Patch('admin/:id')
  @UseGuards(JournalAdminGuard)
  @ApiOperation({ summary: 'Partially update a journal entry as admin' })
  @ApiParam({ name: 'id', type: 'string' })
  async adminUpdate(
    @Param('id') id: string,
    @Body() dto: UpdateJournalChantierDto,
    @UserDecorator() user: any,
  ) {
    const updated = await this.journalChantierService.adminUpdate(id, dto, user);
    return { statusCode: 200, data: updated };
  }

  @Delete('admin/:id')
  @UseGuards(JournalAdminGuard)
  @ApiOperation({ summary: 'Delete a journal entry as admin' })
  @ApiParam({ name: 'id', type: 'string' })
  async adminRemove(@Param('id') id: string, @UserDecorator() user: any) {
    const deletedId = await this.journalChantierService.adminRemove(id, user);
    return { statusCode: 200, id: deletedId };
  }

  @Delete(':id')
  @ApiOperation({ summary: 'Delete a journal entry' })
  @ApiParam({ name: 'id', type: 'string' })
  async remove(@Param('id') id: string, @UserDecorator() user: any) {
    const deletedId = await this.journalChantierService.remove(id, user);
    return {
      statusCode: 200,
      message: 'Journal supprimé avec succès.',
      id: deletedId,
    };
  }

  // ── PATCH /journal-chantier/:id ────────────────────────────────────────
  // ✅ Wildcard — MUST be declared LAST

  @Patch(':id')
  @ApiOperation({ summary: 'Partially update an existing journal entry' })
  @ApiParam({ name: 'id', type: 'string' })
  async update(
    @Param('id')     id  : string,
    @Body()          dto : UpdateJournalChantierDto,         // ✅ fixed DTO
    @UserDecorator() user: any,
  ) {
    return this.journalChantierService.update(id, dto, user);
  }
}
