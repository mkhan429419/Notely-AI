const express = require('express');
const Note = require('../models/Note');
const Task = require('../models/Task');
const auth = require('../middleware/auth');

const router = express.Router();
router.use(auth);

// GET /api/notes  — all notes for the logged-in user
router.get('/', async (req, res) => {
  try {
    const notes = await Note.find({ userId: req.userId }).sort({ createdAt: 1 });
    res.json({ notes });
  } catch (err) {
    res.status(500).json({ message: 'Server error', error: err.message });
  }
});

// POST /api/notes  — create a note
router.post('/', async (req, res) => {
  try {
    const { title, description, dateTime, status, colorIndex, iconIndex } = req.body;
    const note = await Note.create({
      userId: req.userId,
      title: title || '',
      description: description || '',
      dateTime: dateTime || '',
      status: status || 'In Progress',
      colorIndex: colorIndex ?? 0,
      iconIndex: iconIndex ?? 0,
    });
    res.status(201).json({ note });
  } catch (err) {
    res.status(500).json({ message: 'Server error', error: err.message });
  }
});

// PUT /api/notes/:id  — update title, description, or AI meta
router.put('/:id', async (req, res) => {
  try {
    const { title, description, summary, suggestedTitle, tags } = req.body;
    const update = {};
    if (title !== undefined) update.title = title;
    if (description !== undefined) update.description = description;
    if (summary !== undefined) update.summary = summary;
    if (suggestedTitle !== undefined) update.suggestedTitle = suggestedTitle;
    if (tags !== undefined) update.tags = tags;

    const note = await Note.findOneAndUpdate(
      { _id: req.params.id, userId: req.userId },
      update,
      { new: true }
    );
    if (!note) return res.status(404).json({ message: 'Note not found' });
    res.json({ note });
  } catch (err) {
    res.status(500).json({ message: 'Server error', error: err.message });
  }
});

// DELETE /api/notes/:id  — delete note and its tasks
router.delete('/:id', async (req, res) => {
  try {
    const note = await Note.findOneAndDelete({ _id: req.params.id, userId: req.userId });
    if (!note) return res.status(404).json({ message: 'Note not found' });
    await Task.deleteMany({ noteId: req.params.id, userId: req.userId });
    res.json({ success: true });
  } catch (err) {
    res.status(500).json({ message: 'Server error', error: err.message });
  }
});

module.exports = router;
