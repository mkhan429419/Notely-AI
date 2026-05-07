import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/note.dart';
import '../models/note_task.dart';
import '../providers/notes_provider.dart';
import '../widgets/delete_confirm_dialog.dart';
import '../widgets/note_flow_bottom_bar_item.dart';
import '../widgets/note_preview_card.dart';
import '../widgets/task_due_date_menu.dart';
import '../widgets/task_status_chip_menu.dart';
import 'translate_task_screen.dart';

int _taskStatusSortRank(String status) {
  switch (status) {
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

/// Keeps each task’s storage index in [MapEntry.key] so status/date updates hit the right row.
List<MapEntry<int, NoteTask>> _sortedTaskEntries(List<NoteTask> tasks) {
  final entries = tasks.asMap().entries.toList();
  entries.sort((a, b) {
    final c = _taskStatusSortRank(a.value.status).compareTo(_taskStatusSortRank(b.value.status));
    if (c != 0) return c;
    return a.key.compareTo(b.key);
  });
  return entries;
}

Future<void> _extractTasksFromNote(BuildContext context, Note note) async {
  if (NotesProvider.isLocalDraftId(note.id)) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Save the note before extracting tasks.')),
    );
    return;
  }

  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => const Dialog(
      child: Padding(
        padding: EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Extracting tasks…', style: TextStyle(fontFamily: 'Roboto')),
          ],
        ),
      ),
    ),
  );

  final provider = context.read<NotesProvider>();
  final updated = await provider.extractTasksFromNote(note.id);

  if (context.mounted) Navigator.of(context).pop();

  if (!context.mounted) return;

  if (updated != null) {
    final count = updated.tasks?.length ?? 0;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(count == 0 ? 'No actionable tasks found.' : 'Extracted $count task(s).'),
      ),
    );
  } else {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(provider.lastError ?? 'Could not extract tasks.')),
    );
  }
}

Future<void> _confirmDeleteNote(BuildContext context, Note note) async {
  final titlePlain = note.title.trim();
  final previewLabel = titlePlain.isEmpty ? 'Untitled note' : titlePlain;

  final delete = await showDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierColor: Colors.black.withValues(alpha: 0.38),
    builder: (ctx) => DeleteConfirmDialog(
      title: 'Delete note?',
      message:
          'This can’t be undone. Extracted tasks on this note will be removed too.',
      previewLabel: previewLabel,
      confirmLabel: 'Delete note',
    ),
  );
  if (delete != true || !context.mounted) return;
  final provider = context.read<NotesProvider>();
  final ok = await provider.deleteNote(note.id);
  if (!context.mounted) return;
  if (ok) {
    Navigator.of(context).pop();
  } else {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(provider.lastError ?? 'Could not delete note.')),
    );
  }
}

class EditTaskScreen extends StatelessWidget {
  const EditTaskScreen({super.key, required this.note});

  final Note note;

