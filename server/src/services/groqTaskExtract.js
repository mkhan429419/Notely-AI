/**
 * Groq Chat Completions API — extract structured tasks from note text.
 * https://console.groq.com/docs/quickstart
 */

import { extractTasksDebugEnabled, logExtract, truncLog } from './extractDebugLog.js';

const GROQ_CHAT_URL = 'https://api.groq.com/openai/v1/chat/completions';

const SYSTEM_PROMPT = `You extract actionable tasks from personal notes. Notes may be diary-style prose, emails, plans, or text that was machine-translated into English — infer tasks anyway.

Respond with ONLY valid JSON: an array of objects. Each object must have:
- "title": short task line in English, imperative when natural (string, non-empty, max 200 chars)
- "status": exactly one of "not_started", "in_progress", "completed"

Rules:
- Treat ANY concrete obligation, plan, reminder, errand, meeting prep, follow-up, unfinished deliverable, or "still need to" item as a task — even if it appears inside paragraphs, not bullet lists.
- "completed" when the note clearly indicates something was done (finished, sent, bought, called, merged, shipped, etc.).
- "in_progress" for ongoing work (currently doing, halfway, polishing, fixing spacing, etc.).
- Otherwise "not_started".
- Merge near-duplicates; split distinct obligations into separate tasks.
- Maximum 25 tasks.

IMPORTANT: Return [] ONLY when the note is purely mood/opinion/noise with no plans or unfinished work at all. When there are errands, schedules, project steps, or open commitments described narratively, you MUST output tasks instead of [].

Do not wrap JSON in markdown code fences. Output JSON only.`;

/** Appended to user message so the model does not default to []. */
const USER_SUFFIX = `
---
Extract tasks now. Output ONLY a JSON array. If you find commitments, plans, errands, meetings, project steps, or follow-ups anywhere above (including implied ones), list them — prefer meaningful tasks over an empty array.`;

/** Second attempt when the model wrongly returned [] on substantive notes. */
const RETRY_SUFFIX = `
---
Your previous answer would have been []. That was incorrect if this note mentions concrete plans or unfinished actions. Re-read carefully and output a NON-empty JSON array with inferred tasks that reflect real obligations above (minimum 1 task unless every sentence is truly non-actionable small talk). JSON array only.`;

function normalizeTask(raw) {
  if (!raw || typeof raw !== 'object') return null;
  const title = typeof raw.title === 'string' ? raw.title.trim() : '';
  if (!title || title.length > 500) return null;
  let status = typeof raw.status === 'string' ? raw.status.trim().toLowerCase() : 'not_started';
  if (!['not_started', 'in_progress', 'completed'].includes(status)) {
    status = 'not_started';
  }
  return { title, status };
}

export function parseTasksFromModelContent(content) {
  if (!content || typeof content !== 'string') {
    throw new Error('EMPTY_MODEL_CONTENT');
  }
  let s = content.trim();
  const fence = /^```(?:json)?\s*([\s\S]*?)```$/m.exec(s);
  if (fence) {
    s = fence[1].trim();
  }
  const parsed = JSON.parse(s);
  if (!Array.isArray(parsed)) {
    throw new Error('TASKS_NOT_ARRAY');
  }
  const out = [];
  for (const row of parsed) {
    const n = normalizeTask(row);
    if (n) out.push(n);
  }
  return out;
}

/**
 * Combine description and bullet `items` into one body string for the model.
 * @param {{ title?: string, description?: string, items?: unknown }} note
 */
export function buildNoteTextForExtraction(note) {
  const t = note.title != null ? String(note.title).trim() : '';
  const desc = note.description != null ? String(note.description).trim() : '';
  const rawItems = Array.isArray(note.items) ? note.items : [];
  const lines = rawItems.map((s) => String(s).trim()).filter(Boolean);
  const parts = [];
  if (desc) parts.push(desc);
  if (lines.length) parts.push(lines.join('\n'));
  return { title: t, body: parts.join('\n\n').trim() };
}

const MIN_CHARS_FOR_EMPTY_RETRY = 80;

/**
 * One Groq call; returns normalized tasks or throws API/parse errors.
 */
