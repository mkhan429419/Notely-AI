/// AI-extracted task stored on a [Note] (`not_started` | `in_progress` | `completed`).
class NoteTask {
  NoteTask({
    required this.title,
    required this.status,
    this.dueDateKey,
  });

  final String title;

  /// Server values: `not_started`, `in_progress`, `completed`.
  final String status;

  /// Optional local calendar day as `YYYY-MM-DD`. When null, UI uses the parent note’s [updatedAtMs] day.
  final String? dueDateKey;

  /// Local midnight for [dueDateKey], or parent note’s updated date when unset.
  DateTime effectiveLocalDay(int noteUpdatedAtMs) {
    final dk = dueDateKey;
    if (dk != null && dk.isNotEmpty) {
      try {
        return parseLocalDayKey(dk);
      } catch (_) {
        /* fall through */
      }
    }
    final u = DateTime.fromMillisecondsSinceEpoch(noteUpdatedAtMs);
    return DateTime(u.year, u.month, u.day);
  }

  static DateTime parseLocalDayKey(String key) {
    final parts = key.split('-');
    if (parts.length != 3) throw FormatException('Invalid dueDateKey', key);
    return DateTime(int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
  }

  static String localDateKeyFromLocalDay(DateTime localDay) {
    final d = DateTime(localDay.year, localDay.month, localDay.day);
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  Map<String, dynamic> toJson() => {
        'title': title,
        'status': status,
        if (dueDateKey != null && dueDateKey!.isNotEmpty) 'dueDateKey': dueDateKey,
      };

  factory NoteTask.fromJson(Map<String, dynamic> json) {
    final dkRaw = json['dueDateKey'];
    String? dk;
    if (dkRaw is String && dkRaw.trim().isNotEmpty) {
      dk = dkRaw.trim();
    }
    return NoteTask(
      title: json['title'] as String? ?? '',
      status: json['status'] as String? ?? 'not_started',
      dueDateKey: dk,
    );
  }

  NoteTask copyWith({
    String? title,
    String? status,
    String? dueDateKey,
    bool clearDueDateKey = false,
  }) {
    return NoteTask(
      title: title ?? this.title,
      status: status ?? this.status,
      dueDateKey: clearDueDateKey ? null : (dueDateKey ?? this.dueDateKey),
    );
  }
}
