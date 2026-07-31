import { buildBaseEmailTemplate, paragraph } from './base-email.template';

export function buildJournalEmailTemplate(options: {
  title: string;
  summaryHtml: string;
  footerText?: string;
}): string {
  return buildBaseEmailTemplate({
    title: options.title,
    previewText: 'Résumé du journal de chantier',
    contentHtml:
      options.summaryHtml ||
      paragraph('Veuillez consulter le résumé ci-joint.'),
    footerText: options.footerText,
  });
}
