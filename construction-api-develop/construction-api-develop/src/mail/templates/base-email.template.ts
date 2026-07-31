export type EmailInfoItem = {
  label: string;
  value: string | number | null | undefined;
};

export type BaseEmailTemplateOptions = {
  title: string;
  previewText?: string;
  contentHtml: string;
  buttonText?: string;
  buttonUrl?: string;
  code?: string;
  infoItems?: EmailInfoItem[];
  footerText?: string;
};

const brandColor = '#f18700';
const textColor = '#1f2937';
const mutedColor = '#6b7280';

export function escapeHtml(value: unknown): string {
  return String(value ?? '')
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#039;');
}

export function paragraph(text: string): string {
  return `<p style="margin:0 0 14px;color:${textColor};font-size:15px;line-height:1.65;">${escapeHtml(text)}</p>`;
}

export function normalizeEmailHtml(html: string): string {
  if (!html) return '';
  if (html.includes('data-pi-project-email="true"')) return html;

  const bodyMatch = html.match(/<body[^>]*>([\s\S]*?)<\/body>/i);
  return (bodyMatch?.[1] ?? html)
    .replace(/<!doctype[^>]*>/gi, '')
    .replace(/<\/?html[^>]*>/gi, '')
    .replace(/<head[\s\S]*?<\/head>/gi, '')
    .trim();
}

export function buildBaseEmailTemplate({
  title,
  previewText,
  contentHtml,
  buttonText,
  buttonUrl,
  code,
  infoItems,
  footerText,
}: BaseEmailTemplateOptions): string {
  const safeTitle = escapeHtml(title);
  const safePreview = escapeHtml(previewText ?? title);
  const safeFooter =
    footerText ??
    `© ${new Date().getFullYear()} PI Project. Tous droits réservés.`;
  const visibleInfoItems = (infoItems ?? []).filter(
    (item) =>
      item.value !== undefined && item.value !== null && item.value !== '',
  );

  const infoBlock =
    visibleInfoItems.length > 0
      ? `
        <table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="margin:22px 0;border-collapse:separate;border-spacing:0 8px;">
          ${visibleInfoItems
            .map(
              (item) => `
                <tr>
                  <td style="padding:12px 14px;background:#fff7ed;border:1px solid #fed7aa;border-radius:10px;">
                    <div style="font-size:12px;font-weight:700;color:${brandColor};text-transform:uppercase;letter-spacing:.02em;">${escapeHtml(item.label)}</div>
                    <div style="margin-top:4px;font-size:15px;font-weight:700;color:${textColor};">${escapeHtml(item.value)}</div>
                  </td>
                </tr>`,
            )
            .join('')}
        </table>`
      : '';

  const codeBlock = code
    ? `
      <div style="margin:24px 0;padding:18px 20px;background:#fff7ed;border:1px dashed ${brandColor};border-radius:14px;text-align:center;">
        <div style="font-size:12px;color:${mutedColor};font-weight:700;text-transform:uppercase;letter-spacing:.08em;">Code</div>
        <div style="margin-top:8px;font-size:30px;line-height:1;font-weight:800;color:${brandColor};letter-spacing:.12em;">${escapeHtml(code)}</div>
      </div>`
    : '';

  const buttonBlock =
    buttonText && buttonUrl
      ? `
        <div style="margin:26px 0;text-align:center;">
          <a href="${escapeHtml(buttonUrl)}" style="display:inline-block;background:${brandColor};color:#ffffff;text-decoration:none;font-weight:800;font-size:15px;padding:13px 24px;border-radius:999px;">
            ${escapeHtml(buttonText)}
          </a>
        </div>
        <p style="margin:0 0 18px;color:${mutedColor};font-size:12px;line-height:1.5;word-break:break-all;">
          Si le bouton ne fonctionne pas, utilisez ce lien : ${escapeHtml(buttonUrl)}
        </p>`
      : '';

  return `<!DOCTYPE html>
<html lang="fr" data-pi-project-email="true">
  <head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>${safeTitle}</title>
  </head>
  <body style="margin:0;padding:0;background:#f3f4f6;font-family:Arial,Helvetica,sans-serif;">
    <div style="display:none;max-height:0;overflow:hidden;color:transparent;opacity:0;">${safePreview}</div>
    <table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="background:#f3f4f6;padding:28px 12px;">
      <tr>
        <td align="center">
          <table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="max-width:640px;background:#ffffff;border-radius:20px;border:1px solid #e5e7eb;box-shadow:0 18px 45px rgba(15,23,42,.08);overflow:hidden;">
            <tr>
              <td style="padding:26px 28px 18px;text-align:center;background:#ffffff;">
                <div style="display:inline-block;width:48px;height:48px;line-height:48px;border-radius:16px;background:#fff7ed;color:${brandColor};font-size:24px;font-weight:900;">PI</div>
                <div style="margin-top:10px;font-size:18px;font-weight:900;color:${textColor};">PI Project</div>
              </td>
            </tr>
            <tr>
              <td style="padding:0 30px 30px;">
                <h1 style="margin:0 0 18px;color:${brandColor};font-size:25px;line-height:1.25;text-align:center;font-weight:900;">${safeTitle}</h1>
                <div style="color:${textColor};font-size:15px;line-height:1.65;">
                  ${contentHtml}
                </div>
                ${codeBlock}
                ${infoBlock}
                ${buttonBlock}
              </td>
            </tr>
            <tr>
              <td style="padding:20px 28px;background:#f9fafb;border-top:1px solid #e5e7eb;text-align:center;">
                <p style="margin:0;color:${mutedColor};font-size:12px;line-height:1.6;">${escapeHtml(safeFooter)}</p>
              </td>
            </tr>
          </table>
        </td>
      </tr>
    </table>
  </body>
</html>`;
}
