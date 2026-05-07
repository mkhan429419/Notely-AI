const mongoose = require('mongoose');

// Flutter generates the _id (timestamp-based string), so we store it as the document _id.
const taskSchema = new mongoose.Schema(
  {
    _id: { type: String }, // Flutter-generated string ID
    userId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
    noteId: { type: String, required: true }, // Note ObjectId as string
    text: { type: String, required: true },
    status: {
      type: String,
      enum: ['notStarted', 'inProgress', 'completed'],
      default: 'notStarted',
    },
    order: { type: Number, default: 0 },
  },
  { timestamps: true }
);

module.exports = mongoose.model('Task', taskSchema);
