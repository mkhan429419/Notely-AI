import mongoose from 'mongoose';

const extractedTaskSchema = new mongoose.Schema(
  {
    title: {
      type: String,
      required: true,
      trim: true,
      maxlength: 500,
    },
    status: {
      type: String,
      enum: ['not_started', 'in_progress', 'completed'],
      required: true,
    },
    /** Optional calendar day YYYY-MM-DD (task schedule); omit to fall back to note updated date on client. */
    dueDateKey: {
      type: String,
      required: false,
      trim: true,
      maxlength: 10,
      validate: {
        validator(v) {
          if (v === undefined || v === null || v === '') return true;
          return /^\d{4}-\d{2}-\d{2}$/.test(v);
        },
        message: 'dueDateKey must be YYYY-MM-DD',
      },
    },
  },
  { _id: false }
);

const noteSchema = new mongoose.Schema(
  {
    userId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      required: true,
      index: true,
    },
    title: {
      type: String,
      required: true,
      trim: true,
      maxlength: 500,
    },
    description: {
      type: String,
      default: '',
      maxlength: 10000,
    },
    status: {
      type: String,
      enum: ['In Progress', 'On Hold'],
      default: 'In Progress',
    },
    iconCodePoint: {
      type: Number,
      required: true,
    },
    colorStartArgb: {
      type: Number,
      required: true,
    },
    colorEndArgb: {
      type: Number,
      required: true,
    },
    items: {
      type: [String],
      default: undefined,
      validate: {
        validator(arr) {
          if (!arr || arr.length === 0) return true;
          return arr.length <= 50 && arr.every((s) => typeof s === 'string' && s.length <= 500);
        },
        message: 'Invalid items list',
      },
    },
    tasks: {
      type: [extractedTaskSchema],
      default: undefined,
      validate: {
        validator(arr) {
          if (!arr || arr.length === 0) return true;
          return arr.length <= 100;
        },
        message: 'Invalid tasks list',
      },
    },
    /** Hidden from the notes dashboard (e.g. inbox note for manual tasks). */
    dashboardHidden: {
      type: Boolean,
      default: false,
    },
  },
  { timestamps: true }
);

noteSchema.index({ userId: 1, updatedAt: -1 });

export const Note = mongoose.model('Note', noteSchema);
