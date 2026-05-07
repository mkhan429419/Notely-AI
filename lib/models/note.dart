import 'package:flutter/material.dart';

import 'note_task.dart';

/// Persisted note for local storage and the dashboard / detail screens.
class Note {
  Note({
    required this.id,
    required this.title,
    required this.description,
    required this.status,
    required this.iconCodePoint,
    required this.colorStartArgb,
    required this.colorEndArgb,
    required this.updatedAtMs,
    this.dashboardHidden = false,
    this.items,
    this.tasks,
  });

  final String id;
  final String title;
  final String description;

  /// Matches dashboard filters: `'In Progress'` or `'On Hold'`.
  final String status;
  final int iconCodePoint;
  final int colorStartArgb;
  final int colorEndArgb;
  final int updatedAtMs;

  /// When true, the note is omitted from the dashboard list (e.g. manual-task inbox).
  final bool dashboardHidden;
  final List<String>? items;

  /// Groq-extracted tasks with workflow status (distinct from [status]).
  final List<NoteTask>? tasks;

  IconData get iconData => IconData(iconCodePoint, fontFamily: 'MaterialIcons');

  LinearGradient get cardGradient => LinearGradient(
        colors: [
          Color(colorStartArgb),
          Color(colorEndArgb),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );

  String get dateTimeLabel => NoteFormatting.dateTimeLine(updatedAtMs, status);

  Note copyWith({
    String? id,
    String? title,
    String? description,
    String? status,
    int? iconCodePoint,
    int? colorStartArgb,
    int? colorEndArgb,
    int? updatedAtMs,
    bool? dashboardHidden,
    List<String>? items,
    bool clearItems = false,
    List<NoteTask>? tasks,
    bool clearTasks = false,
  }) {
    return Note(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      status: status ?? this.status,
      iconCodePoint: iconCodePoint ?? this.iconCodePoint,
      colorStartArgb: colorStartArgb ?? this.colorStartArgb,
      colorEndArgb: colorEndArgb ?? this.colorEndArgb,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
      dashboardHidden: dashboardHidden ?? this.dashboardHidden,
      items: clearItems ? null : (items ?? this.items),
      tasks: clearTasks ? null : (tasks ?? this.tasks),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'status': status,
        'iconCodePoint': iconCodePoint,
        'colorStartArgb': colorStartArgb,
        'colorEndArgb': colorEndArgb,
        'updatedAtMs': updatedAtMs,
        if (dashboardHidden) 'dashboardHidden': true,
        if (items != null && items!.isNotEmpty) 'items': items,
        if (tasks != null) 'tasks': tasks!.map((t) => t.toJson()).toList(),
      };

  factory Note.fromJson(Map<String, dynamic> json) {
    List<String>? parsedItems;
    final rawItems = json['items'];
    if (rawItems is List) {
      parsedItems = rawItems.map((e) => e.toString()).toList();
    }
    List<NoteTask>? parsedTasks;
    final rawTasks = json['tasks'];
    if (rawTasks is List) {
      parsedTasks = rawTasks
          .map((e) => NoteTask.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    final rawId = json['id'] ?? json['_id'];
    if (rawId == null) {
      throw const FormatException('Note JSON missing id');
    }
    return Note(
      id: rawId.toString(),
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      status: json['status'] as String? ?? 'In Progress',
      iconCodePoint: (json['iconCodePoint'] as num?)?.toInt() ?? Icons.note.codePoint,
      colorStartArgb:
          (json['colorStartArgb'] as num?)?.toInt() ?? NotePalette.defaultStartArgb,
      colorEndArgb: (json['colorEndArgb'] as num?)?.toInt() ?? NotePalette.defaultEndArgb,
      updatedAtMs: (json['updatedAtMs'] as num?)?.toInt() ??
          DateTime.now().millisecondsSinceEpoch,
      dashboardHidden: json['dashboardHidden'] == true,
      items: parsedItems,
      tasks: parsedTasks,
    );
  }

  factory Note.newDraft({
    required String title,
    required String description,
    required String status,
    int presetIndex = 0,
  }) {
    final preset = NotePalette.preset(presetIndex);
    final now = DateTime.now().millisecondsSinceEpoch;
    return Note(
      id: 'note_$now',
      title: title,
      description: description,
      status: status,
      iconCodePoint: preset.icon.codePoint,
      colorStartArgb: preset.start.toARGB32(),
      colorEndArgb: preset.end.toARGB32(),
      updatedAtMs: now,
      dashboardHidden: false,
    );
  }
}

class NotePalette {
  NotePalette._();

  static const int defaultStartArgb = 0xFF9F7AEA;
  static const int defaultEndArgb = 0xFFF687B3;

  static ({IconData icon, Color start, Color end}) preset(int index) {
    const presets = <({IconData icon, Color start, Color end})>[
      (
        icon: Icons.call_made,
        start: Color(0xFF9F7AEA),
        end: Color(0xFFF687B3),
      ),
      (
        icon: Icons.pause,
        start: Color(0xFFFF9A6B),
        end: Color(0xFFFFB088),
      ),
      (
        icon: Icons.call_received,
        start: Color(0xFF7AB8F5),
        end: Color(0xFF9BC5F7),
      ),
    ];
    return presets[index.abs() % presets.length];
  }
}

class NoteFormatting {
  NoteFormatting._();

  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sept',
    'Oct',
    'Nov',
    'Dec',
  ];

  /// Single-line label shown on cards (matches previous mock-data style).
  static String dateTimeLine(int updatedAtMs, String status) {
    final dt = DateTime.fromMillisecondsSinceEpoch(updatedAtMs);
    final now = DateTime.now();
    final d = DateTime(dt.year, dt.month, dt.day);
    final today = DateTime(now.year, now.month, now.day);
    if (d == today) {
      return 'Today $status';
    }
    final hour24 = dt.hour;
    final minute = dt.minute;
    final ampm = hour24 >= 12 ? 'PM' : 'AM';
    final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
    final minStr = minute.toString().padLeft(2, '0');
    final datePart =
        '${dt.day} ${_months[dt.month - 1]}. ${dt.year} $hour12:$minStr $ampm';
    return '$datePart $status';
  }

  /// Splits [Note.dateTimeLabel] into two lines for compact app bars.
  static List<String> splitDateTimeLabel(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return const ['', ''];
    }
    final parts = trimmed.split(RegExp(r'\s+'));
    final timeIndex = parts.indexWhere((p) => p.contains(':'));
    if (timeIndex != -1) {
      final date = parts.sublist(0, timeIndex).join(' ');
      final rest = parts.sublist(timeIndex).join(' ');
      return [date, rest];
    }
    return [trimmed, ''];
  }
}
