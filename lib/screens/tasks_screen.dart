import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/note.dart';
import '../models/note_task.dart';
import '../providers/notes_provider.dart';
import '../widgets/delete_confirm_dialog.dart';
import '../widgets/task_due_date_menu.dart';
import '../widgets/task_status_chip_menu.dart';

/// Tasks timeline view: aggregates Groq-extracted tasks from all notes.
class TasksScreen extends StatefulWidget {
  const TasksScreen({
    super.key,
    this.searchQuery = '',
    this.onClearTasksSearch,
  });

  /// Filters tasks by title or parent note title (case-insensitive).
  final String searchQuery;

  /// Clears the tasks tab search query (owned by the parent dashboard).
  final VoidCallback? onClearTasksSearch;

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  /// Matches notes dashboard scaffold (`dashboard_screen.dart`).
  static const Color _kCanvas = Color(0xFFF9F8FD);
  static const Color _kTodayFill = Color(0xFFF3F0FF);

  /// First Monday covered by the week pager (must be a Monday).
  static final DateTime _kCalendarStartMonday = DateTime(2020, 1, 6);

  static const int _kWeekPageCount = 600;

  late DateTime _selectedDate;
  late PageController _weekPageController;
  late int _visibleWeekPage;

  static const List<String> _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static const List<String> _weekdayShort = [
    'Mo',
    'Tu',
    'We',
    'Th',
    'Fr',
    'Sa',
    'Su',
  ];

  /// Full names for main header (week strip still uses [_weekdayShort]).
  static const List<String> _weekdayFull = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  @override
  void initState() {
    super.initState();
    _selectedDate = DateTime.now();
    final initialMonday = _mondayOf(_selectedDate);
    _visibleWeekPage = _pageIndexForMonday(initialMonday);
    _weekPageController = PageController(
      initialPage: _visibleWeekPage,
      viewportFraction: 1,
    );
  }

