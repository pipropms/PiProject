import { Injectable, Logger } from '@nestjs/common';
import { format } from 'date-fns';
import { fr } from 'date-fns/locale';
import * as fs from 'fs';
import axios, { AxiosError } from 'axios';
import {
  buildActivationEmailTemplate,
  buildResetPasswordEmailTemplate,
} from './templates/activation-email.template';
import {
  buildEventInvitationEmailTemplate,
  buildInvitationEmailTemplate,
  buildProjectInvitationEmailTemplate,
} from './templates/invitation-email.template';
import {
  buildAlertEmailTemplate,
  buildNotificationEmailTemplate,
} from './templates/notification-email.template';
import {
  buildBaseEmailTemplate,
  normalizeEmailHtml,
  paragraph,
} from './templates/base-email.template';

type AttachmentInput = { filename: string; content?: Buffer; path?: string };

@Injectable()
export class MailService {
  private readonly logger = new Logger(MailService.name);

  private readonly apiUrl = 'https://api.brevo.com/v3/smtp/email';
  private readonly apiKey: string;
  private readonly fromEmail: string;
  private readonly fromName: string;
  private readonly timeoutMs: number;

  constructor() {
    this.apiKey = process.env.BREVO_API_KEY ?? '';
    this.fromEmail = process.env.BREVO_FROM_EMAIL ?? '';
    this.fromName = process.env.BREVO_FROM_NAME ?? '';
    this.timeoutMs = Number(process.env.BREVO_TIMEOUT_MS ?? 30000);

    this.logger.log(
      `Brevo config loaded: apiKey=${this.apiKey ? 'OK' : 'MISSING'}, fromEmail=${this.fromEmail || 'MISSING'}, fromName=${this.fromName || 'MISSING'}`,
    );

    if (this.apiKey) {
      this.logger.log(`Brevo API key prefix: ${this.apiKey.slice(0, 12)}...`);
    }
  }

  private assertBrevoConfig() {
    if (!this.apiKey) {
      throw new Error('BREVO_API_KEY is missing (check .env and ConfigModule)');
    }
    if (!this.fromEmail) {
      throw new Error('BREVO_FROM_EMAIL is missing (check .env)');
    }
    if (!this.fromName) {
      throw new Error('BREVO_FROM_NAME is missing (check .env)');
    }
  }

  private buildBrandedEmail(subject: string, html: string): string {
    if (html.includes('data-pi-project-email="true"')) {
      return html;
    }

    return buildBaseEmailTemplate({
      title: subject,
      previewText: subject,
      contentHtml: normalizeEmailHtml(html),
    });
  }

  async sendCompanyInvitation(
    email: string,
    inviteLink: string,
    name: string,
    inviterName: string,
    membershipName: string,
    appStoreUrl: string,
    playStoreUrl: string,
    inviteToken: string,
  ): Promise<boolean> {
    const htmlContent = buildInvitationEmailTemplate({
      title: 'Invitation à rejoindre PI Project',
      intro: `Bonjour ${name || 'utilisateur'}, ${inviterName || 'Un administrateur'} vous a invité à rejoindre ${membershipName || 'votre espace'} sur PI Project.`,
      buttonText: 'Télécharger l’application',
      buttonUrl:
        'https://github.com/ilefneji/pipropmsapk/releases/download/v1.0.0/app-release.apk',
      infoItems: [{ label: 'Espace', value: membershipName || 'PI Project' }],
    });

    return this.sendSimpleEmail(
      email,
      'Invitation à rejoindre PI Project',
      htmlContent,
    );
  }

  async sendAdminPromotionEmail(
    email: string,
    fullName?: string,
  ): Promise<boolean> {
    const displayName = fullName?.trim() || 'utilisateur';
    const htmlContent = buildNotificationEmailTemplate({
      title: 'Acces administrateur accorde',
      messageText: `Bonjour ${displayName}, votre compte vient d'être promu administrateur. Vous avez désormais accès au tableau de bord client.`,
    });

    return this.sendSimpleEmail(
      email,
      'Accès administrateur accordé',
      htmlContent,
    );
  }

