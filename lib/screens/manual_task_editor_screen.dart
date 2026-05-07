import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/note.dart';
import '../models/note_task.dart';
import '../providers/notes_provider.dart';
import '../widgets/task_due_date_menu.dart';

/// Full-screen composer for **new** manual tasks (saved on the hidden inbox note).
/// Edit title, status, and date on the Tasks timeline inline instead.
class ManualTaskEditorScreen extends StatefulWidget {
  const ManualTaskEditorScreen({super.key});

  @override
  State<ManualTaskEditorScreen> createState() => _ManualTaskEditorScreenState();
}

class _ManualTaskEditorScreenState extends State<ManualTaskEditorScreen> {
  static const Color _kBg = Color(0xFFF9F8FD);
  static const Color _kPurple = Color(0xFFA78BFA);
  static const Color _kPurpleDeep = Color(0xFF6B46C1);
  static const Color _kDueChipFill = Color(0xFFF3F0FF);
  static const Color _kDueChipStroke = Color(0xFFE8E4F5);

  late final TextEditingController _titleController;
  late final FocusNode _titleFocusNode;
  late String _taskStatus;
  DateTime? _dueDay;
  bool _saving = false;

  static String _labelForStatus(String s) {
    switch (s) {
      case 'in_progress':
        return 'In progress';
      case 'completed':
        return 'Done';
      case 'not_started':
      default:
        return 'To do';
    }
  }

  LinearGradient _previewGradient() {
    final presetIndex = switch (_taskStatus) {
      'in_progress' => 2,
      'completed' => 1,
      _ => 0,
    };
    final p = NotePalette.preset(presetIndex);
    return LinearGradient(
      colors: [p.start, p.end],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );
  }

