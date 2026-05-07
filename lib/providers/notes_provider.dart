import 'package:flutter/foundation.dart';

import '../models/note.dart';
import '../models/note_task.dart';
import '../services/notes_api_client.dart';
import '../services/token_storage.dart';

class NotesProvider extends ChangeNotifier {
  NotesProvider({
    required NotesApiClient apiClient,
    required TokenStorage tokenStorage,
  })  : _api = apiClient,
        _tokenStorage = tokenStorage;

  /// Persisted title for the dashboard-hidden inbox note that holds manually added tasks.
  static const String kManualTasksInboxTitle = 'Manual tasks';

  final NotesApiClient _api;
  final TokenStorage _tokenStorage;

  List<Note> _notes = [];
  bool _loading = false;
  String? _lastError;

  List<Note> get notes => List.unmodifiable(_notes);
  bool get isLoading => _loading;
  String? get lastError => _lastError;

  static bool isLocalDraftId(String id) => id.startsWith('note_');

  void clearError() {
    _lastError = null;
    notifyListeners();
  }

  /// Clears in-memory notes after logout (no API call).
  void resetLocal() {
    _notes = [];
    _lastError = null;
    notifyListeners();
  }

  Future<void> load() async {
    _loading = true;
    _lastError = null;
    notifyListeners();

    final token = await _tokenStorage.readAccessToken();
    if (token == null || token.isEmpty) {
      _notes = [];
      _loading = false;
      notifyListeners();
      return;
    }

    try {
      final loaded = await _api.listNotes(token);
      loaded.sort((a, b) => b.updatedAtMs.compareTo(a.updatedAtMs));
      _notes = loaded;
    } catch (e, st) {
      debugPrint('Notes load failed: $e\n$st');
      _lastError = _messageForError(e, fallback: 'Could not load notes from the server.');
      _notes = [];
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  /// Returns the persisted note from the server, or `null` on failure.
  Future<Note?> saveNote(Note note) async {
    final token = await _tokenStorage.readAccessToken();
    if (token == null || token.isEmpty) {
      _lastError = 'Sign in to save notes.';
      notifyListeners();
      return null;
    }

    final snapshot = List<Note>.from(_notes);
    try {
      final Note saved;
      if (isLocalDraftId(note.id)) {
        saved = await _api.createNote(token, note);
        _upsertNote(saved);
      } else {
        saved = await _api.updateNote(token, note);
        _upsertNote(saved);
      }
      _sortByRecent();
      _lastError = null;
      notifyListeners();
      return saved;
    } catch (e, st) {
      debugPrint('Notes save failed: $e\n$st');
      _notes = snapshot;
      _lastError = _messageForError(e, fallback: 'Could not save note. Try again.');
      notifyListeners();
      return null;
    }
  }

  /// Calls Groq-backed extraction on the server and refreshes the note in memory.
  Future<Note?> extractTasksFromNote(String noteId) async {
    if (isLocalDraftId(noteId)) {
      _lastError = 'Save the note before extracting tasks.';
      notifyListeners();
      return null;
    }

    final token = await _tokenStorage.readAccessToken();
    if (token == null || token.isEmpty) {
      _lastError = 'Sign in to extract tasks.';
      notifyListeners();
      return null;
    }

    try {
      final note = await _api.extractTasks(token, noteId);
      _upsertNote(note);
      _sortByRecent();
      _lastError = null;
      notifyListeners();
      return note;
    } catch (e, st) {
      debugPrint('Extract tasks failed: $e\n$st');
      _lastError = _messageForError(e, fallback: 'Could not extract tasks. Try again.');
      notifyListeners();
      return null;
    }
  }

  /// Updates one extracted task’s status and PATCHes the note on the server.
  Future<bool> updateExtractedTaskStatus(String noteId, int taskIndex, String status) async {
    const allowed = {'not_started', 'in_progress', 'completed'};
    if (!allowed.contains(status)) {
      _lastError = 'Invalid task status.';
      notifyListeners();
      return false;
    }
    if (isLocalDraftId(noteId)) {
      _lastError = 'Save the note before updating tasks.';
      notifyListeners();
      return false;
    }

    final noteIdx = _notes.indexWhere((n) => n.id == noteId);
    if (noteIdx < 0) {
      _lastError = 'Note not found.';
      notifyListeners();
      return false;
    }

    final note = _notes[noteIdx];
    final tasks = note.tasks;
    if (tasks == null || taskIndex < 0 || taskIndex >= tasks.length) {
      _lastError = 'Task not found.';
      notifyListeners();
      return false;
    }

    final nextTasks = List<NoteTask>.from(tasks);
    nextTasks[taskIndex] = nextTasks[taskIndex].copyWith(status: status);
    final saved = await saveNote(note.copyWith(tasks: nextTasks));
    return saved != null;
  }

  /// Sets a task’s calendar day (`YYYY-MM-DD`) or clears the override so the note’s updated date is used.
  Future<bool> updateExtractedTaskDueDate(
    String noteId,
    int taskIndex, {
    DateTime? localDay,
    bool clearOverride = false,
  }) async {
    if (!clearOverride && localDay == null) {
      _lastError = 'Choose a date or clear the override.';
      notifyListeners();
      return false;
    }
    if (isLocalDraftId(noteId)) {
      _lastError = 'Save the note before updating tasks.';
      notifyListeners();
      return false;
    }

    final noteIdx = _notes.indexWhere((n) => n.id == noteId);
    if (noteIdx < 0) {
      _lastError = 'Note not found.';
      notifyListeners();
      return false;
    }

    final note = _notes[noteIdx];
    final tasks = note.tasks;
    if (tasks == null || taskIndex < 0 || taskIndex >= tasks.length) {
      _lastError = 'Task not found.';
      notifyListeners();
      return false;
    }

    final nextTasks = List<NoteTask>.from(tasks);
    if (clearOverride) {
      nextTasks[taskIndex] = nextTasks[taskIndex].copyWith(clearDueDateKey: true);
    } else {
      final key = NoteTask.localDateKeyFromLocalDay(localDay!);
      nextTasks[taskIndex] = nextTasks[taskIndex].copyWith(dueDateKey: key);
    }
    final saved = await saveNote(note.copyWith(tasks: nextTasks));
    return saved != null;
  }

  Note? findManualTasksInboxNote() {
    for (final n in _notes) {
      if (n.dashboardHidden && n.title.trim() == kManualTasksInboxTitle) return n;
    }
    return null;
  }

  /// Ensures a server-backed inbox note exists for manual tasks (hidden from the notes dashboard).
  Future<Note?> ensureManualTasksNote() async {
    final existing = findManualTasksInboxNote();
    if (existing != null && !isLocalDraftId(existing.id)) return existing;

    final draft = Note.newDraft(
      title: kManualTasksInboxTitle,
      description: '',
      status: 'In Progress',
    ).copyWith(dashboardHidden: true);

    return saveNote(draft);
  }

  Future<bool> appendNoteTask(String noteId, NoteTask task) async {
    if (task.title.trim().isEmpty) {
      _lastError = 'Task title cannot be empty.';
      notifyListeners();
      return false;
    }
    if (isLocalDraftId(noteId)) {
      _lastError = 'Save the note before adding tasks.';
      notifyListeners();
      return false;
    }

    final noteIdx = _notes.indexWhere((n) => n.id == noteId);
    if (noteIdx < 0) {
      _lastError = 'Note not found.';
      notifyListeners();
      return false;
    }

    final note = _notes[noteIdx];
    final tasks = note.tasks ?? <NoteTask>[];
    final nextTasks = [...tasks, task];
    final saved = await saveNote(note.copyWith(tasks: nextTasks));
    return saved != null;
  }

  Future<bool> replaceNoteTaskAt(String noteId, int taskIndex, NoteTask task) async {
    if (task.title.trim().isEmpty) {
      _lastError = 'Task title cannot be empty.';
      notifyListeners();
      return false;
    }
    if (isLocalDraftId(noteId)) {
      _lastError = 'Save the note before updating tasks.';
      notifyListeners();
      return false;
    }

    final noteIdx = _notes.indexWhere((n) => n.id == noteId);
    if (noteIdx < 0) {
      _lastError = 'Note not found.';
      notifyListeners();
      return false;
    }

    final note = _notes[noteIdx];
    final tasks = note.tasks;
    if (tasks == null || taskIndex < 0 || taskIndex >= tasks.length) {
      _lastError = 'Task not found.';
      notifyListeners();
      return false;
    }

    final nextTasks = List<NoteTask>.from(tasks);
    nextTasks[taskIndex] = task;
    final saved = await saveNote(note.copyWith(tasks: nextTasks));
    return saved != null;
  }

  Future<bool> deleteNoteTaskAt(String noteId, int taskIndex) async {
    if (isLocalDraftId(noteId)) {
      _lastError = 'Save the note before deleting tasks.';
      notifyListeners();
      return false;
    }

    final noteIdx = _notes.indexWhere((n) => n.id == noteId);
    if (noteIdx < 0) {
      _lastError = 'Note not found.';
      notifyListeners();
      return false;
    }

    final note = _notes[noteIdx];
    final tasks = note.tasks;
    if (tasks == null || taskIndex < 0 || taskIndex >= tasks.length) {
      _lastError = 'Task not found.';
      notifyListeners();
      return false;
    }

    final nextTasks = List<NoteTask>.from(tasks)..removeAt(taskIndex);
    final saved = await saveNote(note.copyWith(tasks: nextTasks));
    return saved != null;
  }

  Future<bool> deleteNote(String id) async {
    final token = await _tokenStorage.readAccessToken();
    if (token == null || token.isEmpty) {
      _lastError = 'Sign in to delete notes.';
      notifyListeners();
      return false;
    }

    if (isLocalDraftId(id)) {
      _notes.removeWhere((n) => n.id == id);
      notifyListeners();
      return true;
    }

    final snapshot = List<Note>.from(_notes);
    try {
      await _api.deleteNote(token, id);
      _notes.removeWhere((n) => n.id == id);
      _lastError = null;
      notifyListeners();
      return true;
    } catch (e, st) {
      debugPrint('Notes delete failed: $e\n$st');
      _notes = snapshot;
      _lastError = _messageForError(e, fallback: 'Could not delete note. Try again.');
      notifyListeners();
      return false;
    }
  }

  void _upsertNote(Note note) {
    final idx = _notes.indexWhere((n) => n.id == note.id);
    if (idx >= 0) {
      _notes[idx] = note;
    } else {
      _notes.insert(0, note);
    }
  }

  void _sortByRecent() {
    _notes.sort((a, b) => b.updatedAtMs.compareTo(a.updatedAtMs));
  }

  String _messageForError(Object e, {required String fallback}) {
    if (e is NotesApiException) return e.message;
    return fallback;
  }
}