  async sendEmail(
    to: string | string[],
    subject: string,
    html: string,
    attachments?: AttachmentInput[],
    excludeEmail?: string,
  ): Promise<boolean> {
    this.assertBrevoConfig();

    const recipients = Array.isArray(to) ? to : [to];
    const filteredRecipients = excludeEmail
      ? recipients.filter((email) => email !== excludeEmail)
      : recipients;

    if (filteredRecipients.length === 0) {
      this.logger.warn(
        'No recipients after filtering, email will not be sent.',
      );
      return false;
    }

    const toArray = filteredRecipients.map((email) => ({
      email,
      name: email.includes('@') ? email.split('@')[0] : email,
    }));

    const payload: any = {
      sender: {
        name: this.fromName,
        email: this.fromEmail,
      },
      to: toArray,
      subject,
      htmlContent: this.buildBrandedEmail(subject, html),
    };

    if (attachments && attachments.length > 0) {
      payload.attachment = attachments
        .map((attachment) => {
          if (attachment.content) {
            return {
              name: attachment.filename,
              content: attachment.content.toString('base64'),
            };
          }

          if (attachment.path) {
            if (!fs.existsSync(attachment.path)) {
              this.logger.error(
                `Attachment file not found: ${attachment.path}`,
              );
              throw new Error(`Attachment not found: ${attachment.path}`);
            }

            const content = fs.readFileSync(attachment.path);

            return {
              name: attachment.filename,
              content: content.toString('base64'),
            };
          }

          return null;
        })
        .filter(Boolean);
    }

    try {
      const response = await axios.post(this.apiUrl, payload, {
        headers: {
          accept: 'application/json',
          'api-key': this.apiKey,
          'content-type': 'application/json',
        },
        timeout: this.timeoutMs,
      });

      this.logger.log(
        `Email sent successfully to=${filteredRecipients.join(', ')} subject="${subject}"`,
      );
      this.logger.debug(`Brevo response: ${JSON.stringify(response.data)}`);

      return true;
    } catch (err) {
      const error = err as AxiosError<any>;

      const status = error.response?.status;
      const data = error.response?.data;
      const headers = error.response?.headers;
      const msg = error.message;

      this.logger.error(
        `Brevo sendEmail failed: status=${status ?? 'NO_STATUS'} message=${msg}`,
      );

      if (data) {
        this.logger.error(`Brevo error data: ${JSON.stringify(data)}`);
      }

      if (headers) {
        this.logger.debug(`Brevo response headers: ${JSON.stringify(headers)}`);
      }

      throw new Error(
        `Brevo send failed (${status ?? 'no-status'}): ${JSON.stringify(
          data ?? { message: msg },
        )}`,
      );
    }
  }

  async sendSimpleEmail(
    to: string | string[],
    subject: string,
    html: string,
    excludeEmail?: string,
  ): Promise<boolean> {
    this.assertBrevoConfig();

    const recipients = Array.isArray(to) ? to : [to];
    const filteredRecipients = excludeEmail
      ? recipients.filter((email) => email !== excludeEmail)
      : recipients;

    if (filteredRecipients.length === 0) {
      this.logger.warn(
        'No recipients after filtering, email will not be sent.',
      );
      return false;
    }

    const toArray = filteredRecipients.map((email) => ({
      email,
      name: email.includes('@') ? email.split('@')[0] : email,
    }));

    const payload: any = {
      sender: {
        name: this.fromName,
        email: this.fromEmail,
      },
      to: toArray,
      subject,
      htmlContent: this.buildBrandedEmail(subject, html),
    };

    try {
      const response = await axios.post(this.apiUrl, payload, {
        headers: {
          accept: 'application/json',
          'api-key': this.apiKey,
          'content-type': 'application/json',
        },
        timeout: 15000,
      });

      this.logger.log(
        `Simple email sent successfully to=${filteredRecipients.join(', ')} subject="${subject}"`,
      );
      this.logger.debug(`Brevo response: ${JSON.stringify(response.data)}`);

      return true;
    } catch (err) {
      const error = err as AxiosError<any>;

      const status = error.response?.status;
      const data = error.response?.data;
      const msg = error.message;

      this.logger.error(
        `Brevo simpleEmail failed: status=${status ?? 'NO_STATUS'} message=${msg}`,
      );

      if (data) {
        this.logger.error(`Brevo error data: ${JSON.stringify(data)}`);
      }

      throw new Error(
        `Brevo simpleEmail failed (${status ?? 'no-status'}): ${JSON.stringify(
          data ?? { message: msg },
        )}`,
      );
    }
  }

  async sendActivationCode(email: string, activationCode: string) {
    return this.sendEmail(
      email,
      "Votre Code d'Activation",
      buildActivationEmailTemplate(activationCode),
    );
  }

  async sendResetPasswordCode(email: string, resetCode: string) {
    return this.sendEmail(
      email,
      'Réinitialisation de Mot de Passe',
      buildResetPasswordEmailTemplate(resetCode),
    );
  }

  async sendInvitationEmail(
    email: string,
    inviteLink: string,
  ): Promise<boolean> {
    const htmlContent = buildInvitationEmailTemplate({
      title: 'Invitation à rejoindre PI Project',
      intro:
        "Vous avez été invité à rejoindre PI Project. Cliquez sur le bouton ci-dessous pour ouvrir l'application et terminer votre inscription.",
      buttonText: "Ouvrir l'application",
      buttonUrl: inviteLink,
    });

    return this.sendSimpleEmail(
      email,
      'Invitation à rejoindre PI Project',
      htmlContent,
    );
  }

