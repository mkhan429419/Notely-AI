import { Router } from 'express';
import { body, param, validationResult } from 'express-validator';
import mongoose from 'mongoose';
import { requireAuth } from '../middleware/authJwt.js';
import { Note } from '../models/Note.js';
import { extractTasksWithNoteFields } from '../services/taskExtractPipeline.js';

const router = Router();

router.use(requireAuth);

function normalizeDueDateKey(raw) {
  if (raw === undefined || raw === null || raw === '') return undefined;
  const s = String(raw).trim();
  if (!/^\d{4}-\d{2}-\d{2}$/.test(s)) return undefined;
  return s;
}

function normalizeTasksPayload(raw) {
  if (!Array.isArray(raw) || raw.length === 0) return [];
  return raw.map((t) => {
    const row = {
      title: String(t.title).trim(),
      status: t.status,
    };
    const dk = normalizeDueDateKey(t.dueDateKey);
    if (dk) row.dueDateKey = dk;
    return row;
  });
}

function tasksBodyValidator(field = 'tasks') {
  return body(field).optional().custom((value) => {
    if (value === undefined) return true;
    if (!Array.isArray(value)) throw new Error('tasks must be an array');
    if (value.length > 100) throw new Error('Too many tasks');
    for (let i = 0; i < value.length; i += 1) {
      const t = value[i];
      if (!t || typeof t !== 'object') throw new Error(`Invalid task at index ${i}`);
      const title = typeof t.title === 'string' ? t.title.trim() : '';
      if (!title || title.length > 500) throw new Error(`Invalid task title at index ${i}`);
      if (!['not_started', 'in_progress', 'completed'].includes(t.status)) {
        throw new Error(`Invalid task status at index ${i}`);
      }
      if (t.dueDateKey !== undefined && t.dueDateKey !== null && t.dueDateKey !== '') {
        const dk = String(t.dueDateKey).trim();
        if (!/^\d{4}-\d{2}-\d{2}$/.test(dk)) {
          throw new Error(`Invalid dueDateKey at index ${i}`);
        }
      }
    }
    return true;
  });
}

function serializeNote(doc) {
  const d = doc.toObject ? doc.toObject() : doc;
  const updatedAt = d.updatedAt ? new Date(d.updatedAt).getTime() : Date.now();
  const items = Array.isArray(d.items) && d.items.length > 0 ? d.items : undefined;
  let tasksPayload;
  if (Array.isArray(d.tasks)) {
    tasksPayload = d.tasks.length > 0 ? d.tasks : [];
  }
  return {
    id: d._id.toString(),
    title: d.title,
    description: d.description ?? '',
    status: d.status,
    iconCodePoint: d.iconCodePoint,
    colorStartArgb: d.colorStartArgb,
    colorEndArgb: d.colorEndArgb,
    updatedAtMs: updatedAt,
    dashboardHidden: !!d.dashboardHidden,
    ...(items ? { items } : {}),
    ...(tasksPayload !== undefined ? { tasks: tasksPayload } : {}),
  };
}