  @override
  Widget build(BuildContext context) {
    return Consumer<NotesProvider>(
      builder: (context, np, _) {
        final idx = np.notes.indexWhere((n) => n.id == note.id);
        final displayNote = idx >= 0 ? np.notes[idx] : note;
        final split = NoteFormatting.splitDateTimeLabel(displayNote.dateTimeLabel);
        final dateLine = split[0];
        final timeLine = split[1];
        final title = displayNote.title;
        final description = displayNote.description;

        return Scaffold(
          backgroundColor: const Color(0xFFF9F8FD),
          appBar: AppBar(
            backgroundColor: const Color(0xFFF9F8FD),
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
              children: [
                Text(
                  dateLine,
                  style: const TextStyle(
                    color: Colors.black87,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (timeLine.isNotEmpty)
                  Text(
                    timeLine,
                    style: const TextStyle(
                      color: Colors.black87,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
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
                  const SizedBox(height: 8),
                  NotePreviewCard(note: displayNote),
                  const SizedBox(height: 18),
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                      fontFamily: 'Roboto',
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (displayNote.items != null && displayNote.items!.isNotEmpty)
                    ...displayNote.items!.map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(bottom: 6.0),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('• ', style: TextStyle(fontSize: 16, height: 1.4)),
                            Expanded(
                              child: Text(
                                item,
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: Colors.black87,
                                  height: 1.4,
                                  fontFamily: 'Roboto',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    Text(
                      description,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.black54,
                        height: 1.5,
                        fontFamily: 'Roboto',
                      ),
                    ),
                  if (displayNote.tasks != null && displayNote.tasks!.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    Text(
                      'Extracted tasks',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade800,
                        fontFamily: 'Roboto',
                      ),
                    ),
                    const SizedBox(height: 10),
                    ..._sortedTaskEntries(displayNote.tasks!).asMap().entries.map(
                      (sortedEntry) {
                        final displayNum = sortedEntry.key + 1;
                        final original = sortedEntry.value;
                        final i = original.key;
                        final t = original.value;
                        return Padding(
                        padding: const EdgeInsets.only(bottom: 10.0),
                        child: Material(
                          color: Colors.white,
                          elevation: 1,
                          borderRadius: BorderRadius.circular(14),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 28,
                                  height: 28,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF3F0FF),
                                    shape: BoxShape.circle,
                                    border: Border.all(color: const Color(0xFFE8E4F5)),
                                  ),
                                  child: Text(
                                    '$displayNum',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF6B46C1),
                                      fontFamily: 'Roboto',
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    t.title,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      height: 1.4,
                                      color: Colors.black87,
                                      fontFamily: 'Roboto',
                                    ),
                                  ),
                                ),
                                TaskDueDateMenuButton(
                                  noteId: displayNote.id,
                                  noteUpdatedAtMs: displayNote.updatedAtMs,
                                  taskIndex: i,
                                  task: t,
                                  dense: false,
                                ),
                                const SizedBox(width: 6),
                                TaskStatusChipMenu(
                                  status: t.status,
                                  noteId: displayNote.id,
                                  taskIndex: i,
                                  dense: true,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),
          bottomNavigationBar: Container(
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
            color: Colors.transparent,
            child: SafeArea(
              top: false,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Tooltip(
                    message: 'Extract tasks from this note',
                    child: NoteFlowBottomBarItem(
                      icon: Icons.receipt_long,
                      label: 'Tasks',
                      onTap: () => _extractTasksFromNote(context, displayNote),
                    ),
                  ),
                  NoteFlowBottomBarItem(
                    icon: Icons.language,
                    label: 'Translate',
                    onTap: () async {
                      final updated = await Navigator.of(context).push<Note?>(
                        MaterialPageRoute(
                          builder: (context) => TranslateTaskScreen(note: displayNote),
                        ),
                      );
                      if (!context.mounted || updated == null) return;
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute<void>(
                          builder: (context) => EditTaskScreen(note: updated),
                        ),
                      );
                    },
                  ),
                  NoteFlowBottomBarItem(
                    icon: Icons.edit,
                    label: 'Edit',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (context) => EditTaskFormScreen(
                            existingNote: displayNote,
                            popIncludingViewer: true,
                          ),
                        ),
                      );
                    },
                  ),
                  Tooltip(
                    message: 'Delete note',
                    child: NoteFlowBottomBarItem(
                      icon: Icons.delete_outline,
                      label: 'Delete',
                      onTap: () => _confirmDeleteNote(context, displayNote),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class EditTaskFormScreen extends StatefulWidget {
  const EditTaskFormScreen({
    super.key,
    this.existingNote,
    this.popIncludingViewer = false,
  });

  /// When `null`, creates a new note on save.
  final Note? existingNote;

  /// When true (opened from note detail), save pops both editor and detail so you land on the list with fresh data.
  final bool popIncludingViewer;

  @override
  State<EditTaskFormScreen> createState() => _EditTaskFormScreenState();
}

class _EditTaskFormScreenState extends State<EditTaskFormScreen> {
  static const Color _kBg = Color(0xFFF9F8FD);
  static const Color _kPurple = Color(0xFFA78BFA);
  static const Color _kPurpleDeep = Color(0xFF6B46C1);

  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final FocusNode _titleFocusNode;
  late String _status;
  late Note _draftBase;

  bool _saving = false;

  void _onFieldChanged() {
    if (mounted) setState(() {});
  }

  Note _composePreviewNote() {
    final rawTitle = _titleController.text.trim();
    final title = rawTitle.isEmpty
        ? (widget.existingNote == null ? 'New note' : 'Untitled')
        : rawTitle;
    return _draftBase.copyWith(
      title: title,
      description: _descriptionController.text,
      status: _status,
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

  Widget _statusChip(String value) {
    final selected = _status == value;
    return GestureDetector(
      onTap: () => setState(() => _status = value),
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
          value,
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

  Future<void> _save() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a title.')),
      );
      return;
    }
    final description = _descriptionController.text.trim();
    final provider = context.read<NotesProvider>();
    final now = DateTime.now().millisecondsSinceEpoch;

    final Note noteToSave;
    final existing = widget.existingNote;
    if (existing != null) {
      noteToSave = existing.copyWith(
        title: title,
        description: description,
        status: _status,
        updatedAtMs: now,
      );
    } else {
      noteToSave = Note.newDraft(
        title: title,
        description: description,
        status: _status,
        presetIndex: provider.notes.length,
      );
    }

    setState(() => _saving = true);
    final saved = await provider.saveNote(noteToSave);
    if (!mounted) return;
    setState(() => _saving = false);
    if (saved != null) {
      final nav = Navigator.of(context);
      nav.pop();
      if (widget.popIncludingViewer && nav.canPop()) {
        nav.pop();
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(provider.lastError ?? 'Could not save note.')),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    final existing = widget.existingNote;
    _status = existing?.status ?? 'In Progress';
    _titleController = TextEditingController(text: existing?.title ?? '');
    _descriptionController = TextEditingController(text: existing?.description ?? '');
    _titleFocusNode = FocusNode();

    if (existing != null) {
      _draftBase = existing;
    } else {
      _draftBase = Note.newDraft(
        title: '',
        description: '',
        status: _status,
        presetIndex: 0,
      );
    }

    _titleController.addListener(_onFieldChanged);
    _descriptionController.addListener(_onFieldChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (existing == null) {
        final idx = context.read<NotesProvider>().notes.length;
        setState(() {
          _draftBase = Note.newDraft(
            title: '',
            description: '',
            status: _status,
            presetIndex: idx,
          );
        });
      }
      _titleFocusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _titleController.removeListener(_onFieldChanged);
    _descriptionController.removeListener(_onFieldChanged);
    _titleController.dispose();
    _descriptionController.dispose();
    _titleFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isNew = widget.existingNote == null;
    final dateSplit =
        NoteFormatting.splitDateTimeLabel(_composePreviewNote().dateTimeLabel);
    final dateLine = dateSplit[0];
    final timeLine = dateSplit[1];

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
            Text(
              dateLine,
              style: const TextStyle(
                color: Colors.black87,
                fontSize: 13,
                fontWeight: FontWeight.w500,
                fontFamily: 'Roboto',
              ),
            ),
            if (timeLine.isNotEmpty)
              Text(
                timeLine,
                style: const TextStyle(
                  color: Colors.black87,
                  fontSize: 13,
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
              backgroundImage:
                  AssetImage('assets/images/profile_picture.png'),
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
                isNew ? 'Create a note for your board.' : 'Changes sync to your account.',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade700,
                  height: 1.35,
                  fontFamily: 'Roboto',
                ),
              ),
              const SizedBox(height: 18),
              NotePreviewCard(
                note: _composePreviewNote(),
                useHero: widget.existingNote != null,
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
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Colors.black87,
                  fontFamily: 'Roboto',
                ),
                decoration: _fieldDecoration('What is this note about?'),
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
                  _statusChip('In Progress'),
                  _statusChip('On Hold'),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                'Description',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade700,
                  fontFamily: 'Roboto',
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _descriptionController,
                minLines: 5,
                maxLines: 12,
                style: const TextStyle(
                  fontSize: 14,
                  color: Colors.black87,
                  height: 1.5,
                  fontFamily: 'Roboto',
                ),
                decoration: _fieldDecoration('Add details, bullets, or reminders…'),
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
                      : Text(
                          isNew ? 'Save note' : 'Update note',
                          style: const TextStyle(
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