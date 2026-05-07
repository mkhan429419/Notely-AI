import 'package:flutter/material.dart';
import '../models/note_store.dart';
import '../models/task.dart';

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen>
    with SingleTickerProviderStateMixin {
  String _filter = 'All';
  late final AnimationController _entryCtrl;

  static const _filters = ['All', 'Not Started', 'In Progress', 'Completed'];

  static const _filterToStatus = {
    'Not Started': TaskStatus.notStarted,
    'In Progress': TaskStatus.inProgress,
    'Completed': TaskStatus.completed,
  };

  @override
  void initState() {
    super.initState();
    _entryCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..forward();
  }

  @override
  void dispose() {
    _entryCtrl.dispose();
    super.dispose();
  }

  List<Task> get _visibleTasks {
    final all = NoteStore.allTasks;
    if (_filter == 'All') return all;
    final status = _filterToStatus[_filter];
    return all.where((t) => t.status == status).toList();
  }

  void _cycleStatus(Task task) {
    NoteStore.cycleTaskStatus(task.id);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final tasks = _visibleTasks;
    final hasAny = NoteStore.allTasks.isNotEmpty;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F4F8),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ────────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: FadeTransition(
                opacity: CurvedAnimation(
                    parent: _entryCtrl,
                    curve: const Interval(0.0, 0.5, curve: Curves.easeIn)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const CircleAvatar(
                          radius: 22,
                          backgroundColor: Color(0xFF6B46C1),
                          backgroundImage:
                              AssetImage('assets/images/profile_picture.png'),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.black54),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'AI Tasks',
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w700,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      hasAny
                          ? '${NoteStore.allTasks.length} task${NoteStore.allTasks.length == 1 ? '' : 's'} extracted from your notes'
                          : 'Open a note and tap AI → Extract tasks',
                      style: const TextStyle(fontSize: 13, color: Colors.black45),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // ── Filter chips ──────────────────────────────────────────────
            if (hasAny)
              FadeTransition(
                opacity: CurvedAnimation(
                    parent: _entryCtrl,
                    curve: const Interval(0.1, 0.6, curve: Curves.easeIn)),
                child: SizedBox(
                  height: 36,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: _filters.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final f = _filters[i];
                      final selected = _filter == f;
                      return GestureDetector(
                        onTap: () => setState(() => _filter = f),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 6),
                          decoration: BoxDecoration(
                            color: selected ? Colors.black87 : Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: selected
                                  ? Colors.black87
                                  : Colors.grey.shade300,
                            ),
                          ),
                          child: Text(
                            f,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: selected
                                  ? Colors.white
                                  : Colors.grey.shade700,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),

            const SizedBox(height: 16),

            // ── Task list / empty state ────────────────────────────────────
            Expanded(
              child: !hasAny
                  ? _EmptyState(entryCtrl: _entryCtrl)
                  : tasks.isEmpty
                      ? Center(
                          child: Text(
                            'No $_filter tasks',
                            style: const TextStyle(
                                color: Colors.black45, fontSize: 15),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                          itemCount: tasks.length,
                          itemBuilder: (_, i) {
                            final delay = (i * 0.08).clamp(0.0, 0.5);
                            return FadeTransition(
                              opacity: CurvedAnimation(
                                parent: _entryCtrl,
                                curve: Interval(
                                    delay,
                                    (delay + 0.4).clamp(0.0, 1.0),
                                    curve: Curves.easeIn),
                              ),
                              child: _TaskCard(
                                task: tasks[i],
                                onCycle: () => _cycleStatus(tasks[i]),
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Sub-widgets ───────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.entryCtrl});
  final AnimationController entryCtrl;

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: CurvedAnimation(
          parent: entryCtrl,
          curve: const Interval(0.2, 0.8, curve: Curves.easeIn)),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: const Color(0xFFA78BFA).withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.auto_awesome_outlined,
                    size: 34, color: Color(0xFFA78BFA)),
              ),
              const SizedBox(height: 20),
              const Text(
                'No tasks yet',
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Colors.black87),
              ),
              const SizedBox(height: 8),
              const Text(
                'Open a note, tap the AI button, then hit "Extract tasks" to pull action items here.',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 14, color: Colors.black45, height: 1.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TaskCard extends StatelessWidget {
  const _TaskCard({required this.task, required this.onCycle});

  final Task task;
  final VoidCallback onCycle;

  Color get _statusColor => switch (task.status) {
        TaskStatus.notStarted => Colors.grey.shade300,
        TaskStatus.inProgress => const Color(0xFFA78BFA),
        TaskStatus.completed => Colors.green,
      };

  IconData get _statusIcon => switch (task.status) {
        TaskStatus.notStarted => Icons.radio_button_unchecked,
        TaskStatus.inProgress => Icons.timelapse,
        TaskStatus.completed => Icons.check_circle,
      };

  @override
  Widget build(BuildContext context) {
    final isCompleted = task.status == TaskStatus.completed;
    final color = _statusColor;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade100),
        ),
        child: ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          leading: GestureDetector(
            onTap: onCycle,
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(_statusIcon, color: color, size: 20),
            ),
          ),
          title: Text(
            task.text,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: isCompleted ? Colors.grey : Colors.black87,
              decoration: isCompleted ? TextDecoration.lineThrough : null,
              decorationColor: Colors.grey,
            ),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              NoteStore.noteTitleFor(task.noteId),
              style: const TextStyle(fontSize: 11, color: Colors.black38),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          trailing: _StatusLabel(status: task.status),
        ),
      ),
    );
  }
}

class _StatusLabel extends StatelessWidget {
  const _StatusLabel({required this.status});
  final TaskStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      TaskStatus.notStarted => ('Not started', Colors.grey.shade400),
      TaskStatus.inProgress => ('In progress', const Color(0xFFA78BFA)),
      TaskStatus.completed => ('Done', Colors.green),
    };
    return Text(label,
        style: TextStyle(
            fontSize: 11, fontWeight: FontWeight.w600, color: color));
  }
}
