import { Router } from 'express';
import { body } from 'express-validator';
import * as auth from '../controllers/authController.js';
import { requireAuth } from '../middleware/authJwt.js';

const emailRule = body('email').isEmail().normalizeEmail().withMessage('Enter a valid email');
const passwordRule = body('password')
  .isLength({ min: 8, max: 128 })
  .withMessage('Password must be 8–128 characters')
  .matches(/[A-Za-z]/)
  .withMessage('Password must include at least one letter')
  .matches(/[0-9]/)
  .withMessage('Password must include at least one number');

const router = Router();

router.post(
  '/register',
  [body('name').optional().trim().isLength({ max: 120 }), emailRule, passwordRule],
  auth.register
);

router.post('/login', [emailRule, passwordRule], auth.login);

router.get('/me', requireAuth, auth.me);

router.post('/forgot-password', [emailRule], auth.forgotPassword);

router.post(
  '/reset-password',
  [
    emailRule,
    body('token').trim().notEmpty().withMessage('Reset token is required'),
    body('newPassword')
      .isLength({ min: 8, max: 128 })
      .withMessage('Password must be 8–128 characters')
      .matches(/[A-Za-z]/)
      .withMessage('Password must include at least one letter')
      .matches(/[0-9]/)
      .withMessage('Password must include at least one number'),
  ],
  auth.resetPassword
);

export default router;
