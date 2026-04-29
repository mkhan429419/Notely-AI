import jwt from 'jsonwebtoken';
import { validationResult } from 'express-validator';
import { User } from '../models/User.js';
import { hashPassword, verifyPassword } from '../utils/password.js';
import { generateResetToken, hashResetToken } from '../utils/tokens.js';
import { sendPasswordResetEmail } from '../services/mail.js';

function signJwt(userId) {
  const secret = process.env.JWT_SECRET;
  if (!secret) throw new Error('JWT_SECRET is not set');
  const expiresIn = process.env.JWT_EXPIRES_IN || '7d';
  return jwt.sign({ sub: userId }, secret, { expiresIn });
}

export async function register(req, res) {
  const errors = validationResult(req);
  if (!errors.isEmpty()) {
    return res.status(400).json({
      error: 'Validation failed',
      code: 'VALIDATION_ERROR',
      details: errors.array({ onlyFirstError: true }),
    });
  }

  const email = String(req.body.email).toLowerCase().trim();
  const password = String(req.body.password);
  const name = req.body.name != null ? String(req.body.name).trim() : '';

  const existing = await User.findOne({ email }).select('_id');
  if (existing) {
    return res.status(409).json({
      error: 'An account with this email already exists',
      code: 'EMAIL_IN_USE',
    });
  }

  const passwordHash = await hashPassword(password);
  const user = await User.create({ email, passwordHash, name });

  const token = signJwt(user._id.toString());
  return res.status(201).json({
    token,
    user: {
      id: user._id.toString(),
      email: user.email,
      name: user.name ?? '',
    },
  });
}

export async function login(req, res) {
  const errors = validationResult(req);
  if (!errors.isEmpty()) {
    return res.status(400).json({
      error: 'Validation failed',
      code: 'VALIDATION_ERROR',
      details: errors.array({ onlyFirstError: true }),
    });
  }

  const email = String(req.body.email).toLowerCase().trim();
  const password = String(req.body.password);

  const user = await User.findOne({ email }).select('+passwordHash');
  if (!user) {
    return res.status(401).json({
      error: 'Invalid email or password',
      code: 'INVALID_CREDENTIALS',
    });
  }

  const ok = await verifyPassword(password, user.passwordHash);
  if (!ok) {
    return res.status(401).json({
      error: 'Invalid email or password',
      code: 'INVALID_CREDENTIALS',
    });
  }

  const token = signJwt(user._id.toString());
  return res.json({
    token,
    user: {
      id: user._id.toString(),
      email: user.email,
      name: user.name ?? '',
    },
  });
}

export async function me(req, res) {
  return res.json({ user: req.user });
}

/**
 * Always returns a generic message to avoid email enumeration.
 * Optionally returns resetToken in development when DEV_RETURN_RESET_TOKEN=true.
 */
export async function forgotPassword(req, res) {
  const errors = validationResult(req);
  if (!errors.isEmpty()) {
    return res.status(400).json({
      error: 'Validation failed',
      code: 'VALIDATION_ERROR',
      details: errors.array({ onlyFirstError: true }),
    });
  }

  const email = String(req.body.email).toLowerCase().trim();
  const user = await User.findOne({ email }).select('+passwordResetTokenHash +passwordResetExpires');

  const genericMessage = {
    message:
      'If an account exists for that email, you will receive password reset instructions shortly. Check your inbox and spam folder.',
  };

  if (!user) {
    return res.json(genericMessage);
  }

  const rawToken = generateResetToken();
  const tokenHash = hashResetToken(rawToken);
  const expires = new Date(Date.now() + 60 * 60 * 1000); // 1 hour

  user.passwordResetTokenHash = tokenHash;
  user.passwordResetExpires = expires;
  await user.save();

  const port = process.env.PORT || 3000;
  const base = (process.env.PUBLIC_API_BASE_URL || `http://127.0.0.1:${port}`).replace(/\/$/, '');
  const resetUrl = `${base}/reset-password-page?token=${encodeURIComponent(rawToken)}&email=${encodeURIComponent(email)}`;

  try {
    const mailResult = await sendPasswordResetEmail({ to: email, resetUrl });
    if (!mailResult.sent) {
      console.warn('[mail] Password reset email was not sent for', email, ':', mailResult.reason);
    }
  } catch (err) {
    console.error('[mail] Failed to send password reset email:', err);
  }

  const body = { ...genericMessage };

  if (process.env.DEV_RETURN_RESET_TOKEN === 'true') {
    body.devResetToken = rawToken;
    body.devNote =
      'DEV_RETURN_RESET_TOKEN is enabled. Remove in production. Reset links are also sent by email when SMTP is configured.';
  }

  return res.json(body);
}

export async function resetPassword(req, res) {
  const errors = validationResult(req);
  if (!errors.isEmpty()) {
    return res.status(400).json({
      error: 'Validation failed',
      code: 'VALIDATION_ERROR',
      details: errors.array({ onlyFirstError: true }),
    });
  }

  const email = String(req.body.email).toLowerCase().trim();
  const token = String(req.body.token).trim();
  const newPassword = String(req.body.newPassword);

  const tokenHash = hashResetToken(token);
  const user = await User.findOne({
    email,
    passwordResetTokenHash: tokenHash,
    passwordResetExpires: { $gt: new Date() },
  }).select('+passwordHash +passwordResetTokenHash +passwordResetExpires');

  if (!user) {
    return res.status(400).json({
      error: 'Invalid or expired reset link',
      code: 'INVALID_RESET_TOKEN',
    });
  }

  user.passwordHash = await hashPassword(newPassword);
  user.passwordResetTokenHash = undefined;
  user.passwordResetExpires = undefined;
  await user.save();

  return res.json({ message: 'Password has been reset. You can sign in with your new password.' });
}