  @override
  void dispose() {
    _weekPageController.dispose();
    super.dispose();
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  DateTime _mondayOf(DateTime d) {
    final date = DateTime(d.year, d.month, d.day);
    return date.subtract(Duration(days: date.weekday - DateTime.monday));
  }

  int _pageIndexForMonday(DateTime monday) {
    final m = DateTime(monday.year, monday.month, monday.day);
    final days = m.difference(_kCalendarStartMonday).inDays;
    final page = days ~/ 7;
    return page.clamp(0, _kWeekPageCount - 1);
  }

  DateTime _mondayForPageIndex(int page) {
    final p = page.clamp(0, _kWeekPageCount - 1);
    return _kCalendarStartMonday.add(Duration(days: p * 7));
  }

  String _weekRangeLabel(DateTime monday) {
    final sun = monday.add(const Duration(days: 6));
    if (monday.month == sun.month && monday.year == sun.year) {
      return '${_months[monday.month - 1]} ${monday.day}–${sun.day}, ${monday.year}';
    }
    final left = '${_months[monday.month - 1]} ${monday.day}';
    final right = '${_months[sun.month - 1]} ${sun.day}, ${sun.year}';
    return '$left – $right';
  }

  void _nudgeWeekPage(int delta) {
    final target =
        ((_weekPageController.page ?? _visibleWeekPage.toDouble()).round() + delta)
            .clamp(0, _kWeekPageCount - 1);
    _weekPageController.animateToPage(
      target,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }


  String _headerLongDate(DateTime d) =>
      '${_months[d.month - 1]} ${d.day}, ${d.year}';

  String _mainTitle(DateTime selected) {
    final now = DateTime.now();
    if (_isSameDay(selected, now)) return 'Today';
    return _weekdayFull[selected.weekday - 1];
  }

  bool _hasAnyExtractedTask(List<Note> notes) {
    for (final n in notes) {
      final ts = n.tasks;
      if (ts != null && ts.isNotEmpty) return true;
    }
    return false;
  }

  List<_TimelineTask> _aggregateTimelineTasks(
    List<Note> notes,
    DateTime selectedDay,
    String searchQuery,
  ) {
    final q = searchQuery.trim().toLowerCase();
    final pairs =
        <({NoteTask task, String noteTitle, String noteId, int taskIndex, int noteUpdatedAtMs})>[];
    for (final n in notes) {
      final ts = n.tasks;
      if (ts == null || ts.isEmpty) continue;
      for (var i = 0; i < ts.length; i++) {
        final noteTitle = n.title.trim();
        final task = ts[i];
        if (q.isNotEmpty) {
          final nLower = noteTitle.toLowerCase();
          final tLower = task.title.toLowerCase();
          if (!nLower.contains(q) && !tLower.contains(q)) continue;
        }
        pairs.add((
          task: task,
          noteTitle: n.title,
          noteId: n.id,
          taskIndex: i,
          noteUpdatedAtMs: n.updatedAtMs,
        ));
      }
    }

    int rank(String s) {
      switch (s) {
        case 'not_started':
          return 0;
        case 'in_progress':
          return 1;
        case 'completed':
          return 2;
        default:
          return 3;
      }
    }

    pairs.sort((a, b) {
      final c = rank(a.task.status).compareTo(rank(b.task.status));
      if (c != 0) return c;
      return a.task.title.toLowerCase().compareTo(b.task.title.toLowerCase());
    });

    final anchor = DateTime(selectedDay.year, selectedDay.month, selectedDay.day);

    return pairs
        .where((p) {
          final day = p.task.effectiveLocalDay(p.noteUpdatedAtMs);
          return _isSameDay(day, anchor);
        })
        .map((p) {
          final variant = _variantForStatus(p.task.status);
          final meta = p.noteTitle.trim().isEmpty ? 'Note' : p.noteTitle.trim();
          final truncated = meta.length > 42 ? '${meta.substring(0, 39)}…' : meta;
          return _TimelineTask(
            variant: variant,
            timeLabel: truncated,
            title: p.task.title,
            statusValue: p.task.status,
            noteId: p.noteId,
            taskIndex: p.taskIndex,
            noteTask: p.task,
            noteUpdatedAtMs: p.noteUpdatedAtMs,
          );
        })
        .toList();
  }

  _TimelineTaskVariant _variantForStatus(String status) {
    switch (status) {
      case 'in_progress':
        return _TimelineTaskVariant.active;
      case 'completed':
        return _TimelineTaskVariant.done;
      default:
        return _TimelineTaskVariant.upcoming;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<NotesProvider>(
      builder: (context, np, _) {
        final hasAnyTasks = _hasAnyExtractedTask(np.notes);
        final tasks = _aggregateTimelineTasks(np.notes, _selectedDate, widget.searchQuery);
        final visibleMonday = _mondayForPageIndex(_visibleWeekPage);
        final now = DateTime.now();
        final todayNorm = DateTime(now.year, now.month, now.day);

        return ColoredBox(
      color: _kCanvas,
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 16, 22, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _headerLongDate(_selectedDate),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: Colors.grey.shade500,
                      letterSpacing: 0.2,
                      fontFamily: 'Roboto',
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _mainTitle(_selectedDate),
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      letterSpacing: -0.5,
                      color: Colors.black,
                      fontFamily: 'Roboto',
                      height: 1.1,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 0),
              child: Row(
                children: [
                  Material(
                    color: _kTodayFill,
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: IconButton(
                      icon: Icon(Icons.chevron_left_rounded, color: Colors.grey.shade800),
                      tooltip: 'Previous week',
                      onPressed: _visibleWeekPage > 0 ? () => _nudgeWeekPage(-1) : null,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      _weekRangeLabel(visibleMonday),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade700,
                        letterSpacing: 0.15,
                        fontFamily: 'Roboto',
                        height: 1.25,
                      ),
                    ),
                  ),
                  Material(
                    color: _kTodayFill,
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: IconButton(
                      icon: Icon(Icons.chevron_right_rounded, color: Colors.grey.shade800),
                      tooltip: 'Next week',
                      onPressed: _visibleWeekPage < _kWeekPageCount - 1
                          ? () => _nudgeWeekPage(1)
                          : null,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 88,
              child: PageView.builder(
                controller: _weekPageController,
                itemCount: _kWeekPageCount,
                onPageChanged: (page) => setState(() => _visibleWeekPage = page),
                itemBuilder: (context, page) {
                  final monday = _mondayForPageIndex(page);
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Row(
                      children: [
                        for (var i = 0; i < 7; i++)
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 3),
                              child: _TasksWeekDayCell(
                                day: monday.add(Duration(days: i)),
                                weekdayShort: _weekdayShort,
                                selectedDate: _selectedDate,
                                todayNorm: todayNorm,
                                onTap: () => setState(() {
                                  _selectedDate = monday.add(Duration(days: i));
                                }),
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: !hasAnyTasks
                  ? const _EmptyTasksState()
                  : tasks.isEmpty
                      ? widget.searchQuery.trim().isNotEmpty
                          ? _TasksSearchEmptyState(
                              onClearSearch:
                                  widget.onClearTasksSearch ?? () {},
                            )
                          : _EmptyDayTasksState(selectedDate: _selectedDate)
                      : SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(8, 4, 22, 32),
                          child: _TimelineList(
                            tasks: tasks,
                            onDeleteTask: (t) => _confirmDeleteTask(context, t),
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
      },
    );
  }

  Future<void> _confirmDeleteTask(BuildContext context, _TimelineTask task) async {
    final titlePlain = task.title.trim();
    final previewLabel = titlePlain.isEmpty ? 'Untitled task' : titlePlain;

    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black.withValues(alpha: 0.38),
      builder: (ctx) => DeleteConfirmDialog(
        title: 'Delete task?',
        message: 'This can’t be undone. This task will be removed from your timeline.',
        previewLabel: previewLabel,
        confirmLabel: 'Delete task',
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final np = context.read<NotesProvider>();
    final ok = await np.deleteNoteTaskAt(task.noteId, task.taskIndex);
    if (!context.mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(np.lastError ?? 'Could not delete task.')),
      );
    }
  }
}

class _TasksWeekDayCell extends StatelessWidget {
  const _TasksWeekDayCell({
    required this.day,
    required this.weekdayShort,
    required this.selectedDate,
    required this.todayNorm,
    required this.onTap,
  });

  final DateTime day;
  final List<String> weekdayShort;
  final DateTime selectedDate;
  final DateTime todayNorm;
  final VoidCallback onTap;

  static const Color _purple = Color(0xFF6B46C1);
  static const Color _selectedFill = Color(0xFF2D2D2D);

  @override
  Widget build(BuildContext context) {
    final norm = DateTime(day.year, day.month, day.day);
    final isSelected = norm.year == selectedDate.year &&
        norm.month == selectedDate.month &&
        norm.day == selectedDate.day;
    final isToday =
        norm.year == todayNorm.year && norm.month == todayNorm.month && norm.day == todayNorm.day;

    final weekdayStyle = TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w600,
      color: isSelected
          ? Colors.white.withValues(alpha: 0.88)
          : (isToday ? Colors.grey.shade700 : Colors.grey.shade400),
      fontFamily: 'Roboto',
    );

    final dayNumStyle = TextStyle(
      fontSize: 17,
      fontWeight: FontWeight.w700,
      color: isSelected ? Colors.white : (isToday ? Colors.grey.shade900 : Colors.grey.shade800),
      fontFamily: 'Roboto',
    );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        splashColor: _purple.withValues(alpha: 0.08),
          child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? _selectedFill : (isToday ? const Color(0xFFF8F6FD) : Colors.transparent),
            borderRadius: BorderRadius.circular(18),
            border: isToday
                ? Border.all(
                    color: isSelected
                        ? Colors.white.withValues(alpha: 0.35)
                        : const Color(0xFFDCD6F0),
                    width: isSelected ? 1.5 : 1,
                  )
                : null,
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(weekdayShort[day.weekday - 1], style: weekdayStyle),
                const SizedBox(height: 5),
                Text('${day.day}', style: dayNumStyle),
                SizedBox(
                  height: 10,
                  child: isToday
                      ? Align(
                          alignment: Alignment.bottomCenter,
                          child: Container(
                            width: 5,
                            height: 5,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isSelected
                                  ? Colors.white.withValues(alpha: 0.55)
                                  : _purple.withValues(alpha: 0.45),
                            ),
                          ),
                        )
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyDayTasksState extends StatelessWidget {
  const _EmptyDayTasksState({required this.selectedDate});

  final DateTime selectedDate;

  @override
  Widget build(BuildContext context) {
    final formatted = MaterialLocalizations.of(context).formatMediumDate(selectedDate);

    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.calendar_month_outlined,
                  size: 52,
                  color: Colors.grey.shade400,
                ),
                const SizedBox(height: 16),
                Text(
                  'No tasks for this day',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey.shade700,
                    fontFamily: 'Roboto',
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '$formatted — pick another date above, or tap the calendar icon on a task to schedule it.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.45,
                    color: Colors.grey.shade600,
                    fontFamily: 'Roboto',
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _TasksSearchEmptyState extends StatelessWidget {
  const _TasksSearchEmptyState({required this.onClearSearch});

  final VoidCallback onClearSearch;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.search_off_rounded,
                  size: 52,
                  color: Colors.grey.shade400,
                ),
                const SizedBox(height: 16),
                Text(
                  'No tasks match your search',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey.shade700,
                    fontFamily: 'Roboto',
                  ),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: onClearSearch,
                  child: const Text(
                    'Clear search',
                    style: TextStyle(fontFamily: 'Roboto', fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _EmptyTasksState extends StatelessWidget {
  const _EmptyTasksState();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.event_note_rounded,
                  size: 56,
                  color: Colors.grey.shade400,
                ),
                const SizedBox(height: 16),
                Text(
                  'No extracted tasks yet',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey.shade700,
                    fontFamily: 'Roboto',
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Use + above to add a task, or open a note and extract tasks.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.45,
                    color: Colors.grey.shade600,
                    fontFamily: 'Roboto',
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

enum _TimelineTaskVariant { active, upcoming, done }

class _TimelineTask {
  const _TimelineTask({
    required this.variant,
    this.timeLabel,
    required this.title,
    required this.statusValue,
    required this.noteId,
    required this.taskIndex,
    required this.noteTask,
    required this.noteUpdatedAtMs,
  });

  final _TimelineTaskVariant variant;
  final String? timeLabel;
  final String title;
  final String statusValue;
  final String noteId;
  final int taskIndex;
  final NoteTask noteTask;
  final int noteUpdatedAtMs;
}

/// Matches dashboard note presets: todo → lavender/pink, done → peach/coral, in progress → soft blue.
LinearGradient _gradientForVariant(_TimelineTaskVariant variant) {
  final presetIndex = switch (variant) {
    _TimelineTaskVariant.upcoming => 0,
    _TimelineTaskVariant.active => 2,
    _TimelineTaskVariant.done => 1,
  };
  final p = NotePalette.preset(presetIndex);
  return LinearGradient(
    colors: [p.start, p.end],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

Color _shadowTintForVariant(_TimelineTaskVariant variant) {
  final presetIndex = switch (variant) {
    _TimelineTaskVariant.upcoming => 0,
    _TimelineTaskVariant.active => 2,
    _TimelineTaskVariant.done => 1,
  };
  return NotePalette.preset(presetIndex).start;
}

({IconData icon, String label}) _statusPresentation(_TimelineTaskVariant variant) {
  switch (variant) {
    case _TimelineTaskVariant.upcoming:
      return (icon: Icons.radio_button_unchecked_rounded, label: 'To do');
    case _TimelineTaskVariant.active:
      return (icon: Icons.sync_rounded, label: 'In progress');
    case _TimelineTaskVariant.done:
      return (icon: Icons.task_alt_rounded, label: 'Done');
  }
}

class _TimelineList extends StatelessWidget {
  const _TimelineList({
    required this.tasks,
    required this.onDeleteTask,
  });

  final List<_TimelineTask> tasks;
  final void Function(_TimelineTask) onDeleteTask;

  static const double _rail = 30;
  static const Color _lineColor = Color(0xFF9E9E9E);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < tasks.length; i++)
          _TimelineItem(
            task: tasks[i],
            showConnectorBelow: i < tasks.length - 1,
            railWidth: _rail,
            lineColor: _lineColor,
            onDeleteTask: onDeleteTask,
          ),
      ],
    );
  }
}

class _TimelineItem extends StatelessWidget {
  const _TimelineItem({
    required this.task,
    required this.showConnectorBelow,
    required this.railWidth,
    required this.lineColor,
    required this.onDeleteTask,
  });

  final _TimelineTask task;
  final bool showConnectorBelow;
  final double railWidth;
  final Color lineColor;
  final void Function(_TimelineTask) onDeleteTask;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: railWidth,
            child: Column(
              children: [
                const SizedBox(height: 3),
                Center(child: _TimelineDot(variant: task.variant)),
                if (showConnectorBelow)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: Container(
                          width: 2,
                          color: lineColor,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: showConnectorBelow ? 28 : 0),
              child: _GradientTaskCard(
                key: ValueKey<String>('${task.noteId}_${task.taskIndex}'),
                task: task,
                onDelete: () => onDeleteTask(task),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GradientTaskCard extends StatefulWidget {
  const _GradientTaskCard({
    super.key,
    required this.task,
    required this.onDelete,
  });

  final _TimelineTask task;
  final VoidCallback onDelete;

  @override
  State<_GradientTaskCard> createState() => _GradientTaskCardState();
}

class _GradientTaskCardState extends State<_GradientTaskCard> {
  bool _editingTitle = false;
  bool _savingTitle = false;
  TextEditingController? _titleCtrl;
  FocusNode? _titleFocus;

  static const Color _chipPurple = Color(0xFF6B46C1);

  _TimelineTask get task => widget.task;

  void _discardEditors() {
    _titleCtrl?.dispose();
    _titleFocus?.dispose();
    _titleCtrl = null;
    _titleFocus = null;
  }

  @override
  void dispose() {
    _discardEditors();
    super.dispose();
  }

  void _startTitleEdit() {
    setState(() {
      _editingTitle = true;
      _titleCtrl = TextEditingController(text: task.title);
      _titleFocus = FocusNode();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _titleFocus?.requestFocus();
    });
  }

  void _cancelTitleEdit() {
    _discardEditors();
    setState(() => _editingTitle = false);
  }

  Future<void> _submitTitle() async {
    if (!_editingTitle || _savingTitle) return;
    final trimmed = (_titleCtrl?.text ?? '').trim();
    if (trimmed.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a title.')),
      );
      return;
    }
    if (trimmed == task.noteTask.title) {
      _discardEditors();
      setState(() => _editingTitle = false);
      return;
    }

    setState(() => _savingTitle = true);
    final np = context.read<NotesProvider>();
    final next = task.noteTask.copyWith(title: trimmed);
    final ok = await np.replaceNoteTaskAt(task.noteId, task.taskIndex, next);
    if (!mounted) return;
    setState(() => _savingTitle = false);

    if (ok) {
      _discardEditors();
      setState(() => _editingTitle = false);
    } else if (np.lastError != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(np.lastError!)));
    }
  }

  TextStyle _titleDisplayStyle(bool done) {
    if (done) {
      return TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: Colors.white.withValues(alpha: 0.88),
        fontFamily: 'Roboto',
        height: 1.3,
        decoration: TextDecoration.lineThrough,
        decorationColor: const Color(0xFF4E342E).withValues(alpha: 0.78),
        decorationThickness: 3.25,
        decorationStyle: TextDecorationStyle.solid,
      );
    }
    return const TextStyle(
      fontSize: 17,
      fontWeight: FontWeight.bold,
      color: Colors.white,
      fontFamily: 'Roboto',
      height: 1.3,
    );
  }

  Widget _buildTitleBlock(bool done) {
    if (!_editingTitle) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _startTitleEdit,
        child: Text(task.title, style: _titleDisplayStyle(done)),
      );
    }

    final borderColor = Colors.white.withValues(alpha: 0.38);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _titleCtrl,
          focusNode: _titleFocus,
          enabled: !_savingTitle,
          maxLines: null,
          minLines: 1,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: Colors.white,
            fontFamily: 'Roboto',
            height: 1.3,
          ),
          cursorColor: Colors.white,
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: Colors.black.withValues(alpha: 0.2),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: borderColor),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: borderColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.9), width: 2),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          ),
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _submitTitle(),
        ),
        if (_savingTitle)
          const Padding(
            padding: EdgeInsets.only(top: 10),
            child: Align(
              alignment: Alignment.centerLeft,
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
              ),
            ),
          )
        else
          Align(
            alignment: Alignment.centerRight,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Save title',
                  icon: const Icon(Icons.check_rounded, color: Colors.white),
                  onPressed: _submitTitle,
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Cancel',
                  icon: Icon(Icons.close_rounded, color: Colors.white.withValues(alpha: 0.88)),
                  onPressed: _cancelTitleEdit,
                ),
              ],
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final gradient = _gradientForVariant(task.variant);
    final shadowTint = _shadowTintForVariant(task.variant);
    final done = task.variant == _TimelineTaskVariant.done;
    final status = _statusPresentation(task.variant);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 16),
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: shadowTint.withValues(alpha: 0.35),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.22),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white.withValues(alpha: 0.38)),
                ),
                child: Icon(
                  status.icon,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    status.label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.35,
                      color: Colors.white.withValues(alpha: 0.96),
                      fontFamily: 'Roboto',
                      height: 1.25,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: Wrap(
              alignment: WrapAlignment.start,
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                TaskStatusChipMenu(
                  status: task.statusValue,
                  noteId: task.noteId,
                  taskIndex: task.taskIndex,
                  lightOnDark: true,
                  dense: true,
                ),
                TaskDueDateMenuButton(
                  noteId: task.noteId,
                  noteUpdatedAtMs: task.noteUpdatedAtMs,
                  taskIndex: task.taskIndex,
                  task: task.noteTask,
                  lightOnDark: true,
                  dense: false,
                ),
                Tooltip(
                  message: 'Delete task',
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: widget.onDelete,
                      borderRadius: BorderRadius.circular(12),
                      splashColor: _chipPurple.withValues(alpha: 0.14),
                      highlightColor: _chipPurple.withValues(alpha: 0.08),
                      child: Ink(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.38)),
                        ),
                        child: Icon(
                          Icons.delete_outline_rounded,
                          size: 18,
                          color: Colors.white.withValues(alpha: 0.95),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (task.timeLabel != null) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  Icons.sticky_note_2_outlined,
                  size: 15,
                  color: Colors.white.withValues(alpha: 0.82),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    task.timeLabel!,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: Colors.white.withValues(alpha: 0.88),
                      fontFamily: 'Roboto',
                    ),
                  ),
                ),
              ],
            ),
          ],
          SizedBox(height: task.timeLabel != null ? 12 : 14),
          _buildTitleBlock(done),
        ],
      ),
    );
  }
}

/// Timeline marker aligned with note palette accents per status.
class _TimelineDot extends StatelessWidget {
  const _TimelineDot({required this.variant});

  final _TimelineTaskVariant variant;

  @override
  Widget build(BuildContext context) {
    final presetIndex = switch (variant) {
      _TimelineTaskVariant.upcoming => 0,
      _TimelineTaskVariant.active => 2,
      _TimelineTaskVariant.done => 1,
    };
    final accent = NotePalette.preset(presetIndex).start;

    switch (variant) {
      case _TimelineTaskVariant.done:
        return Icon(Icons.task_alt_rounded, size: 22, color: accent);
      case _TimelineTaskVariant.active:
        return Icon(Icons.sync_rounded, size: 22, color: accent);
      case _TimelineTaskVariant.upcoming:
        return Icon(Icons.radio_button_unchecked_rounded, size: 21, color: accent);
    }
  }
}
