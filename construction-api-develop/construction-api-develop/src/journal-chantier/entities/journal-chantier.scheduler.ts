import { Injectable, Logger } from '@nestjs/common';
import { Cron } from '@nestjs/schedule';
import { MailService } from '../../mail/mail.service';
import { PrismaService } from '../../prisma/prisma.service';
import * as PDFDocument from 'pdfkit';
import axios from 'axios';
import { existsSync } from 'fs';
import { join } from 'path';

@Injectable()
export class JournalChantierScheduler {
  private readonly logger = new Logger(JournalChantierScheduler.name);

  constructor(
    private readonly prisma: PrismaService,
    private readonly mailService: MailService,
  ) {}

  @Cron('0 6 * * *', { timeZone: 'Africa/Tunis' })
  async createDailyJournals() {
    this.logger.log('⏰ 06:00 => Création automatique des journaux...');

    const { jour, mois, annee } = this.getTodayParts();

    const projects = await this.prisma.prismaClient.project.findMany({
      where: { isActive: true },
      select: {
        id: true,
        name: true,
        latitude: true,
        longitude: true,
      },
    });

    this.logger.log(`📦 Projects count = ${projects.length}`);

    const systemUser = await this.prisma.prismaClient.user.findFirst({
      where: { isAdmin: true },
      select: { id: true },
    });

    if (!systemUser) {
      this.logger.warn('⚠️ Aucun admin système trouvé.');
      return;
    }

    for (const project of projects) {
      const existing = await this.prisma.prismaClient.journalChantier.findFirst(
        {
          where: {
            projectId: project.id,
            jour,
            mois,
            annee,
          },
        },
      );

      if (existing) {
        if (existing.status !== 'ACTIVE') {
          await this.prisma.prismaClient.journalChantier.update({
            where: { id: existing.id },
            data: { status: 'ACTIVE' },
          });
        }

        this.logger.log(`ℹ️ Journal déjà existant pour projet=${project.id}`);
        continue;
      }

      const meteo = await this.getWeatherForProject(project);

      const journal = await this.prisma.prismaClient.journalChantier.create({
        data: {
          projectId: project.id,
          userId: systemUser.id,

          organizationId: null,
          organismeType: null,

          jour,
          mois,
          annee,
          status: 'ACTIVE',

          meteo,
          accidents: null,
          materiaux: null,
          essaisControle: null,
          experience: null,
          observations: null,
          approvisionnement: null,
          ressources: null,
          travaux: null,
          listeAssistants: null,
          listeEquipements: null,
          travauxTerminesOuEnCours: null,
          notesFluxTravail: null,
        },
      });

      this.logger.log(
        `✅ Journal ouvert automatiquement: ${journal.id}, projet=${project.id}, météo=${meteo}`,
      );
    }
  }
  @Cron('0 12 * * 1-6', { timeZone: 'Africa/Tunis' })
  async sendNoonReminderForEmptyJournals() {
    this.logger.log('⏰ 12:00 => Vérification journaux vides...');

    const { jour, mois, annee } = this.getTodayParts();

    const journals = await this.prisma.prismaClient.journalChantier.findMany({
      where: {
        jour,
        mois,
        annee,
        status: 'ACTIVE',
      },
      include: {
        project: true,
      },
    });

    for (const journal of journals) {
      const isEmpty =
        !journal.accidents &&
        !journal.materiaux &&
        !journal.ressources &&
        !journal.approvisionnement &&
        !journal.travaux &&
        !journal.essaisControle &&
        !journal.observations;

      if (!isEmpty) continue;

      this.logger.warn(
        `🔔 Reminder 12h journal vide projet=${journal.projectId}`,
      );
    }
  }
  @Cron('0 19 * * *', { timeZone: 'Africa/Tunis' })
  async lockDailyJournals() {
    this.logger.log('⏰ 19:00 => Verrouillage automatique des journaux...');

    const { jour, mois, annee } = this.getTodayParts();

    const journals = await this.prisma.prismaClient.journalChantier.findMany({
      where: {
        jour,
        mois,
        annee,
        status: 'ACTIVE',
      },
    });

    for (const journal of journals) {
      const isEmpty =
        !journal.accidents &&
        !journal.materiaux &&
        !journal.ressources &&
        !journal.approvisionnement &&
        !journal.travaux &&
        !journal.essaisControle &&
        !journal.observations;

      if (!isEmpty) continue;

      this.logger.warn(
        `🔔 Notification 19h journal toujours vide projet=${journal.projectId}`,
      );
    }

    if (journals.length === 0) {
      this.logger.log('Aucun journal actif à verrouiller.');
      return;
    }

    await this.prisma.prismaClient.journalChantier.updateMany({
      where: {
        id: { in: journals.map((journal) => journal.id) },
      },
      data: { status: 'LOCKED' },
    });

    this.logger.log(`Journaux verrouillés automatiquement: ${journals.length}`);
  }

