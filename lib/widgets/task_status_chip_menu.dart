import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/notes_provider.dart';

/// Dropdown chip for extracted task status (`not_started` | `in_progress` | `completed`).
class TaskStatusChipMenu extends StatelessWidget {
  const TaskStatusChipMenu({
    super.key,
    required this.status,
    required this.noteId,
    required this.taskIndex,
    this.lightOnDark = false,
    this.dense = true,
  });

  final String status;
  final String noteId;
  final int taskIndex;

  /// Use on gradient task cards (white text / translucent fill).
  final bool lightOnDark;
  final bool dense;

  static const Color _purple = Color(0xFF6B46C1);
  static const Color _chipFill = Color(0xFFF3F0FF);
  static const Color _stroke = Color(0xFFE8E4F5);

  static String labelFor(String status) {
    switch (normalizeStatus(status)) {
      case 'in_progress':
        return 'In progress';
      case 'completed':
        return 'Done';
      case 'not_started':
      default:
        return 'Not started';
    }
  }

  static String normalizeStatus(String s) {
    if (['not_started', 'in_progress', 'completed'].contains(s)) return s;
    return 'not_started';
  }

  static IconData iconFor(String status) {
    switch (normalizeStatus(status)) {
      case 'in_progress':
        return Icons.sync_rounded;
      case 'completed':
        return Icons.task_alt_rounded;
      case 'not_started':
      default:
        return Icons.radio_button_unchecked_rounded;
    }
  }

  static void _showStatusError(BuildContext context, NotesProvider provider, bool ok) {
    if (!ok && context.mounted && provider.lastError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(provider.lastError ?? 'Could not update status')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final effective = normalizeStatus(status);
    final fg = lightOnDark ? Colors.white.withValues(alpha: 0.95) : _purple;
    final bg = lightOnDark ? Colors.white.withValues(alpha: 0.22) : _chipFill;
    final padH = dense ? 8.0 : 10.0;
    final padV = dense ? 5.0 : 7.0;
    final iconSize = dense ? 15.0 : 17.0;
    final fontSize = dense ? 11.0 : 12.0;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () async {
          final provider = context.read<NotesProvider>();
          final choice = await showModalBottomSheet<String>(
            context: context,
            backgroundColor: Colors.transparent,
            barrierColor: Colors.black.withValues(alpha: 0.35),
            isScrollControlled: true,
            builder: (sheetCtx) => _TaskStatusSheet(currentValue: effective),
          );
          if (!context.mounted || choice == null || choice == effective) return;
          final ok = await provider.updateExtractedTaskStatus(noteId, taskIndex, choice);
          if (!context.mounted) return;
          _showStatusError(context, provider, ok);
        },
        borderRadius: BorderRadius.circular(12),
        splashColor: _purple.withValues(alpha: lightOnDark ? 0.14 : 0.10),
        highlightColor: _purple.withValues(alpha: lightOnDark ? 0.08 : 0.05),
        child: Ink(
          padding: EdgeInsets.symmetric(horizontal: padH, vertical: padV),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(12),
            border: lightOnDark
                ? Border.all(color: Colors.white.withValues(alpha: 0.38))
                : Border.all(color: _stroke.withValues(alpha: 0.9)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(iconFor(effective), size: iconSize, color: fg),
              SizedBox(width: dense ? 5 : 6),
              Text(
                labelFor(effective),
                style: TextStyle(
                  fontSize: fontSize,
                  fontWeight: FontWeight.w700,
                  color: fg,
                  fontFamily: 'Roboto',
                ),
              ),
              SizedBox(width: dense ? 1 : 2),
              Icon(Icons.keyboard_arrow_down_rounded, size: dense ? 18 : 20, color: fg),
            ],
          ),
        ),
      ),
    );
  }
}

class _TaskStatusSheet extends StatelessWidget {
  const _TaskStatusSheet({required this.currentValue});

  final String currentValue;

  static const Color _purple = Color(0xFF6B46C1);
  static const Color _lavenderSurface = Color(0xFFF9F8FD);
  static const Color _stroke = Color(0xFFE8E4F5);

  @override
  Widget build(BuildContext context) {
    final loc = MaterialLocalizations.of(context);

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
                    child: const Icon(Icons.pending_actions_rounded, color: _purple, size: 24),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Task status',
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
                          'Updates everywhere this task appears.',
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
                    Icon(TaskStatusChipMenu.iconFor(currentValue), size: 20, color: Colors.grey.shade700),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Now: ${TaskStatusChipMenu.labelFor(currentValue)}',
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
              _StatusOptionTile(
                title: 'Not started',
                subtitle: 'Queued — ready when you are',
                icon: Icons.radio_button_unchecked_rounded,
                selected: currentValue == 'not_started',
                onTap: () => Navigator.pop(context, 'not_started'),
              ),
              const SizedBox(height: 10),
              _StatusOptionTile(
                title: 'In progress',
                subtitle: 'Actively working on it',
                icon: Icons.sync_rounded,
                selected: currentValue == 'in_progress',
                onTap: () => Navigator.pop(context, 'in_progress'),
              ),
              const SizedBox(height: 10),
              _StatusOptionTile(
                title: 'Done',
                subtitle: 'Wrapped up',
                icon: Icons.task_alt_rounded,
                selected: currentValue == 'completed',
                onTap: () => Navigator.pop(context, 'completed'),
              ),
              const SizedBox(height: 14),
              TextButton(
                onPressed: () => Navigator.pop(context),
                style: TextButton.styleFrom(
                  foregroundColor: Colors.grey.shade700,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: Text(
                  loc.cancelButtonLabel,
                  style: const TextStyle(fontWeight: FontWeight.w600, fontFamily: 'Roboto'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusOptionTile extends StatelessWidget {
  const _StatusOptionTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  static const Color _purple = Color(0xFF6B46C1);
  static const Color _stroke = Color(0xFFE8E4F5);

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: selected ? _purple.withValues(alpha: 0.55) : _stroke,
          width: selected ? 2 : 1,
        ),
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
                backgroundColor: selected ? const Color(0xFFF3F0FF) : Colors.grey.shade50,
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
              if (selected)
                const Icon(Icons.check_circle_rounded, color: _purple, size: 26)
              else
                Icon(Icons.chevron_right_rounded, color: Colors.grey.shade400, size: 26),
            ],
          ),
        ),
      ),
    );
  }
}