function validationError(req, res) {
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

router.get('/', async (req, res, next) => {
  try {
    const docs = await Note.find({ userId: req.user.id }).sort({ updatedAt: -1 });
    res.json({ notes: docs.map(serializeNote) });
  } catch (err) {
    next(err);
  }
});

router.post(
  '/',
  [
    body('title').trim().notEmpty().isLength({ max: 500 }),
    body('description').optional().isString().isLength({ max: 10000 }),
    body('status').optional().isIn(['In Progress', 'On Hold']),
    body('iconCodePoint').isInt(),
    body('colorStartArgb').isInt(),
    body('colorEndArgb').isInt(),
    body('items').optional().isArray({ max: 50 }),
    body('items.*').optional().isString().isLength({ max: 500 }),
    body('dashboardHidden').optional().isBoolean(),
    tasksBodyValidator(),
  ],
  async (req, res, next) => {
    if (validationError(req, res)) return;
    try {
      const {
        title,
        description = '',
        status = 'In Progress',
        iconCodePoint,
        colorStartArgb,
        colorEndArgb,
        items,
        tasks,
        dashboardHidden = false,
      } = req.body;
      const normalizedTasks = tasks !== undefined ? normalizeTasksPayload(tasks) : undefined;
      const doc = await Note.create({
        userId: req.user.id,
        title: String(title).trim(),
        description: String(description ?? ''),
        status,
        iconCodePoint: Number(iconCodePoint),
        colorStartArgb: Number(colorStartArgb),
        colorEndArgb: Number(colorEndArgb),
        items: Array.isArray(items) && items.length > 0 ? items.map((x) => String(x)) : undefined,
        tasks:
          normalizedTasks !== undefined && normalizedTasks.length > 0 ? normalizedTasks : undefined,
        dashboardHidden: dashboardHidden === true,
      });
      res.status(201).json({ note: serializeNote(doc) });
    } catch (err) {
      next(err);
    }
  }
);

router.post(
  '/:id/extract-tasks',
  [
    param('id').custom((value) => {
      if (!mongoose.Types.ObjectId.isValid(value)) {
        throw new Error('Invalid note id');
      }
      return true;
    }),
  ],
  async (req, res, next) => {
    if (validationError(req, res)) return;
    try {
      const { id } = req.params;
      const doc = await Note.findOne({ _id: id, userId: req.user.id });
      if (!doc) {
        return res.status(404).json({ error: 'Note not found', code: 'NOTE_NOT_FOUND' });
      }
      const extracted = await extractTasksWithNoteFields(
        {
          title: doc.title,
          description: doc.description ?? '',
          items: doc.items,
        },
        {
          translateApiKey: process.env.GOOGLE_TRANSLATE_API_KEY,
          noteId: String(id),
        }
      );
      doc.tasks = extracted.length > 0 ? extracted : [];
      await doc.save();
      res.json({ note: serializeNote(doc) });
    } catch (err) {
      if (err.code === 'MISSING_GROQ_KEY') {
        return res.status(503).json({
          error: 'Task extraction is not configured on the server',
          code: err.code,
        });
      }
      if (err.code === 'GROQ_HTTP_ERROR' || err.code === 'GROQ_BAD_RESPONSE') {
        return res.status(502).json({
          error: err.message || 'Groq request failed',
          code: err.code,
        });
      }
      if (err.code === 'GROQ_PARSE_ERROR') {
        return res.status(502).json({
          error: err.message || 'Could not parse tasks from model',
          code: err.code,
        });
      }
      next(err);
    }
  }
);

router.patch(
  '/:id',
  [
    param('id').custom((value) => {
      if (!mongoose.Types.ObjectId.isValid(value)) {
        throw new Error('Invalid note id');
      }
      return true;
    }),
    body('title').optional().trim().notEmpty().isLength({ max: 500 }),
    body('description').optional().isString().isLength({ max: 10000 }),
    body('status').optional().isIn(['In Progress', 'On Hold']),
    body('iconCodePoint').optional().isInt(),
    body('colorStartArgb').optional().isInt(),
    body('colorEndArgb').optional().isInt(),
    body('items').optional().isArray({ max: 50 }),
    body('items.*').optional().isString().isLength({ max: 500 }),
    body('dashboardHidden').optional().isBoolean(),
    tasksBodyValidator(),
  ],
  async (req, res, next) => {
    if (validationError(req, res)) return;
    try {
      const { id } = req.params;
      const existing = await Note.findOne({ _id: id, userId: req.user.id });
      if (!existing) {
        return res.status(404).json({ error: 'Note not found', code: 'NOTE_NOT_FOUND' });
      }

      const patch = {};
      if (req.body.title !== undefined) patch.title = String(req.body.title).trim();
      if (req.body.description !== undefined) patch.description = String(req.body.description);
      if (req.body.status !== undefined) patch.status = req.body.status;
      if (req.body.dashboardHidden !== undefined) patch.dashboardHidden = !!req.body.dashboardHidden;
      if (req.body.iconCodePoint !== undefined) patch.iconCodePoint = Number(req.body.iconCodePoint);
      if (req.body.colorStartArgb !== undefined) patch.colorStartArgb = Number(req.body.colorStartArgb);
      if (req.body.colorEndArgb !== undefined) patch.colorEndArgb = Number(req.body.colorEndArgb);
      if (req.body.items !== undefined) {
        patch.items =
          Array.isArray(req.body.items) && req.body.items.length > 0
            ? req.body.items.map((x) => String(x))
            : [];
      }
      if (req.body.tasks !== undefined) {
        const normalized = normalizeTasksPayload(req.body.tasks);
        patch.tasks = normalized.length > 0 ? normalized : [];
      }

      Object.assign(existing, patch);
      await existing.save();
      res.json({ note: serializeNote(existing) });
    } catch (err) {
      next(err);
    }
  }
);

router.delete(
  '/:id',
  [
    param('id').custom((value) => {
      if (!mongoose.Types.ObjectId.isValid(value)) {
        throw new Error('Invalid note id');
      }
      return true;
    }),
  ],
  async (req, res, next) => {
    if (validationError(req, res)) return;
    try {
      const { id } = req.params;
      const result = await Note.deleteOne({ _id: id, userId: req.user.id });
      if (result.deletedCount === 0) {
        return res.status(404).json({ error: 'Note not found', code: 'NOTE_NOT_FOUND' });
      }
      res.status(204).send();
    } catch (err) {
      next(err);
    }
  }
);

export default router;
