import {
  buildBaseEmailTemplate,
  EmailInfoItem,
  normalizeEmailHtml,
  paragraph,
} from './base-email.template';

export function buildNotificationEmailTemplate(options: {
  title: string;
  messageHtml?: string;
  messageText?: string;
  buttonText?: string;
  buttonUrl?: string;
  infoItems?: EmailInfoItem[];
}): string {
  return buildBaseEmailTemplate({
    title: options.title,
    previewText: options.messageText ?? options.title,
    contentHtml: options.messageHtml
      ? normalizeEmailHtml(options.messageHtml)
      : paragraph(options.messageText ?? ''),
    buttonText: options.buttonText,
    buttonUrl: options.buttonUrl,
    infoItems: options.infoItems,
  });
}

export function buildAlertEmailTemplate(options: {
  title: string;
  message: string;
  infoItems?: EmailInfoItem[];
}): string {
  return buildBaseEmailTemplate({
    title: options.title,
    previewText: options.message,
    contentHtml: paragraph(options.message),
    infoItems: options.infoItems,
  });
}