  InputDecoration _fieldDecoration(String hintText) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: TextStyle(
        color: Colors.grey.shade600,
        fontFamily: 'Roboto',
      ),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: _kPurpleDeep, width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
    );
  }

  Widget _statusChip(String serverStatus) {
    final selected = _taskStatus == serverStatus;
    final label = _labelForStatus(serverStatus);
    return GestureDetector(
      onTap: () => setState(() => _taskStatus = serverStatus),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.symmetric(
          horizontal: selected ? 22 : 18,
          vertical: selected ? 12 : 10,
        ),
        decoration: BoxDecoration(
          color: selected ? Colors.black87 : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? Colors.black87 : Colors.grey.shade300,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : Colors.grey.shade700,
            fontWeight: FontWeight.w600,
            fontSize: 14,
            fontFamily: 'Roboto',
          ),
        ),
      ),
    );
  }

  Future<void> _openDueDateScheduleFlow() async {
    final locale = MaterialLocalizations.of(context);
    final summaryLine = _dueDay == null
        ? 'No calendar day — timeline uses this note’s update day'
        : 'Scheduled for ${locale.formatMediumDate(_dueDay!)}';

    final action = await showTaskDueDateScheduleSheet(
      context,
      summaryLine: summaryLine,
    );
    if (!mounted || action == null) return;

    if (action == 'note') {
      setState(() => _dueDay = null);
      return;
    }

    if (action == 'pick') {
      final now = DateTime.now();
      final initial = _dueDay ?? DateTime(now.year, now.month, now.day);
      final picked = await showAppStyledTaskDatePicker(
        context,
        initialDate: initial,
      );
      if (picked != null && mounted) {
        setState(() => _dueDay = DateTime(picked.year, picked.month, picked.day));
      }
    }
  }

  Future<void> _save() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a title.')),
      );
      return;
    }

    final dk = _dueDay == null ? null : NoteTask.localDateKeyFromLocalDay(_dueDay!);
    final task = NoteTask(title: title, status: _taskStatus, dueDateKey: dk);

    final np = context.read<NotesProvider>();
    setState(() => _saving = true);

    final inbox = await np.ensureManualTasksNote();
    final ok = inbox != null && await np.appendNoteTask(inbox.id, task);

    if (!mounted) return;
    setState(() => _saving = false);

    if (ok) {
      Navigator.of(context).pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(np.lastError ?? 'Could not save task.')),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController();
    _titleFocusNode = FocusNode();
    _taskStatus = 'not_started';

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _titleFocusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _titleFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final previewTitle = _titleController.text.trim().isEmpty
        ? 'New task'
        : _titleController.text.trim();

    final headerLabel = _dueDay == null
        ? 'Uses note update day'
        : MaterialLocalizations.of(context).formatMediumDate(_dueDay!);

    return Scaffold(
      backgroundColor: _kBg,
      appBar: AppBar(
        backgroundColor: _kBg,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.only(left: 12.0),
          child: Material(
            color: Colors.white,
            shape: const CircleBorder(),
            elevation: 2,
            child: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.black87),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
        ),
        leadingWidth: 56,
        centerTitle: true,
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'New task',
              style: TextStyle(
                color: Colors.black87,
                fontSize: 13,
                fontWeight: FontWeight.w600,
                fontFamily: 'Roboto',
              ),
            ),
            Text(
              headerLabel,
              style: TextStyle(
                color: Colors.grey.shade700,
                fontSize: 12,
                fontWeight: FontWeight.w500,
                fontFamily: 'Roboto',
              ),
            ),
          ],
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 16.0),
            child: CircleAvatar(
              radius: 18,
              backgroundColor: Color(0xFF6B46C1),
              backgroundImage: AssetImage('assets/images/profile_picture.png'),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Add something you want done — it appears on your timeline.',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade700,
                  height: 1.35,
                  fontFamily: 'Roboto',
                ),
              ),
              const SizedBox(height: 18),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
                decoration: BoxDecoration(
                  gradient: _previewGradient(),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: NotePalette.preset(0).start.withValues(alpha: 0.28),
                      blurRadius: 14,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _labelForStatus(_taskStatus).toUpperCase(),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1,
                        color: Colors.white.withValues(alpha: 0.9),
                        fontFamily: 'Roboto',
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      previewTitle,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        fontFamily: 'Roboto',
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              Text(
                'Title',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade700,
                  fontFamily: 'Roboto',
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _titleController,
                focusNode: _titleFocusNode,
                onChanged: (_) => setState(() {}),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Colors.black87,
                  fontFamily: 'Roboto',
                ),
                decoration: _fieldDecoration('What do you need to do?'),
              ),
              const SizedBox(height: 20),
              Text(
                'Status',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade700,
                  fontFamily: 'Roboto',
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 12,
                runSpacing: 10,
                children: [
                  _statusChip('not_started'),
                  _statusChip('in_progress'),
                  _statusChip('completed'),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                'Due date',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade700,
                  fontFamily: 'Roboto',
                ),
              ),
              const SizedBox(height: 10),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: _openDueDateScheduleFlow,
                  borderRadius: BorderRadius.circular(14),
                  splashColor: _kPurpleDeep.withValues(alpha: 0.08),
                  highlightColor: _kPurpleDeep.withValues(alpha: 0.04),
                  child: Ink(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: _kDueChipStroke),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                          decoration: BoxDecoration(
                            color: _kDueChipFill,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: _kDueChipStroke.withValues(alpha: 0.65)),
                          ),
                          child: const Icon(Icons.event_rounded, size: 18, color: _kPurpleDeep),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Schedule',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.grey.shade600,
                                  fontFamily: 'Roboto',
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _dueDay == null
                                    ? 'Match note date'
                                    : MaterialLocalizations.of(context).formatMediumDate(_dueDay!),
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.grey.shade900,
                                  fontFamily: 'Roboto',
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded, color: Colors.grey.shade400, size: 24),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _saving ? null : _save,
                  style: FilledButton.styleFrom(
                    backgroundColor: _kPurple,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: const Color(0xFFC4B5FD),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                  child: _saving
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Save task',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            fontFamily: 'Roboto',
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
