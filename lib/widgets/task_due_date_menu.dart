import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/note_task.dart';
import '../providers/notes_provider.dart';

/// Opens a calendar picker styled like the rest of the app (lavender / purple).
Future<DateTime?> showAppStyledTaskDatePicker(
  BuildContext context, {
  required DateTime initialDate,
}) {
  const purple = Color(0xFF6B46C1);
  const lavender = Color(0xFFA78BFA);

  return showDatePicker(
    context: context,
    initialDate: initialDate,
    firstDate: DateTime(2020),
    lastDate: DateTime(2040),
    builder: (ctx, child) {
      final base = Theme.of(ctx);
      return Theme(
        data: base.copyWith(
          colorScheme: base.colorScheme.copyWith(
            primary: purple,
            onPrimary: Colors.white,
            secondary: lavender,
            onSecondary: Colors.white,
            surface: Colors.white,
            onSurface: const Color(0xFF1A1A1A),
          ),
          datePickerTheme: DatePickerThemeData(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            elevation: 8,
            shadowColor: purple.withValues(alpha: 0.18),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
            headerBackgroundColor: purple,
            headerForegroundColor: Colors.white,
            weekdayStyle: TextStyle(
              fontFamily: 'Roboto',
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade800,
              fontSize: 13,
            ),
            dayStyle: const TextStyle(fontFamily: 'Roboto', fontSize: 14),
            yearStyle: const TextStyle(fontFamily: 'Roboto', fontWeight: FontWeight.w600),
            todayForegroundColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.selected)) return Colors.white;
              return purple;
            }),
            todayBackgroundColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.selected)) return lavender;
              return Colors.transparent;
            }),
            dayForegroundColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.selected)) return Colors.white;
              return null;
            }),
            dayBackgroundColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.selected)) return purple;
              return null;
            }),
            cancelButtonStyle: TextButton.styleFrom(foregroundColor: Colors.grey.shade700),
            confirmButtonStyle: TextButton.styleFrom(
              foregroundColor: purple,
              textStyle: const TextStyle(fontWeight: FontWeight.w700, fontFamily: 'Roboto'),
            ),
          ),
          textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(foregroundColor: purple),
          ),
        ),
        child: child!,
      );
    },
  );
}

/// Lavender bottom sheet for choosing / clearing a task calendar day (same UX as task rows).
Future<String?> showTaskDueDateScheduleSheet(
  BuildContext context, {
  required String summaryLine,
}) {
  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.35),
    isScrollControlled: true,
    builder: (sheetCtx) => TaskDueDateScheduleSheet(summaryLine: summaryLine),
  );
}

/// Calendar menu for an extracted task: bottom sheet + branded date picker.
class TaskDueDateMenuButton extends StatelessWidget {
  const TaskDueDateMenuButton({
    super.key,
    required this.noteId,
    required this.noteUpdatedAtMs,
    required this.taskIndex,
    required this.task,
    this.lightOnDark = false,
    this.dense = true,
  });

  final String noteId;
  final int noteUpdatedAtMs;
  final int taskIndex;
  final NoteTask task;

  /// Translucent chip on gradient task cards.
  final bool lightOnDark;

  /// Smaller tap target when true (e.g. dense rows).
  final bool dense;

  static const Color _purple = Color(0xFF6B46C1);
  static const Color _chipFill = Color(0xFFF3F0FF);
  static const Color _stroke = Color(0xFFE8E4F5);

