import 'dart:async';
import 'package:flutter/material.dart';
import 'task.dart';
import '../services/api_service.dart';

class NoteStore {
  NoteStore._();

  // ── Presets ────────────────────────────────────────────────────────────────
  static const List<LinearGradient> gradients = [
    LinearGradient(
      colors: [Color(0xFF9F7AEA), Color(0xFFF687B3)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    LinearGradient(
      colors: [Color(0xFFFF9A6B), Color(0xFFFFB088)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    LinearGradient(
      colors: [Color(0xFF7AB8F5), Color(0xFF9BC5F7)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    LinearGradient(
      colors: [Color(0xFF48BB78), Color(0xFF68D391)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    LinearGradient(
      colors: [Color(0xFFED8936), Color(0xFFF6AD55)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    LinearGradient(
      colors: [Color(0xFF667EEA), Color(0xFF764BA2)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
  ];

  static const List<IconData> gradientIcons = [
    Icons.call_made,
    Icons.pause,
    Icons.call_received,
    Icons.note,
    Icons.work,
    Icons.star,
    Icons.bookmark,
    Icons.event,
  ];

  // ── In-memory state ────────────────────────────────────────────────────────
  static final List<Map<String, dynamic>> notes = [];
  static final Map<String, Map<String, dynamic>> _aiMeta = {};
  static final Map<String, List<Task>> _tasks = {};
  static bool _initialized = false;

  // ── Initialization (load from API) ─────────────────────────────────────────
  static Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    try {
      final results = await Future.wait([
        ApiService.instance.getNotes(),
        ApiService.instance.getTasks(),
      ]);
      final notesData = results[0]['notes'] as List? ?? [];
      final tasksData = results[1]['tasks'] as List? ?? [];

      notes.clear();
      _aiMeta.clear();
      _tasks.clear();

      for (final raw in notesData) {
        final n = raw as Map<String, dynamic>;
        notes.add(_fromApiNote(n));
        final id = n['_id'] as String;
        final hasAi = n['summary'] != null ||
            n['suggestedTitle'] != null ||
            (n['tags'] as List?)?.isNotEmpty == true;
        if (hasAi) {
          _aiMeta[id] = {
            if (n['summary'] != null) 'summary': n['summary'] as String,
            if (n['suggestedTitle'] != null)
              'suggestedTitle': n['suggestedTitle'] as String,
            'tags': List<String>.from((n['tags'] as List?) ?? []),
          };
        }
      }

      for (final raw in tasksData) {
        final t = raw as Map<String, dynamic>;
        _addApiTaskToCache(t);
      }
    } catch (e) {
      debugPrint('NoteStore.initialize error: $e');
      // Stays empty — user will see "no notes" screen
    }
  }

  static void reset() {
    notes.clear();
    _aiMeta.clear();
    _tasks.clear();
    _initialized = false;
  }

  // ── Note CRUD ──────────────────────────────────────────────────────────────
  static Future<void> addNote({
    required String title,
    required String description,
    required String status,
    required int colorIndex,
    required int iconIndex,
  }) async {
    final ci = colorIndex.clamp(0, gradients.length - 1);
    final ii = iconIndex.clamp(0, gradientIcons.length - 1);
    final dateTime = _formatNow();

    try {
      final data = await ApiService.instance.createNote({
        'title': title,
        'description': description,
        'dateTime': dateTime,
        'status': status,
        'colorIndex': ci,
        'iconIndex': ii,
      });
      notes.add(_fromApiNote(data['note'] as Map<String, dynamic>));
    } catch (e) {
      debugPrint('addNote error: $e');
      // Optimistic local fallback
      final id = DateTime.now().millisecondsSinceEpoch.toString();
      notes.add({
        'id': id,
        'title': title,
        'description': description,
        'dateTime': dateTime,
        'status': status,
        'color': gradients[ci],
        'icon': gradientIcons[ii],
        'colorIndex': ci,
        'iconIndex': ii,
      });
    }
  }

  static void updateNote(String id, String title, String description) {
    final note = notes.firstWhere((n) => n['id'] == id, orElse: () => {});
    if (note.isEmpty) return;
    note['title'] = title;
    note['description'] = description;
    unawaited(ApiService.instance.updateNote(id, {'title': title, 'description': description}));
  }

  static void deleteNote(String id) {
    notes.removeWhere((n) => n['id'] == id);
    _aiMeta.remove(id);
    _tasks.remove(id);
    unawaited(ApiService.instance.deleteNote(id));
  }

  // ── AI metadata ────────────────────────────────────────────────────────────
  static Map<String, dynamic>? aiMeta(String noteId) => _aiMeta[noteId];

  static void setAiMeta(String noteId, Map<String, dynamic> data) {
    _aiMeta[noteId] = {...?_aiMeta[noteId], ...data};
    unawaited(ApiService.instance.updateNote(noteId, {
      if (data['summary'] != null) 'summary': data['summary'],
      if (data['suggestedTitle'] != null) 'suggestedTitle': data['suggestedTitle'],
      if (data['tags'] != null) 'tags': data['tags'],
    }));
  }

  // ── Tasks ──────────────────────────────────────────────────────────────────
  static List<Task> tasks(String noteId) => _tasks[noteId] ?? [];

  static void setTasks(String noteId, List<Task> taskList) {
    _tasks[noteId] = taskList;
    unawaited(ApiService.instance.batchSaveTasks(
      noteId: noteId,
      tasks: taskList
          .map((t) => {
                '_id': t.id,
                'text': t.text,
                'status': t.status.toString().split('.').last,
                'order': t.order,
              })
          .toList(),
    ));
  }

  static List<Task> get allTasks =>
      _tasks.values.expand((list) => list).toList();

  static void cycleTaskStatus(String taskId) {
    for (final list in _tasks.values) {
      final idx = list.indexWhere((t) => t.id == taskId);
      if (idx == -1) continue;
      final next = _nextStatus(list[idx].status);
      list[idx] = list[idx].copyWith(status: next, updatedAt: DateTime.now());
      unawaited(ApiService.instance.updateTask(taskId, {
        'status': next.toString().split('.').last,
      }));
      return;
    }
  }

  static TaskStatus _nextStatus(TaskStatus s) => switch (s) {
        TaskStatus.notStarted => TaskStatus.inProgress,
        TaskStatus.inProgress => TaskStatus.completed,
        TaskStatus.completed => TaskStatus.notStarted,
      };

  static String noteTitleFor(String noteId) {
    final note = notes.firstWhere(
      (n) => n['id'] == noteId,
      orElse: () => {'title': 'Unknown note'},
    );
    return note['title'] as String? ?? 'Unknown note';
  }

  // ── Search / filter ────────────────────────────────────────────────────────
  static List<Map<String, dynamic>> search({
    String query = '',
    String statusFilter = 'All',
  }) {
    var result = List<Map<String, dynamic>>.from(notes);

    if (statusFilter != 'All') {
      result = result.where((n) => n['status'] == statusFilter).toList();
    }

    final q = query.trim().toLowerCase();
    if (q.isNotEmpty) {
      result = result.where((n) {
        final title = (n['title'] as String? ?? '').toLowerCase();
        final desc = (n['description'] as String? ?? '').toLowerCase();
        final meta = aiMeta(n['id'] as String);
        final tags = ((meta?['tags'] as List?)?.cast<String>() ?? [])
            .map((t) => t.toLowerCase())
            .join(' ');
        return title.contains(q) || desc.contains(q) || tags.contains(q);
      }).toList();
    }

    return result;
  }

  // ── Helpers ────────────────────────────────────────────────────────────────
  static Map<String, dynamic> _fromApiNote(Map<String, dynamic> n) {
    final ci = (n['colorIndex'] as num?)?.toInt() ?? 0;
    final ii = (n['iconIndex'] as num?)?.toInt() ?? 0;
    final safeCI = ci.clamp(0, gradients.length - 1);
    final safeII = ii.clamp(0, gradientIcons.length - 1);
    return {
      'id': n['_id'] as String,
      'title': n['title'] as String? ?? '',
      'description': n['description'] as String? ?? '',
      'dateTime': n['dateTime'] as String? ?? '',
      'status': n['status'] as String? ?? 'In Progress',
      'color': gradients[safeCI],
      'icon': gradientIcons[safeII],
      'colorIndex': safeCI,
      'iconIndex': safeII,
    };
  }

  static void _addApiTaskToCache(Map<String, dynamic> t) {
    final noteId = t['noteId'] as String;
    final status = TaskStatus.values.firstWhere(
      (e) => e.toString().split('.').last == (t['status'] as String?),
      orElse: () => TaskStatus.notStarted,
    );
    final task = Task(
      id: t['_id'] as String,
      noteId: noteId,
      text: t['text'] as String,
      status: status,
      order: (t['order'] as num?)?.toInt() ?? 0,
      createdAt: t['createdAt'] != null
          ? DateTime.tryParse(t['createdAt'] as String) ?? DateTime.now()
          : DateTime.now(),
    );
    _tasks.putIfAbsent(noteId, () => []).add(task);
  }

  static String _formatNow() {
    final now = DateTime.now();
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sept', 'Oct', 'Nov', 'Dec',
    ];
    final hour = now.hour == 0
        ? 12
        : now.hour > 12
            ? now.hour - 12
            : now.hour;
    final ampm = now.hour >= 12 ? 'PM' : 'AM';
    final min = now.minute.toString().padLeft(2, '0');
    return '${now.day} ${months[now.month - 1]}. ${now.year} $hour:$min $ampm';
  }
}
