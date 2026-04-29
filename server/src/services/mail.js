import nodemailer from 'nodemailer';

/** @type {import('nodemailer').Transporter | null} */
let transporter;
let cachedKey = '';

/**
 * Sends mail using **your Gmail account** (`GMAIL_USER` + `GMAIL_APP_PASSWORD`), or
 * generic SMTP if you set `SMTP_HOST` instead (e.g. Mailtrap).
 *
 * Gmail uses Google's mail servers with `service: 'gmail'` — you send **from your address**;
 * you only need a [Google App Password](https://myaccount.google.com/apppasswords) (not your normal login password).
 *
 * @returns {import('nodemailer').Transporter | null}
 */
export function getMailTransporter() {
  const gmailUser = (process.env.GMAIL_USER || '').trim();
  const gmailPass = (process.env.GMAIL_APP_PASSWORD || '').trim();
  const smtpHost = (process.env.SMTP_HOST || '').trim();

  const key = gmailUser && gmailPass ? `g:${gmailUser}` : smtpHost ? `s:${smtpHost}:${process.env.SMTP_USER || ''}` : '';

  if (!key) {
    transporter = null;
    cachedKey = '';
    return null;
  }

  if (cachedKey === key && transporter) {
    return transporter;
  }

  cachedKey = key;

  if (gmailUser && gmailPass) {
    transporter = nodemailer.createTransport({
      service: 'gmail',
      auth: { user: gmailUser, pass: gmailPass },
    });
    return transporter;
  }

  const port = Number(process.env.SMTP_PORT) || 587;
  const secure = process.env.SMTP_SECURE === 'true' || port === 465;
  const user = process.env.SMTP_USER;
  const pass = process.env.SMTP_PASS;

  transporter = nodemailer.createTransport({
    host: smtpHost,
    port,
    secure,
    auth: user ? { user, pass: pass ?? '' } : undefined,
  });

  return transporter;
}

/**
 * @param {{ to: string; resetUrl: string }} opts
 * @returns {Promise<{ sent: boolean; reason?: string }>}
 */
export async function sendPasswordResetEmail({ to, resetUrl }) {
  const transport = getMailTransporter();
  if (!transport) {
    console.warn(
      '[mail] Mail not configured. Set GMAIL_USER + GMAIL_APP_PASSWORD (your Gmail), or SMTP_HOST + SMTP_USER for another provider.'
    );
    return { sent: false, reason: 'mail_not_configured' };
  }

  const from =
    (process.env.GMAIL_FROM || process.env.SMTP_FROM || process.env.GMAIL_USER || process.env.SMTP_USER || '').trim();
  if (!from) {
    console.error('[mail] Set GMAIL_USER (or SMTP_FROM / SMTP_USER) for the From address.');
    return { sent: false, reason: 'from_not_set' };
  }

  const appName = process.env.APP_NAME || 'Notely AI';

  await transport.sendMail({
    from: `"${appName}" <${from}>`,
    to,
    subject: `Reset your ${appName} password`,
    text: [
      `You requested a password reset for ${appName}.`,
      '',
      `Open this link to choose a new password (valid for 1 hour):`,
      resetUrl,
      '',
      `If you did not request this, you can ignore this email.`,
    ].join('\n'),
    html: `
<!DOCTYPE html>
<html>
<head><meta charset="utf-8"></head>
<body style="font-family: system-ui, sans-serif; line-height: 1.5; color: #111;">
  <p>You requested a password reset for <strong>${escapeHtml(appName)}</strong>.</p>
  <p><a href="${escapeHtml(resetUrl)}" style="display:inline-block;padding:12px 20px;background:#A78BFA;color:#fff;text-decoration:none;border-radius:8px;font-weight:600;">Reset password</a></p>
  <p style="font-size:14px;color:#444;">Or copy this link into your browser:</p>
  <p style="font-size:12px;word-break:break-all;color:#6B46C1;">${escapeHtml(resetUrl)}</p>
  <p style="font-size:14px;color:#666;">This link expires in 1 hour. If you did not request a reset, you can ignore this email.</p>
</body>
</html>`,
  });

  return { sent: true };
}

function escapeHtml(s) {
  return String(s)
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;');
}