  Future<void> _showScheduleSheet(BuildContext context) async {
    final provider = context.read<NotesProvider>();
    final initial = task.effectiveLocalDay(noteUpdatedAtMs);
    final locale = MaterialLocalizations.of(context);
    final currentLabel = locale.formatMediumDate(initial);

    final action = await showTaskDueDateScheduleSheet(
      context,
      summaryLine: 'Scheduled for $currentLabel',
    );

    if (!context.mounted || action == null) return;

    if (action == 'note') {
      final ok = await provider.updateExtractedTaskDueDate(
        noteId,
        taskIndex,
        clearOverride: true,
      );
      if (!context.mounted) return;
      if (!ok && provider.lastError != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(provider.lastError!)),
        );
      }
      return;
    }

    if (action == 'pick') {
      final picked = await showAppStyledTaskDatePicker(
        context,
        initialDate: initial,
      );
      if (!context.mounted || picked == null) return;

      final ok = await provider.updateExtractedTaskDueDate(
        noteId,
        taskIndex,
        localDay: picked,
      );
      if (!context.mounted) return;
      if (!ok && provider.lastError != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(provider.lastError!)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final fg = lightOnDark ? Colors.white.withValues(alpha: 0.95) : _purple;
    final bg = lightOnDark ? Colors.white.withValues(alpha: 0.22) : _chipFill;
    final padH = dense ? 8.0 : 10.0;
    final padV = dense ? 5.0 : 7.0;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _showScheduleSheet(context),
        borderRadius: BorderRadius.circular(12),
        splashColor: _purple.withValues(alpha: 0.12),
        highlightColor: _purple.withValues(alpha: 0.06),
        child: Ink(
          padding: EdgeInsets.symmetric(horizontal: padH, vertical: padV),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(12),
            border: lightOnDark ? Border.all(color: Colors.white.withValues(alpha: 0.38)) : Border.all(color: _stroke.withValues(alpha: 0.65)),
          ),
          child: Icon(Icons.event_rounded, size: dense ? 16 : 18, color: fg),
        ),
      ),
    );
  }
}

/// Lavender sheet: pick a branded calendar date or fall back to the note’s update day.
class TaskDueDateScheduleSheet extends StatelessWidget {
  const TaskDueDateScheduleSheet({
    super.key,
    required this.summaryLine,
  });

  /// Shown in the highlighted summary row (e.g. scheduled-for date or a no-date explanation).
  final String summaryLine;

  static const Color _purple = Color(0xFF6B46C1);
  static const Color _lavenderSurface = Color(0xFFF9F8FD);
  static const Color _stroke = Color(0xFFE8E4F5);

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: _lavenderSurface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Color(0x1A6B46C1),
            blurRadius: 24,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: _stroke),
                      boxShadow: [
                        BoxShadow(
                          color: _purple.withValues(alpha: 0.08),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(Icons.event_available_rounded, color: _purple, size: 24),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Task date',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                            color: Colors.grey.shade900,
                            fontFamily: 'Roboto',
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Works on the Tasks tab and in notes.',
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.35,
                            color: Colors.grey.shade600,
                            fontFamily: 'Roboto',
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _stroke),
                ),
                child: Row(
                  children: [
                    Icon(Icons.today_rounded, size: 20, color: Colors.grey.shade600),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        summaryLine,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade800,
                          fontFamily: 'Roboto',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              _ScheduleSheetTile(
                icon: Icons.calendar_month_rounded,
                title: 'Pick a date',
                subtitle: 'Choose a day on the calendar',
                onTap: () => Navigator.pop(context, 'pick'),
              ),
              const SizedBox(height: 10),
              _ScheduleSheetTile(
                icon: Icons.sticky_note_2_outlined,
                title: 'Match note date',
                subtitle: 'Same day as this note’s last update',
                onTap: () => Navigator.pop(context, 'note'),
              ),
              const SizedBox(height: 14),
              TextButton(
                onPressed: () => Navigator.pop(context),
                style: TextButton.styleFrom(
                  foregroundColor: Colors.grey.shade700,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: const Text(
                  'Cancel',
                  style: TextStyle(fontWeight: FontWeight.w600, fontFamily: 'Roboto'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScheduleSheetTile extends StatelessWidget {
  const _ScheduleSheetTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  static const Color _purple = Color(0xFF6B46C1);
  static const Color _stroke = Color(0xFFE8E4F5);

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 0,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(18)),
        side: BorderSide(color: _stroke),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        splashColor: _purple.withValues(alpha: 0.08),
        highlightColor: _purple.withValues(alpha: 0.04),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: const Color(0xFFF3F0FF),
                child: Icon(icon, color: _purple, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.grey.shade900,
                        fontFamily: 'Roboto',
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.3,
                        color: Colors.grey.shade600,
                        fontFamily: 'Roboto',
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: Colors.grey.shade400, size: 26),
            ],
          ),
        ),
      ),
    );
  }
}
