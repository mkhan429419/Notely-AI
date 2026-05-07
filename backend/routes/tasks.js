const express = require('express');
const Task = require('../models/Task');
const auth = require('../middleware/auth');

const router = express.Router();
router.use(auth);

// GET /api/tasks  — all tasks for the logged-in user
router.get('/', async (req, res) => {
  try {
    const tasks = await Task.find({ userId: req.userId }).sort({ order: 1 });
    res.json({ tasks });
  } catch (err) {
    res.status(500).json({ message: 'Server error', error: err.message });
  }
});

// POST /api/tasks/batch  — replace all tasks for a note
// Body: { noteId: string, tasks: [{ _id, text, status, order }] }
router.post('/batch', async (req, res) => {
  try {
    const { noteId, tasks } = req.body;
    if (!noteId) return res.status(400).json({ message: 'noteId is required' });

    await Task.deleteMany({ noteId, userId: req.userId });

    if (tasks && tasks.length > 0) {
      const docs = tasks.map((t) => ({
        _id: t._id,
        userId: req.userId,
        noteId,
        text: t.text,
        status: t.status || 'notStarted',
        order: t.order ?? 0,
      }));
      await Task.insertMany(docs);
    }

    const saved = await Task.find({ noteId, userId: req.userId }).sort({ order: 1 });
    res.json({ tasks: saved });
  } catch (err) {
    res.status(500).json({ message: 'Server error', error: err.message });
  }
});

// PUT /api/tasks/:id  — update task status (cycle: notStarted → inProgress → completed → notStarted)
router.put('/:id', async (req, res) => {
  try {
    const { status, text, order } = req.body;
    const update = {};
    if (status !== undefined) update.status = status;
    if (text !== undefined) update.text = text;
    if (order !== undefined) update.order = order;

    const task = await Task.findOneAndUpdate(
      { _id: req.params.id, userId: req.userId },
      update,
      { new: true }
    );
    if (!task) return res.status(404).json({ message: 'Task not found' });
    res.json({ task });
  } catch (err) {
    res.status(500).json({ message: 'Server error', error: err.message });
  }
});

// DELETE /api/tasks/:id  — delete a single task
router.delete('/:id', async (req, res) => {
  try {
    const task = await Task.findOneAndDelete({ _id: req.params.id, userId: req.userId });
    if (!task) return res.status(404).json({ message: 'Task not found' });
    res.json({ success: true });
  } catch (err) {
    res.status(500).json({ message: 'Server error', error: err.message });
  }
});

module.exports = router;
