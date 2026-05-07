const TRANSLATE_V2 = 'https://translation.googleapis.com/language/translate/v2';

async function googleFetchJson(url, init) {
  const res = await fetch(url, init);
  const text = await res.text();
  let json;
  try {
    json = text ? JSON.parse(text) : null;
  } catch {
    json = null;
  }
  if (!res.ok) {
    const msg =
      json?.error?.message ||
      json?.error?.errors?.[0]?.message ||
      text ||
      'Google Translate API request failed';
    const err = new Error(msg);
    err.status = res.status;
    throw err;
  }
  return json;
}

/**
 * Supported languages for translation (names in [displayLanguage], e.g. en).
 */
export async function listLanguages(apiKey, displayLanguage = 'en') {
  const url = new URL(`${TRANSLATE_V2}/languages`);
  url.searchParams.set('key', apiKey);
  url.searchParams.set('target', displayLanguage);
  const json = await googleFetchJson(url.toString(), { method: 'GET' });
  const rows = json?.data?.languages ?? [];
  return rows
    .map((l) => ({
      code: l.language,
      name: (l.name || l.language || '').trim(),
    }))
    .filter((l) => l.code && l.name)
    .sort((a, b) => a.name.localeCompare(b.name, undefined, { sensitivity: 'base' }));
}

/**
 * Translates one or more text segments in order (same order returned).
 */
export async function translateSegments(apiKey, segments, target, source) {
  const clean = segments.map((s) => (s == null ? '' : String(s)));
  if (clean.every((s) => !s.trim())) {
    return [];
  }

  const url = new URL(TRANSLATE_V2);
  url.searchParams.set('key', apiKey);

  const body = {
    q: clean,
    target,
    format: 'text',
  };
  if (source && source.trim()) {
    body.source = source.trim();
  }

  const json = await googleFetchJson(url.toString(), {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(body),
  });

  const translations = json?.data?.translations ?? [];
  return translations.map((t) => ({
    translatedText: t.translatedText ?? '',
    detectedSourceLanguage: t.detectedSourceLanguage ?? null,
  }));
}