  @Cron('5 19 * * *', { timeZone: 'Africa/Tunis' })
  async sendEveningJournals() {
    this.logger.log('⏰ 19:05 => Envoi automatique des journaux...');

    const { jour, mois, annee } = this.getTodayParts();

    const journals = await this.prisma.prismaClient.journalChantier.findMany({
      where: {
        jour,
        mois,
        annee,
        sentAt: null,
      },
      include: {
        project: true,
      },
    });

    for (const journal of journals) {
      try {
        const members = await this.prisma.prismaClient.userProject.findMany({
          where: { projectId: journal.projectId },
          include: { user: true },
        });

        const recipients = Array.from(
          new Set(
            members
              .map((m) => m.user?.email)
              .filter((e): e is string => !!e && e.includes('@')),
          ),
        );

        if (recipients.length === 0) {
          this.logger.warn(
            `⚠️ Aucun destinataire pour projet=${journal.projectId}`,
          );
          continue;
        }

        const projectName =
          journal.project?.name ?? `Projet ${journal.projectId}`;

        const safeProjectName = projectName.replace(/[^a-zA-Z0-9-_]/g, '_');

        const subject = `Journal de chantier – ${projectName} – ${journal.jour}/${journal.mois}/${journal.annee}`;
        const html = this.buildJournalHtml(journal);
        const pdfBuffer = await this.buildJournalPdf(journal);

        await this.mailService.sendEmail(recipients, subject, html, [
          {
            filename: `journal-chantier-${safeProjectName}-${journal.jour}-${journal.mois}-${journal.annee}.pdf`,
            content: pdfBuffer,
          },
        ]);

        await this.prisma.prismaClient.journalChantier.update({
          where: { id: journal.id },
          data: { sentAt: new Date() },
        });

        this.logger.log(
          `✅ Journal envoyé: ${journal.id}, destinataires=${recipients.length}`,
        );
      } catch (error) {
        this.logger.error(`❌ Erreur envoi journal ${journal.id}`, error);
      }
    }
  }

  private async getWeatherForProject(project: any): Promise<string> {
    try {
      if (!project.latitude || !project.longitude) {
        return 'Météo non disponible';
      }

      const url =
        `https://api.open-meteo.com/v1/forecast` +
        `?latitude=${project.latitude}` +
        `&longitude=${project.longitude}` +
        `&current_weather=true`;

      const response = await axios.get(url);
      const weather = response.data?.current_weather;

      if (!weather) {
        return 'Météo non disponible';
      }

      return `${weather.temperature}°C - Vent ${weather.windspeed} km/h`;
    } catch (error) {
      this.logger.error('❌ Erreur récupération météo', error);
      return 'Météo non disponible';
    }
  }

