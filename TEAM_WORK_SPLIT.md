# Notely AI — Two-Person Work Split

**Project:** Notely AI (CS415 — Mobile Application Development)  
**Goal:** Split features between two developers with **roughly equal workload and complexity**.

Use **Person A** / **Person B** as placeholders and assign them to Maheen and Aima as you prefer.

---

## Guiding idea

- **Person A** owns the **app skeleton, identity, the note “source of truth,” and multilingual translation** (core product + Google Translate).
- **Person B** owns **Gemini AI, structured tasks, and discovery** (summaries, titles/tags, task extraction, search/filter).

Load is balanced by giving A the **data layer, auth, and a second external API (Translate)** and B **Gemini-only integrations plus tasks and search/filter depth**.

---

## Person A — Core app, auth, notes, local data, translation

| Area | Deliverables |
|------|----------------|
| **Auth & account** | Register, login, logout; password reset; guard protected routes; session handling per proposal. |
| **Notes CRUD** | Create, edit, delete notes; save locally; empty states and error handling. |
| **Local storage** | SQLite (or chosen local stack): notes, prefs needed for notes; schema migrations. |
| **Organization** | List/sort by **date**, **title**, **tags** (tags on the note; B may suggest values later). |
| **Translation** | Google Translate API; **target language** selection; translated view or stored copy on the note (FR 7.6). |
| **App shell** | Navigation, theme, responsive layout; shared widgets B can reuse. |
| **Security (local)** | Secure credential/token handling; no secrets committed to the repo. |

**Complexity:** High — foundation, many screens, data layer, plus Translate API and UX.

---

## Person B — Gemini AI, tasks, search & filtering

| Area | Deliverables |
|------|----------------|
| **Gemini integration** | Shared API client with loading, errors, retries; **summarization**; **title + tag suggestions** (prompts + parsing). |
| **Task extraction** | Prompt + parse pipeline; **task list** UI; statuses: **not started**, **in progress**, **completed** (align FR 7.4 with 7.7 if you also use “on hold” — pick one scheme in the app). |
| **Note ↔ AI UI** | Show **summary alongside** the note; actions for summary, title/tags, extract tasks; merge suggestions into A’s note model. |
| **Search & filtering** | Keyword search (title, body, tags); filters: **status** (e.g. All / In Progress / Completed) and **creation date**; works with A’s notes and B’s task linkage. |
| **Performance** | AI off the UI thread; timeouts so the UI stays responsive (NFR 8.2). |

**Complexity:** High — Gemini prompts/parsing, tasks domain, search.

---

## Balance summary

| Dimension | Person A | Person B |
|-----------|----------|----------|
| **Screens / UX** | Auth + note list / detail / editor + sorting + translation UI | AI panels + tasks + search/filter |
| **Hard problems** | Schema, persistence, auth, Translate errors/locales | Prompt reliability, API failures, tasks + search correctness |
| **External systems** | Local + auth provider + **Google Translate** | **Gemini** only |
| **Integration** | Defines note/tag storage; translation fields B does not need to own | Extends with tasks, filters, AI-generated fields on notes |

---

## Shared — sync early

1. **Data model** — Note: title, body, tags, `createdAt`, optional summary/translation fields. Task: `noteId`, text, `status`, order.
2. **Navigation** — Where Tasks, AI actions, and Search live.
3. **Secrets** — Environment / `--dart-define`; HTTPS for APIs (NFR 8.3).
4. **Definition of done** — e.g. summary on a long note; status filter correct; unauthenticated users cannot reach protected routes.

---

## Suggested timeline (reduces blocking)

### Week 1

- **A:** App scaffold, auth, empty note list, SQLite note table.
- **B:** Gemini sandbox, service classes, loading/error patterns (can use mock screens).
- **A (parallel):** Google Translate sandbox or stub service + language list (can hook to UI later).

### Week 2

- **A:** Full note CRUD, tags on notes, sorting; wire **translation** on note detail (or dedicated view).
- **B:** Wire Gemini to real notes; task extraction + task persistence; summary side-by-side with note.

### Week 3

- **B:** Search/filter on notes and tasks.
- **Both:** Polish, NFR pass (e.g. 3s targets where realistic), documentation and test notes for deliverables.

---

## Optional adjustment

If one person prefers **more UI** and the other **more integration**:

- Move **search/filter UI + task list UI** toward the UI-focused person.
- Keep **Gemini + prompts + task parsing + DB writes for tasks** with the integration-focused person; **Translate** stays with A if that person prefers APIs on the “core” side.

Avoid splitting so one person owns **all** APIs and **all** UI — that unbalances risk and review load.

---

## Proposal cross-reference

| Proposal section | Primary owner |
|------------------|---------------|
| FR 7.1 User authentication | Person A |
| FR 7.2 Note creation & management | Person A |
| FR 7.3 AI summarization | Person B |
| FR 7.4 Task extraction | Person B |
| FR 7.5 Title and tag generation | Person B |
| FR 7.6 Multilingual translation | Person A |
| FR 7.7 Search and filtering | Person B (queries A’s note data + B’s task/status) |
| SQLite / local storage | Person A (schema); Person B (task rows + any AI cache fields agreed together) |

---

*Generated for team planning — Notely AI.*