  async sendEventInvitation(
    recipientEmails: string[],
    event: any,
    inviterName: string,
  ) {
    const eventDate = format(new Date(event.date), 'EEEE d MMMM yyyy', {
      locale: fr,
    });

    return this.sendEmail(
      recipientEmails,
      `Invitation à l'événement: ${event.name}`,
      buildEventInvitationEmailTemplate({
        eventName: event.name,
        inviterName,
        date: eventDate,
        startHour: event.startHour,
        endHour: event.endHour,
        zone: event.zone,
      }),
    );
  }

  async sendProjectInvitation(
    recipientEmails: string[],
    project: any,
    userNames: any[],
  ) {
    const formattedStartDate = format(
      new Date(project.startDate),
      'd MMMM yyyy',
      {
        locale: fr,
      },
    );
    const formattedEndDate = format(new Date(project.endDate), 'd MMMM yyyy', {
      locale: fr,
    });

    return this.sendEmail(
      recipientEmails,
      `Invitation à rejoindre le projet: ${project.name}`,
      buildProjectInvitationEmailTemplate({
        project,
        participants: userNames
          .map((n) => `${n.firstname} ${n.lastname}`)
          .join(', '),
        startDate: formattedStartDate,
        endDate: formattedEndDate,
      }),
    );
  }

  async sendPvNotification(recipientEmails: string[], pdfBuffer: Buffer) {
    return this.sendEmail(
      recipientEmails,
      'Notification du PV',
      buildNotificationEmailTemplate({
        title: 'Notification du PV',
        messageText: 'Veuillez trouver le Procès-Verbal en pièce jointe.',
        infoItems: [{ label: 'Pièce jointe', value: 'PV.pdf' }],
      }),
      [{ filename: 'PV.pdf', content: pdfBuffer }],
    );
  }

  async sendErrorNotification(logPath: string) {
    return this.sendEmail(
      process.env.ERROR_EMAIL ?? 'error_notifications@example.com',
      'Backend System Issue Notification',
      buildAlertEmailTemplate({
        title: 'Backend System Issue Notification',
        message:
          'Problème détecté sur le backend. Voir le log en pièce jointe.',
        infoItems: [{ label: 'Pièce jointe', value: 'application.log' }],
      }),
      [{ filename: 'application.log', path: logPath }],
    );
  }

  async sendSubscriptionCode(
    email: string,
    projectName: string,
    subscriptionCode: string,
    numberOfMembers: number,
  ) {
    return this.sendEmail(
      email,
      `Code d'Abonnement pour ${projectName}`,
      buildBaseEmailTemplate({
        title: `Code d'Abonnement - ${projectName}`,
        previewText: `Code d'abonnement pour ${projectName}`,
        contentHtml: paragraph('Voici votre code d’abonnement.'),
        code: subscriptionCode,
        infoItems: [
          { label: 'Membres autorisés', value: numberOfMembers },
          {
            label: 'Date',
            value: format(new Date(), 'd MMMM yyyy', { locale: fr }),
          },
        ],
      }),
    );
  }

  async sendSubscriptionCodeUsageNotification(
    email: string,
    projectName: string,
    subscriptionCode: string,
    usedBy: string,
    remainingUses?: number,
  ) {
    return this.sendEmail(
      email,
      `Utilisation du Code d'Abonnement - ${projectName}`,
      buildNotificationEmailTemplate({
        title: `Utilisation du Code - ${projectName}`,
        messageText: 'Un code d’abonnement a été utilisé.',
        infoItems: [
          { label: 'Code', value: subscriptionCode },
          { label: 'Utilisé par', value: usedBy },
          {
            label: 'Date',
            value: format(new Date(), 'd MMMM yyyy à HH:mm', { locale: fr }),
          },
          { label: 'Utilisations restantes', value: remainingUses },
        ],
      }),
    );
  }

  async sendSubscriptionPaymentReminder(
    email: string,
    companyName: string,
    periodEnd: Date,
    paymentLink: string,
  ) {
    const formattedEndDate = format(new Date(periodEnd), 'd MMMM yyyy', {
      locale: fr,
    });

    return this.sendEmail(
      email,
      'Votre abonnement arrive a echeance',
      buildNotificationEmailTemplate({
        title: `Renouvellement d'abonnement - ${companyName}`,
        messageText: `Votre abonnement arrive à échéance le ${formattedEndDate}. Merci d'effectuer le paiement pour continuer à utiliser le service.`,
        buttonText: 'Payer maintenant',
        buttonUrl: paymentLink,
        infoItems: [{ label: 'Échéance', value: formattedEndDate }],
      }),
    );
  }
}