  private async sendJournalFillReminder(
    projectId: number,
    jour: number,
    mois: number,
    annee: number,
  ) {
    const project = await this.prisma.prismaClient.project.findUnique({
      where: { id: projectId },
      select: { name: true },
    });

    const projectName = project?.name ?? `Projet #${projectId}`;

    const members = await this.prisma.prismaClient.userProject.findMany({
      where: { projectId },
      select: {
        user: {
          select: {
            email: true,
          },
        },
      },
    });

    const recipients = Array.from(
      new Set(
        members
          .map((m) => m.user?.email)
          .filter((e): e is string => !!e && e.includes('@')),
      ),
    );

    if (recipients.length === 0) {
      this.logger.warn(`[Reminder] Aucun destinataire projet=${projectId}`);
      return;
    }

    const subject = `Journal de chantier – ${projectName} – ${jour}/${mois}/${annee}`;

    const html = `
      <div style="font-family: Arial, sans-serif">
        <p>Bonjour,</p>
        <p>
          Le journal de chantier du <b>${jour}/${mois}/${annee}</b>
          pour le projet <b>${projectName}</b> est ouvert.
        </p>
        <p>Merci de vous accéder à l’application pour le compléter.</p>
        <p>Cordialement,<br/>PI Project</p>
      </div>
    `;

    await this.mailService.sendSimpleEmail(recipients, subject, html);

    await this.prisma.prismaClient.journalChantier.updateMany({
      where: {
        projectId,
        jour,
        mois,
        annee,
        reminderSentAt: null,
      },
      data: {
        reminderSentAt: new Date(),
      },
    });

    this.logger.log(
      `📩 Reminder envoyé projet=${projectId}, users=${recipients.length}`,
    );
  }

  private getTodayParts() {
    const now = new Date();

    const tunisDate = new Date(
      now.toLocaleString('en-US', {
        timeZone: 'Africa/Tunis',
      }),
    );

    return {
      jour: tunisDate.getDate(),
      mois: tunisDate.getMonth() + 1,
      annee: tunisDate.getFullYear(),
    };
  }

  private buildJournalHtml(journal: any) {
    const safe = (v: any) => this.cleanValue(v);
    const projectName = journal.project?.name ?? `Projet #${journal.projectId}`;
    const dateStr = this.formatJournalDate(journal);

    return `
      <div style="font-family: Arial, sans-serif; color: #1f2937">
        <div style="border-bottom: 4px solid #f58220; padding-bottom: 14px; margin-bottom: 18px">
          <h1 style="margin: 0; color: #111827">PI Project</h1>
          <h2 style="margin: 4px 0 0; color: #f58220">Journal de Chantier</h2>
        </div>

        <p><b>Projet:</b> ${safe(projectName)}</p>
        <p><b>Date:</b> ${dateStr}</p>
        <p><b>Organisme / rôle:</b> ${safe(this.formatOrganismeType(journal.organismeType))}</p>

        <hr/>

        <p><b>Météo:</b> ${safe(journal.meteo)}</p>
        <p><b>Accidents:</b> ${safe(journal.accidents)}</p>
        <p><b>Matériaux:</b> ${safe(journal.materiaux)}</p>
        <p><b>Ressources:</b> ${safe(journal.ressources)}</p>
        <p><b>Approvisionnement:</b> ${safe(journal.approvisionnement)}</p>
        <p><b>Travaux:</b> ${safe(journal.travaux)}</p>
        <p><b>Essais de contrôle:</b> ${safe(journal.essaisControle)}</p>
        <p><b>Expérience:</b> ${safe(journal.experience)}</p>
        <p><b>Observations:</b> ${safe(journal.observations)}</p>
      </div>
    `;
  }