async function groqExtractOnce({
  apiKey,
  model,
  noteId,
  userContent,
  attempt,
  temperature,
}) {
  const dbg = extractTasksDebugEnabled();

  logExtract(noteId, 'groq request', {
    attempt,
    model,
    temperature,
    userPayloadChars: userContent.length,
    ...(dbg ? { userPayloadPreview: truncLog(userContent, 900) } : {}),
  });

  const res = await fetch(GROQ_CHAT_URL, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      Authorization: `Bearer ${apiKey.trim()}`,
    },
    body: JSON.stringify({
      model,
      messages: [
        { role: 'system', content: SYSTEM_PROMPT },
        { role: 'user', content: userContent },
      ],
      temperature,
      max_tokens: 2048,
    }),
  });

  const bodyText = await res.text();
  let json;
  try {
    json = JSON.parse(bodyText);
  } catch {
    logExtract(noteId, 'groq response not JSON', {
      attempt,
      httpStatus: res.status,
      bodyPreview: truncLog(bodyText, 480),
    });
    const err = new Error(`Groq response not JSON (${res.status})`);
    err.code = 'GROQ_BAD_RESPONSE';
    err.statusCode = res.status;
    throw err;
  }

  if (!res.ok) {
    logExtract(noteId, 'groq HTTP error', {
      attempt,
      httpStatus: res.status,
      errorPreview: truncLog(JSON.stringify(json?.error ?? json ?? {}), 400),
    });
    const msg =
      json?.error?.message ||
      json?.message ||
      `Groq request failed (${res.status})`;
    const err = new Error(msg);
    err.code = 'GROQ_HTTP_ERROR';
    err.statusCode = res.status;
    throw err;
  }

  const choice = json?.choices?.[0]?.message?.content;
  const choiceType = choice == null ? 'null' : typeof choice;
  const choiceLen = typeof choice === 'string' ? choice.length : 0;

  logExtract(noteId, 'groq response', {
    attempt,
    httpOk: res.ok,
    choiceType,
    choiceLen,
    finishReason: json?.choices?.[0]?.finish_reason ?? null,
    ...(dbg ? { rawChoicePreview: truncLog(String(choice ?? ''), 1200) } : { rawChoiceHead: truncLog(String(choice ?? ''), 200) }),
  });

  if (choice == null || typeof choice !== 'string') {
    logExtract(noteId, 'groq missing assistant content', {
      attempt,
      choiceType,
      choicesLength: Array.isArray(json?.choices) ? json.choices.length : 0,
    });
    return [];
  }

  if (!choice.trim()) {
    logExtract(noteId, 'groq empty assistant text', { attempt });
    return [];
  }

  try {
    const parsed = parseTasksFromModelContent(choice);
    logExtract(noteId, 'groq parse ok', { attempt, normalizedTaskCount: parsed.length });
    return parsed;
  } catch (e) {
    console.warn(
      `${noteId ? `[extract-tasks noteId=${noteId}] ` : '[extract-tasks] '}parse failed attempt=${attempt}:`,
      e.message,
      '| raw:',
      truncLog(String(choice ?? ''), dbg ? 1200 : 400)
    );
    const err = new Error(
      e.message === 'TASKS_NOT_ARRAY' ? 'Could not parse tasks from model' : 'Invalid JSON from model'
    );
    err.code = 'GROQ_PARSE_ERROR';
    err.cause = e;
    throw err;
  }
}

/**
 * @param {{ title?: string, description?: string, items?: unknown }} noteFields — Mongoose note fields
 * @returns {Promise<Array<{ title: string, status: string }>>}
 */
export async function extractTasksWithGroq(noteFields, logOpts = {}) {
  const noteId = logOpts.noteId;

  const apiKey = process.env.GROQ_API_KEY;
  if (!apiKey || !apiKey.trim()) {
    const err = new Error('GROQ_API_KEY is not configured');
    err.code = 'MISSING_GROQ_KEY';
    throw err;
  }

  const model = process.env.GROQ_MODEL || 'llama-3.3-70b-versatile';
  const { title, body } = buildNoteTextForExtraction(noteFields);
  const mergedChars = (title || '').length + (body || '').length;

  const noteBlock = `Note title:\n${title || '(empty)'}\n\nNote body:\n${body || '(empty)'}`;
  const userFirst = `${noteBlock}${USER_SUFFIX}`.slice(0, 12000);

  logExtract(noteId, 'groq note sizes', {
    mergedTitleLen: (title || '').length,
    mergedBodyLen: (body || '').length,
    mergedChars,
  });

  let tasks = await groqExtractOnce({
    apiKey,
    model,
    noteId,
    userContent: userFirst,
    attempt: 1,
    temperature: 0.35,
  });

  if (tasks.length === 0 && mergedChars >= MIN_CHARS_FOR_EMPTY_RETRY) {
    logExtract(noteId, 'groq retry after empty []', {
      mergedChars,
      reason: 'substantive note returned no tasks',
    });
    const userRetry = `${noteBlock}${USER_SUFFIX}${RETRY_SUFFIX}`.slice(0, 12000);
    tasks = await groqExtractOnce({
      apiKey,
      model,
      noteId,
      userContent: userRetry,
      attempt: 2,
      temperature: 0.45,
    });
  }

  return tasks;
}
