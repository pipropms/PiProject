import {
  buildBaseEmailTemplate,
  EmailInfoItem,
  paragraph,
} from './base-email.template';

export function buildInvitationEmailTemplate(options: {
  title: string;
  intro: string;
  buttonText?: string;
  buttonUrl?: string;
  infoItems?: EmailInfoItem[];
}): string {
  return buildBaseEmailTemplate({
    title: options.title,
    previewText: options.intro,
    contentHtml: paragraph(options.intro),
    buttonText: options.buttonText,
    buttonUrl: options.buttonUrl,
    infoItems: options.infoItems,
  });
}

export function buildEventInvitationEmailTemplate(options: {
  eventName: string;
  inviterName: string;
  date: string;
  startHour: string;
  endHour: string;
  zone?: string;
}): string {
  return buildBaseEmailTemplate({
    title: `Invitation à l'événement: ${options.eventName}`,
    previewText: `Vous êtes invité à participer à ${options.eventName}`,
    contentHtml: paragraph(
      `Vous êtes invité à participer à l'événement ${options.eventName}.`,
    ),
    infoItems: [
      { label: 'Invité par', value: options.inviterName },
      { label: 'Date', value: options.date },
      { label: 'Heure', value: `de ${options.startHour} à ${options.endHour}` },
      { label: 'Lieu', value: options.zone || 'Non spécifié' },
    ],
  });
}

export function buildProjectInvitationEmailTemplate(options: {
  project: any;
  participants: string;
  startDate: string;
  endDate: string;
}): string {
  const project = options.project;

  return buildBaseEmailTemplate({
    title: `Invitation à rejoindre le projet: ${project.name}`,
    previewText: `Invitation au projet ${project.name}`,
    contentHtml: paragraph(
      `Vous avez été invité à rejoindre le projet ${project.name}.`,
    ),
    buttonText: 'Rejoindre le projet',
    buttonUrl: project.projectLink,
    infoItems: [
      { label: 'Participants', value: options.participants },
      { label: 'Description', value: project.description },
      { label: 'Budget', value: project.budget ? `${project.budget} TND` : '' },
      { label: 'Localisation', value: project.localisation },
      {
        label: 'Délais',
        value: `${project.delai ?? ''} ${project.delai_unity ?? ''}`,
      },
      {
        label: 'Dates',
        value: `Du ${options.startDate} au ${options.endDate}`,
      },
    ],
  });
}
