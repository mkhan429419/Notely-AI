import { extractTasksWithGroq, buildNoteTextForExtraction } from './groqTaskExtract.js';
import { translateSegments } from './googleTranslate.js';
import { extractTasksDebugEnabled, logExtract, truncLog } from './extractDebugLog.js';

function isEnglishLocale(code) {
  if (!code || typeof code !== 'string') return false;
  const base = code.split(/[-_]/)[0].toLowerCase();
  return base === 'en';
}

/**
 * Pipeline: optional translate note → English → Groq tasks → translate task titles back to note language.
 *
 * @param {{ title?: string, description?: string, items?: unknown }} fields — raw note fields
 * @param {{ translateApiKey?: string, noteId?: string }} opts — Google key enables EN normalize + localized task titles
 */
export async function extractTasksWithNoteFields(fields, opts = {}) {
  const translateApiKey = opts.translateApiKey?.trim();
  const noteId = opts.noteId;
  const dbg = extractTasksDebugEnabled();

  const built = buildNoteTextForExtraction(fields);
  const hasText = Boolean(built.title.trim() || built.body.trim());
  const itemCount = Array.isArray(fields.items) ? fields.items.length : 0;

  logExtract(noteId, 'start', {
    hasGoogleTranslateKey: Boolean(translateApiKey),
    rawTitleLen: built.title.length,
    rawBodyLen: built.body.length,
    itemCount,
    hasText,
    ...(dbg ? { rawTitlePreview: truncLog(built.title, 400), rawBodyPreview: truncLog(built.body, 600) } : {}),
  });

  let groqFields = {
    title: fields.title != null ? String(fields.title) : '',
    description: fields.description != null ? String(fields.description) : '',
    items: fields.items,
  };

  let detectedLocale = null;

  if (!translateApiKey) {
    logExtract(noteId, 'translate-to-en skipped', {
      reason: 'GOOGLE_TRANSLATE_API_KEY missing or empty — Groq receives original language text',
    });
  } else if (!hasText) {
    logExtract(noteId, 'translate-to-en skipped', { reason: 'note title and body are empty' });
  }

  if (translateApiKey && hasText) {
    try {
      const segments = [built.title || '', built.body || ''];
      const toEn = await translateSegments(translateApiKey, segments, 'en');
      const titleEn = toEn[0]?.translatedText ?? '';
      const bodyEn = toEn[1]?.translatedText ?? '';
      detectedLocale =
        (built.body.trim() && toEn[1]?.detectedSourceLanguage) ||
        (built.title.trim() && toEn[0]?.detectedSourceLanguage) ||
        toEn.map((r) => r.detectedSourceLanguage).find(Boolean) ||
        null;

      groqFields = {
        title: titleEn,
        description: bodyEn,
        items: undefined,
      };

      logExtract(noteId, 'translate-to-en ok', {
        detectedLocale,
        titleSegDetected: toEn[0]?.detectedSourceLanguage ?? null,
        bodySegDetected: toEn[1]?.detectedSourceLanguage ?? null,
        englishTitleLen: titleEn.length,
        englishBodyLen: bodyEn.length,
        ...(dbg
          ? {
              englishTitlePreview: truncLog(titleEn, 400),
              englishBodyPreview: truncLog(bodyEn, 800),
            }
          : {}),
      });
    } catch (err) {
      console.warn(`${noteId ? `[extract-tasks noteId=${noteId}] ` : '[extract-tasks] '}translate to EN failed:`, err.message);
      logExtract(noteId, 'translate-to-en error', { message: err.message, fallingBackTo: 'original note text for Groq' });
    }
  }

  let tasks = await extractTasksWithGroq(groqFields, { noteId });

  logExtract(noteId, 'groq done', { taskCount: tasks.length });

  if (
    translateApiKey &&
    tasks.length > 0 &&
    detectedLocale &&
    !isEnglishLocale(detectedLocale)
  ) {
    try {
      const titles = tasks.map((t) => t.title);
      const back = await translateSegments(translateApiKey, titles, detectedLocale, 'en');
      tasks = tasks.map((t, i) => ({
        ...t,
        title: (back[i]?.translatedText ?? '').trim() || t.title,
      }));
      logExtract(noteId, 'tasks translated back', {
        targetLocale: detectedLocale,
        count: tasks.length,
        ...(dbg ? { previews: tasks.slice(0, 5).map((t) => truncLog(t.title, 120)) } : {}),
      });
    } catch (err) {
      console.warn(`${noteId ? `[extract-tasks noteId=${noteId}] ` : '[extract-tasks] '}translate tasks back failed:`, err.message);
      logExtract(noteId, 'translate-back error', { message: err.message });
    }
  } else if (tasks.length > 0) {
    logExtract(noteId, 'translate-back skipped', {
      reason: !detectedLocale
        ? 'no detected locale'
        : isEnglishLocale(detectedLocale)
          ? 'detected English'
          : !translateApiKey
            ? 'no translate key'
            : 'unknown',
      detectedLocale,
    });
  }

  logExtract(noteId, 'finish', { taskCount: tasks.length });

  return tasks;
}