  private buildJournalPdf(journal: any): Promise<Buffer> {
    return new Promise((resolve, reject) => {
      const doc = new PDFDocument({
        size: 'A4',
        margin: 42,
        bufferPages: true,
      });

      const chunks: Uint8Array[] = [];

      doc.on('data', (chunk: Uint8Array) => chunks.push(chunk));
      doc.on('end', () => resolve(Buffer.concat(chunks)));
      doc.on('error', reject);

      const projectName =
        journal.project?.name ?? `Projet #${journal.projectId}`;
      const dateStr = this.formatJournalDate(journal);
      const generatedAt = new Date().toLocaleString('fr-FR', {
        timeZone: 'Africa/Tunis',
      });

      const style = {
        x: 42,
        width: doc.page.width - 84,
        pageBottom: doc.page.height - 72,
        primary: '#f58220',
        text: '#111827',
        muted: '#6b7280',
        lightGray: '#f3f4f6',
        border: '#e5e7eb',
      };

      this.drawPdfHeader(doc, journal, projectName, dateStr);
      this.drawWeatherCard(doc, this.parseWeather(journal.meteo), style);

      const sections = [
        ['Accidents', journal.accidents],
        ['Matériaux', journal.materiaux],
        ['Ressources', journal.ressources],
        ['Approvisionnement', journal.approvisionnement],
        ['Travaux', journal.travaux],
        ['Essais de contrôle', journal.essaisControle],
        ['Expérience', journal.experience],
        ['Observations', journal.observations],
      ];

      for (const [label, value] of sections) {
        this.drawSectionCard(doc, {
          ...style,
          title: label,
          value: this.cleanValue(value),
        });
      }

      this.drawPdfFooter(doc, generatedAt);

      doc.end();
    });
  }

  private drawPdfHeader(
    doc: any,
    journal: any,
    projectName: string,
    dateStr: string,
  ) {
    const logoPath = join(process.cwd(), 'assets', 'logo.png');
    const left = 42;
    const top = 34;

    if (existsSync(logoPath)) {
      doc.image(logoPath, left, top, { width: 46, height: 46 });
    } else {
      doc
        .roundedRect(left, top, 46, 46, 8)
        .fill('#f58220')
        .fillColor('#ffffff')
        .font('Helvetica-Bold')
        .fontSize(15)
        .text('PI', left, top + 15, { width: 46, align: 'center' });
    }

    doc
      .fillColor('#111827')
      .font('Helvetica-Bold')
      .fontSize(18)
      .text('PI Project', left + 62, top + 2);

    doc
      .fillColor('#f58220')
      .font('Helvetica-Bold')
      .fontSize(15)
      .text('Journal de Chantier', left + 62, top + 25);

    doc
      .fillColor('#111827')
      .font('Helvetica-Bold')
      .fontSize(12)
      .text(projectName, 356, top + 2, {
        width: 197,
        align: 'right',
      });

    doc
      .fillColor('#6b7280')
      .font('Helvetica')
      .fontSize(9)
      .text(`Date du journal : ${dateStr}`, 356, top + 22, {
        width: 197,
        align: 'right',
      })
      .text(
        `Organisme / rôle : ${this.cleanValue(
          this.formatOrganismeType(journal.organismeType),
        )}`,
        356,
        top + 38,
        {
          width: 197,
          align: 'right',
        },
      );

    doc
      .moveTo(left, 96)
      .lineTo(doc.page.width - left, 96)
      .lineWidth(3)
      .strokeColor('#f58220')
      .stroke();

    doc.y = 118;
  }

  private drawWeatherCard(
    doc: any,
    weather: { temperature: string; wind: string; state: string },
    style: {
      x: number;
      width: number;
      primary: string;
      text: string;
      muted: string;
      lightGray: string;
      border: string;
    },
  ) {
    const y = doc.y;
    const cardHeight = 78;
    const columnWidth = (style.width - 36) / 3;

    doc
      .roundedRect(style.x, y, style.width, cardHeight, 10)
      .fillAndStroke(style.lightGray, style.border);

    doc
      .fillColor(style.primary)
      .font('Helvetica-Bold')
      .fontSize(12)
      .text('Météo', style.x + 16, y + 13);

    const items = [
      ['Température', weather.temperature],
      ['Vent', weather.wind],
      ['État météo', weather.state],
    ];

    items.forEach(([label, value], index) => {
      const itemX = style.x + 16 + index * columnWidth;

      doc
        .fillColor(style.muted)
        .font('Helvetica-Bold')
        .fontSize(8)
        .text(label.toUpperCase(), itemX, y + 38, {
          width: columnWidth - 10,
        });

      doc
        .fillColor(style.text)
        .font('Helvetica')
        .fontSize(10)
        .text(value, itemX, y + 52, {
          width: columnWidth - 10,
          ellipsis: true,
        });
    });

    doc.y = y + cardHeight + 16;
  }

