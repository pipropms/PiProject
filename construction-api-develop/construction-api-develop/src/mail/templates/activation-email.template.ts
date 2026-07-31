import { buildBaseEmailTemplate, paragraph } from './base-email.template';

export function buildActivationEmailTemplate(code: string): string {
  return buildBaseEmailTemplate({
    title: 'Bienvenue chez PI Project',
    previewText: "Votre code d'activation PI Project",
    contentHtml: [
      paragraph('Cher utilisateur,'),
      paragraph('Utilisez le code ci-dessous pour activer votre compte.'),
    ].join(''),
    code,
  });
}

export function buildResetPasswordEmailTemplate(code: string): string {
  return buildBaseEmailTemplate({
    title: 'Reinitialisation de mot de passe',
    previewText: 'Votre code de réinitialisation PI Project',
    contentHtml: [
      paragraph('Votre code de réinitialisation est disponible ci-dessous.'),
      paragraph(
        "Si vous n'êtes pas à l'origine de cette demande, ignorez cet email.",
      ),
    ].join(''),
    code,
  });
}
