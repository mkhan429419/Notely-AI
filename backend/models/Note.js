const mongoose = require('mongoose');

const noteSchema = new mongoose.Schema(
  {
    userId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
    title: { type: String, default: '' },
    description: { type: String, default: '' },
    dateTime: { type: String, default: '' },
    status: { type: String, enum: ['In Progress', 'On Hold'], default: 'In Progress' },
    colorIndex: { type: Number, default: 0 },
    iconIndex: { type: Number, default: 0 },
    // AI metadata stored inline
    summary: { type: String, default: null },
    suggestedTitle: { type: String, default: null },
    tags: [{ type: String }],
  },
  { timestamps: true }
);

module.exports = mongoose.model('Note', noteSchema);