  private drawSectionCard(
    doc: any,
    options: {
      title: string;
      value: string;
      x: number;
      width: number;
      pageBottom: number;
      primary: string;
      text: string;
      muted: string;
      border: string;
    },
  ) {
    const contentWidth = options.width - 32;
    const textHeight = doc
      .font('Helvetica')
      .fontSize(10)
      .heightOfString(options.value, {
        width: contentWidth,
        lineGap: 3,
      });
    const height = Math.max(76, textHeight + 48);

    if (doc.y + height > options.pageBottom) {
      doc.addPage();
      doc.y = 42;
    }

    const y = doc.y;

    doc
      .roundedRect(options.x, y, options.width, height, 8)
      .fillAndStroke('#ffffff', options.border);

    doc.roundedRect(options.x, y, 5, height, 2).fill(options.primary);

    doc
      .fillColor(options.text)
      .font('Helvetica-Bold')
      .fontSize(12)
      .text(options.title, options.x + 16, y + 14, {
        width: contentWidth,
      });

    doc
      .fillColor(
        options.value === 'Non renseigné' ? options.muted : options.text,
      )
      .font('Helvetica')
      .fontSize(10)
      .text(options.value, options.x + 16, y + 35, {
        width: contentWidth,
        lineGap: 3,
      });

    doc.y = y + height + 12;
  }

  private drawPdfFooter(doc: any, generatedAt: string) {
    const range = doc.bufferedPageRange();
    const total = range.count;

    for (let i = range.start; i < range.start + range.count; i++) {
      doc.switchToPage(i);

      const pageNumber = i - range.start + 1;
      const y = doc.page.height - 44;

      doc
        .moveTo(42, y - 10)
        .lineTo(doc.page.width - 42, y - 10)
        .lineWidth(0.8)
        .strokeColor('#e5e7eb')
        .stroke();

      doc
        .fillColor('#6b7280')
        .font('Helvetica')
        .fontSize(8)
        .text(`Généré automatiquement le ${generatedAt}`, 42, y, {
          width: 230,
        })
        .font('Helvetica-Bold')
        .text('PI Project', 272, y, {
          width: 90,
          align: 'center',
        })
        .font('Helvetica')
        .text(`Page ${pageNumber}/${total}`, 420, y, {
          width: 133,
          align: 'right',
        });
    }
  }

  private cleanValue(value: any): string {
    if (value === null || value === undefined) return 'Non renseigné';

    const text = String(value).trim();
    return text.length === 0 || text === '-' ? 'Non renseigné' : text;
  }

  private formatJournalDate(journal: any): string {
    return `${String(journal.jour).padStart(2, '0')}/${String(
      journal.mois,
    ).padStart(2, '0')}/${journal.annee}`;
  }

  private formatOrganismeType(value?: string | null): string {
    switch (value) {
      case 'bureau_controle':
        return 'Bureau de contrôle';
      case 'bureau_etude':
        return "Bureau d'étude";
      case 'entreprise_execution':
        return "Entreprise d'exécution";
      default:
        return value ?? '';
    }
  }

