import { Router } from 'express';
import { query, body, validationResult } from 'express-validator';
import { requireAuth } from '../middleware/authJwt.js';
import { listLanguages, translateSegments } from '../services/googleTranslate.js';

const router = Router();

router.use(requireAuth);

function validationFailed(req, res) {
  const errors = validationResult(req);
  if (!errors.isEmpty()) {
    res.status(400).json({
      error: 'Validation failed',
      code: 'VALIDATION_ERROR',
      details: errors.array({ onlyFirstError: true }),
    });
    return true;
  }
  return false;
}

function translateKey() {
  const key = process.env.GOOGLE_TRANSLATE_API_KEY?.trim();
  if (!key) {
    return null;
  }
  return key;
}

/** GET /api/translate/languages?displayLanguage=en — full list from Google */
router.get(
  '/languages',
  [query('displayLanguage').optional().trim().isLength({ min: 2, max: 10 })],
  async (req, res, next) => {
    if (validationFailed(req, res)) return;
    const apiKey = translateKey();
    if (!apiKey) {
      return res.status(503).json({
        error: 'Translation is not configured on the server',
        code: 'TRANSLATE_DISABLED',
      });
    }
    try {
      const displayLanguage = req.query.displayLanguage
        ? String(req.query.displayLanguage)
        : 'en';
      const languages = await listLanguages(apiKey, displayLanguage);
      res.json({ languages });
    } catch (err) {
      next(err);
    }
  }
);

/** POST /api/translate — translate note title, description, and optional bullet items */
router.post(
  '/',
  [
    body('target')
      .trim()
      .notEmpty()
      .isLength({ max: 24 })
      .matches(/^[\w-]+$/)
      .withMessage('Invalid target language code'),
    body('source')
      .optional({ nullable: true, checkFalsy: true })
      .trim()
      .isLength({ max: 24 })
      .matches(/^[\w-]+$/)
      .withMessage('Invalid source language code'),
    body('title').optional().isString().isLength({ max: 500 }),
    body('description').optional().isString().isLength({ max: 10000 }),
    body('items').optional().isArray({ max: 50 }),
    body('items.*').optional().isString().isLength({ max: 500 }),
  ],
  async (req, res, next) => {
    if (validationFailed(req, res)) return;
    const apiKey = translateKey();
    if (!apiKey) {
      return res.status(503).json({
        error: 'Translation is not configured on the server',
        code: 'TRANSLATE_DISABLED',
      });
    }

    const title = req.body.title != null ? String(req.body.title) : '';
    const description = req.body.description != null ? String(req.body.description) : '';
    const itemStrings = Array.isArray(req.body.items)
      ? req.body.items.map((x) => (x != null ? String(x) : ''))
      : [];
    const hasItemText = itemStrings.some((s) => s.trim());
    if (!title.trim() && !description.trim() && !hasItemText) {
      return res.status(400).json({
        error: 'Nothing to translate',
        code: 'EMPTY_INPUT',
      });
    }

    const target = String(req.body.target).trim();
    const source = req.body.source ? String(req.body.source).trim() : '';

    try {
      const segments = [title, description, ...itemStrings];
      const results = await translateSegments(apiKey, segments, target, source || undefined);
      const detected =
        results.map((r) => r.detectedSourceLanguage).find(Boolean) ?? null;

      const translatedItems = results.slice(2).map((r) => r.translatedText ?? '');

      res.json({
        title: results[0]?.translatedText ?? '',
        description: results[1]?.translatedText ?? '',
        ...(itemStrings.length > 0 ? { items: translatedItems } : {}),
        detectedSourceLanguage: detected,
      });
    } catch (err) {
      next(err);
    }
  }
);

/** Friendly JSON for Google / proxy failures */
router.use((err, req, res, next) => {
  const status = err.status && Number.isInteger(err.status) ? err.status : 502;
  if (status >= 400 && status < 600 && !res.headersSent) {
    console.error('[translate]', err.message);
    return res.status(status >= 500 ? 502 : status).json({
      error: err.message || 'Translation failed',
      code: 'TRANSLATE_API_ERROR',
    });
  }
  next(err);
});

export default router;
