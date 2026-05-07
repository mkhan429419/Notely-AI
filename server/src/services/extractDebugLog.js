/**
 * Safe logging for task extraction (no secrets). Long strings are truncated.
 */

const PREFIX = '[extract-tasks]';

export function extractTasksDebugEnabled() {
  return String(process.env.EXTRACT_TASKS_DEBUG || '').trim() === '1';
}

/** Truncate for console (single line friendly). */
export function truncLog(value, maxLen = 280) {
  if (value == null) return '(null)';
  const s = typeof value === 'string' ? value : JSON.stringify(value);
  const oneLine = s.replace(/\s+/g, ' ').trim();
  if (oneLine.length <= maxLen) return oneLine;
  return `${oneLine.slice(0, maxLen)}…[+${oneLine.length - maxLen} chars]`;
}

export function logExtract(noteId, stage, detail = {}) {
  const idPart = noteId ? ` noteId=${noteId}` : '';
  console.log(`${PREFIX}${idPart} ${stage}`, detail);
}