  private parseWeather(raw: any): {
    temperature: string;
    wind: string;
    state: string;
  } {
    const text = this.cleanValue(raw);
    if (text === 'Non renseigné') {
      return {
        temperature: 'Non renseigné',
        wind: 'Non renseigné',
        state: 'Non renseigné',
      };
    }

    const temperature = text.match(
      /(?:Temp[ée]rature\s*:\s*)?(-?\d+(?:[.,]\d+)?)\s*°?C/i,
    )?.[1];
    const wind = text.match(/Vent\s*:?\s*(-?\d+(?:[.,]\d+)?)\s*km\/?h/i)?.[1];
    const weatherCode = text.match(
      /Code\s*m[ée]t[ée]o\s*:\s*([A-Za-z0-9_-]+)/i,
    )?.[1];

    return {
      temperature: temperature ? `${temperature.replace(',', '.')} °C` : text,
      wind: wind ? `${wind.replace(',', '.')} km/h` : 'Non renseigné',
      state: weatherCode ? `Code météo ${weatherCode}` : text,
    };
  }

  private buildJournalHtmlLegacy(journal: any) {
    const safe = (v: any) =>
      v === null || v === undefined || v === '' ? '-' : v;

    return `
      <div style="font-family: Arial, sans-serif">
        <h2>Journal de chantier</h2>

        <p><b>Projet:</b> ${safe(journal.project?.name)}</p>
        <p><b>Date:</b> ${journal.jour}/${journal.mois}/${journal.annee}</p>
        <hr/>

        <p><b>Météo:</b> ${safe(journal.meteo)}</p>
        <p><b>Accidents:</b> ${safe(journal.accidents)}</p>
        <p><b>Matériaux:</b> ${safe(journal.materiaux)}</p>
        <p><b>Ressources:</b> ${safe(journal.ressources)}</p>
        <p><b>Approvisionnement:</b> ${safe(journal.approvisionnement)}</p>
        <p><b>Travaux:</b> ${safe(journal.travaux)}</p>
        <p><b>Essais de contrôle:</b> ${safe(journal.essaisControle)}</p>
        <p><b>Expérience:</b> ${safe(journal.experience)}</p>
        <p><b>Observations:</b> ${safe(journal.observations)}</p>
      </div>
    `;
  }

  private buildJournalPdfLegacy(journal: any): Promise<Buffer> {
    return new Promise((resolve, reject) => {
      const doc = new PDFDocument({
        size: 'A4',
        margin: 50,
      });

      const chunks: Uint8Array[] = [];

      doc.on('data', (chunk: Uint8Array) => chunks.push(chunk));
      doc.on('end', () => resolve(Buffer.concat(chunks)));
      doc.on('error', reject);

      const safe = (v: any) =>
        v === null || v === undefined || v === '' ? '-' : String(v);

      const projectName =
        journal.project?.name ?? `Projet #${journal.projectId}`;

      const dateStr = `${String(journal.jour).padStart(2, '0')}/${String(
        journal.mois,
      ).padStart(2, '0')}/${journal.annee}`;

      doc
        .fontSize(22)
        .font('Helvetica-Bold')
        .text('Journal de Chantier', { align: 'center' });

      doc.moveDown(0.4);

      doc.fontSize(14).font('Helvetica').text(projectName, {
        align: 'center',
      });

      doc.moveDown(0.2);

      doc.fontSize(12).text(`Date : ${dateStr}`, {
        align: 'center',
      });

      doc.moveDown(1);

      const sections = [
        ['Météo', journal.meteo],
        ['Accidents', journal.accidents],
        ['Matériaux', journal.materiaux],
        ['Ressources', journal.ressources],
        ['Approvisionnement', journal.approvisionnement],
        ['Travaux', journal.travaux],
        ['Essais de contrôle', journal.essaisControle],
        ['Expérience', journal.experience],
        ['Observations', journal.observations],
      ];

      for (const [label, value] of sections) {
        doc.fontSize(13).font('Helvetica-Bold').text(label);
        doc.fontSize(11).font('Helvetica').text(safe(value), {
          indent: 10,
        });
        doc.moveDown(0.6);
      }

      doc.moveDown(1);

      doc.fontSize(9).text(
        `Généré automatiquement le ${new Date().toLocaleString('fr-FR', {
          timeZone: 'Africa/Tunis',
        })} — PI Project`,
        { align: 'center' },
      );

      doc.end();
    });
  }
}
