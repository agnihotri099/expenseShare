// Branded transactional emails with a real call-to-action button.
//
// Firebase Auth's built-in emails are fixed server-side templates (a plain
// link). We build the action link with the Admin SDK and send our own HTML,
// so the user gets a button. Inline styles + table layout because email
// clients ignore <style> blocks and flexbox.
//
// Palette is DESIGN.md's: royal #3158A8 button, ink #142235 text, slate
// #526477 secondary text, mist #F3F7FB page, night #101820 header band,
// cyan #36C5F3 rule (decorative only, never under text).

const COLORS = {
  royal: '#3158A8',
  ink: '#142235',
  slate: '#526477',
  mist: '#F3F7FB',
  night: '#101820',
  cyan: '#36C5F3',
  border: '#DCE6EF',
  light: '#96C4E9',
};

function escapeHtml(value) {
  return String(value ?? '')
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#39;');
}

/// Only https links may become a button target (defence in depth: the link is
/// generated server-side, but never emit javascript:/data: URLs into an email).
function safeUrl(url) {
  const value = String(url ?? '');
  if (!/^https:\/\/[^\s"'<>]+$/i.test(value)) throw new Error('Refusing to build an email with a non-https link.');
  return value;
}

/// Returns { subject, html, text } for an email with one primary button.
function buildActionEmail({ subject, preheader, heading, greeting, paragraphs, buttonLabel, url, footnote }) {
  const href = escapeHtml(safeUrl(url));
  const body = (paragraphs || [])
    .map((p) => `<p style="margin:0 0 16px;font-size:16px;line-height:24px;color:${COLORS.ink};">${escapeHtml(p)}</p>`)
    .join('');
  const html = `<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<meta name="color-scheme" content="light">
<title>${escapeHtml(subject)}</title>
</head>
<body style="margin:0;padding:0;background:${COLORS.mist};">
<div style="display:none;max-height:0;overflow:hidden;opacity:0;color:transparent;">${escapeHtml(preheader || '')}</div>
<table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" style="background:${COLORS.mist};">
  <tr><td align="center" style="padding:24px 12px;">
    <table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" style="max-width:520px;background:#ffffff;border:1px solid ${COLORS.border};border-radius:8px;overflow:hidden;font-family:-apple-system,'Segoe UI',Roboto,Helvetica,Arial,sans-serif;">
      <tr><td style="background:${COLORS.night};padding:28px 32px 24px;">
        <div style="font-size:34px;line-height:36px;font-weight:800;letter-spacing:-1px;color:#ffffff;">Split.</div>
        <div style="margin-top:6px;font-size:14px;line-height:20px;color:${COLORS.light};">Shared expenses, settled.</div>
      </td></tr>
      <tr><td style="height:4px;line-height:4px;font-size:0;background:${COLORS.cyan};">&nbsp;</td></tr>
      <tr><td style="padding:32px;">
        <h1 style="margin:0 0 16px;font-size:24px;line-height:30px;font-weight:800;color:${COLORS.ink};">${escapeHtml(heading)}</h1>
        <p style="margin:0 0 16px;font-size:16px;line-height:24px;color:${COLORS.ink};">${escapeHtml(greeting)}</p>
        ${body}
        <table role="presentation" cellpadding="0" cellspacing="0" border="0" style="margin:24px 0;">
          <tr><td align="center" bgcolor="${COLORS.royal}" style="border-radius:8px;background:${COLORS.royal};">
            <a href="${href}" target="_blank" rel="noopener" style="display:inline-block;padding:16px 32px;font-size:16px;line-height:20px;font-weight:700;color:#ffffff;text-decoration:none;border-radius:8px;">${escapeHtml(buttonLabel)}</a>
          </td></tr>
        </table>
        <p style="margin:0 0 8px;font-size:13px;line-height:20px;color:${COLORS.slate};">${escapeHtml(footnote)}</p>
        <p style="margin:16px 0 0;font-size:12px;line-height:18px;color:${COLORS.slate};">Button not working? Copy and paste this link into your browser:<br><a href="${href}" style="color:${COLORS.royal};word-break:break-all;">${href}</a></p>
      </td></tr>
    </table>
    <p style="margin:16px 0 0;font-size:12px;line-height:18px;color:${COLORS.slate};font-family:-apple-system,'Segoe UI',Roboto,Helvetica,Arial,sans-serif;">Sent by ExpenseShare. You received this because of an action on your account.</p>
  </td></tr>
</table>
</body>
</html>`;
  const text = [heading, '', greeting, '', ...(paragraphs || []), '', `${buttonLabel}: ${safeUrl(url)}`, '', footnote].join('\n');
  return { subject, html, text };
}

function firstName(displayName) {
  const name = String(displayName ?? '').trim().split(/\s+/)[0];
  return name ? name.slice(0, 40) : '';
}

function passwordResetEmail({ displayName, url }) {
  const name = firstName(displayName);
  return buildActionEmail({
    subject: 'Reset your ExpenseShare password',
    preheader: 'Tap the button to choose a new password.',
    heading: 'Reset your password',
    greeting: name ? `Hi ${name},` : 'Hi,',
    paragraphs: ['We received a request to reset the password for your ExpenseShare account. Tap the button below to choose a new one.'],
    buttonLabel: 'Reset password',
    url,
    footnote: "If you didn't ask for this, you can safely ignore this email. Your password won't change until you use the button above.",
  });
}

function verificationEmail({ displayName, url }) {
  const name = firstName(displayName);
  return buildActionEmail({
    subject: 'Verify your email for ExpenseShare',
    preheader: 'Confirm your email address to finish setting up your account.',
    heading: 'Verify your email',
    greeting: name ? `Hi ${name},` : 'Hi,',
    paragraphs: ['Welcome to ExpenseShare! Confirm your email address to finish setting up your account.'],
    buttonLabel: 'Verify email',
    url,
    footnote: "If you didn't create an ExpenseShare account, you can safely ignore this email.",
  });
}

module.exports = { buildActionEmail, passwordResetEmail, verificationEmail, escapeHtml, safeUrl };
