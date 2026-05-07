import 'package:flutter/material.dart';
import '../models/note_store.dart';
import 'ai_panel_screen.dart';
import 'translate_task_screen.dart';

class EditTaskScreen extends StatefulWidget {
  const EditTaskScreen({super.key, required this.note});

  final Map<String, dynamic> note;

  @override
  State<EditTaskScreen> createState() => _EditTaskScreenState();
}

class _EditTaskScreenState extends State<EditTaskScreen> {
  String get _noteId => widget.note['id'] as String;

  List<String> _splitDateTime(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return ['', ''];
    final parts = trimmed.split(RegExp(r'\s+'));
    final timeIndex = parts.indexWhere((p) => p.contains(':'));
    if (timeIndex != -1) {
      return [
        parts.sublist(0, timeIndex).join(' '),
        parts.sublist(timeIndex).join(' '),
      ];
    }
    return [trimmed, ''];
  }

  Future<void> _openAiPanel() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => AiPanelScreen(note: widget.note)),
    );
    if (mounted) setState(() {});
  }

  void _openEditForm() {
    Navigator.of(context)
        .push(
          MaterialPageRoute(
            builder: (_) => EditTaskFormScreen(note: widget.note),
          ),
        )
        .then((_) {
      if (mounted) setState(() {});
    });
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete note'),
        content: const Text(
          'This will also remove all extracted tasks and AI data for this note.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      NoteStore.deleteNote(_noteId);
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.note['title'] as String? ?? '';
    final description = widget.note['description'] as String? ?? '';
    final dateTime = widget.note['dateTime'] as String? ?? '';
    final split = _splitDateTime(dateTime);
    final dateLine = split[0];
    final timeLine = split[1];

    final meta = NoteStore.aiMeta(_noteId);
    final summary = meta?['summary'] as String?;
    final suggestedTitle = meta?['suggestedTitle'] as String?;
    final tags = (meta?['tags'] as List?)?.cast<String>() ?? [];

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
            Text(dateLine,
                style: const TextStyle(
                    color: Colors.black87,
                    fontSize: 13,
                    fontWeight: FontWeight.w500)),
            if (timeLine.isNotEmpty)
              Text(timeLine,
                  style: const TextStyle(
                      color: Colors.black87,
                      fontSize: 13,
                      fontWeight: FontWeight.w500)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.red),
            tooltip: 'Delete note',
            onPressed: _confirmDelete,
          ),
          const Padding(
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
          padding:
              const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),

              _NotePreviewCard(note: widget.note),
              const SizedBox(height: 18),

              if (summary != null) ...[
                _AiResultCard(
                  summary: summary,
                  suggestedTitle: suggestedTitle,
                  tags: tags,
                ),
                const SizedBox(height: 18),
              ],

              Text(
                title,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 12),

              if (widget.note['items'] is List)
                ...List<Widget>.from(
                  (widget.note['items'] as List).map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 6.0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('• ',
                              style: TextStyle(fontSize: 16, height: 1.4)),
                          Expanded(
                            child: Text(
                              item.toString(),
                              style: const TextStyle(
                                  fontSize: 14,
                                  color: Colors.black87,
                                  height: 1.4),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                Text(
                  description,
                  style: const TextStyle(
                      fontSize: 14, color: Colors.black54, height: 1.5),
                ),
            ],
          ),
        ),
      ),

      bottomNavigationBar: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        color: Colors.transparent,
        child: SafeArea(
          top: false,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _BottomBarItem(
                icon: Icons.receipt_long,
                label: 'Tasks',
                onTap: () => Navigator.of(context).pop(),
              ),
              _BottomBarItem(
                icon: Icons.language,
                label: 'Translate',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        TranslateTaskScreen(note: widget.note),
                  ),
                ),
              ),
              _BottomBarItem(
                icon: Icons.auto_awesome,
                label: 'AI',
                isActive: true,
                onTap: _openAiPanel,
              ),
              _BottomBarItem(
                icon: Icons.edit,
                label: 'Edit',
                onTap: _openEditForm,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── AI result summary card ────────────────────────────────────────────────────

class _AiResultCard extends StatelessWidget {
  const _AiResultCard({
    required this.summary,
    this.suggestedTitle,
    required this.tags,
  });

  final String summary;
  final String? suggestedTitle;
  final List<String> tags;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF6B46C1).withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: const Color(0xFF6B46C1).withValues(alpha: 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.auto_awesome, size: 14, color: Color(0xFF6B46C1)),
              SizedBox(width: 6),
              Text(
                'AI Summary',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF6B46C1),
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(summary,
              style: const TextStyle(
                  fontSize: 13, color: Colors.black87, height: 1.5)),
          if (suggestedTitle != null && suggestedTitle!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('Suggested: $suggestedTitle',
                style: const TextStyle(
                    fontSize: 12,
                    color: Colors.black54,
                    fontStyle: FontStyle.italic)),
          ],
          if (tags.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              children: tags
                  .map((t) => Text(
                        '#$t',
                        style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF6B46C1),
                            fontWeight: FontWeight.w500),
                      ))
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }
}

// ── Note preview card (Hero) ──────────────────────────────────────────────────

class _NotePreviewCard extends StatelessWidget {
  const _NotePreviewCard({required this.note});
  final Map<String, dynamic> note;

  @override
  Widget build(BuildContext context) {
    final colorValue = note['color'];
    final isGradient = colorValue is LinearGradient;
    final Color iconColor = isGradient
        ? colorValue.colors.first
        : (colorValue is Color ? colorValue : Colors.grey);

    return Hero(
      tag: 'note-card-${note['id']}',
      child: Material(
        type: MaterialType.transparency,
        child: Container(
          decoration: BoxDecoration(
            gradient: isGradient ? colorValue : null,
            color: isGradient
                ? null
                : (colorValue is Color ? colorValue : Colors.grey),
            borderRadius: BorderRadius.circular(16),
          ),
          padding: const EdgeInsets.all(16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  note['title'] ?? '',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(
                    color: Colors.white, shape: BoxShape.circle),
                child: Icon(
                  note['icon'] as IconData? ?? Icons.note,
                  color: iconColor,
                  size: 18,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Bottom bar item ───────────────────────────────────────────────────────────

class _BottomBarItem extends StatelessWidget {
  const _BottomBarItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isActive = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final color = isActive ? const Color(0xFFA78BFA) : Colors.black87;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 6.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 4),
            Text(label,
                style: TextStyle(
                    color: color,
                    fontSize: 12,
                    fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }
}

// ── Edit form screen ──────────────────────────────────────────────────────────

class EditTaskFormScreen extends StatefulWidget {
  const EditTaskFormScreen({super.key, required this.note});
  final Map<String, dynamic> note;

  @override
  State<EditTaskFormScreen> createState() => _EditTaskFormScreenState();
}

class _EditTaskFormScreenState extends State<EditTaskFormScreen> {
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final FocusNode _titleFocusNode;

  String get _noteId => widget.note['id'] as String;

  @override
  void initState() {
    super.initState();
    _titleController =
        TextEditingController(text: widget.note['title'] as String? ?? '');
    _descriptionController = TextEditingController(
        text: widget.note['description'] as String? ?? '');
    _titleFocusNode = FocusNode();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _titleFocusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _titleFocusNode.dispose();
    super.dispose();
  }

  void _done() {
    NoteStore.updateNote(
      _noteId,
      _titleController.text.trim(),
      _descriptionController.text.trim(),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F8FD),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF9F8FD),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Edit Note',
            style: TextStyle(
                color: Colors.black87,
                fontSize: 18,
                fontWeight: FontWeight.w600)),
        centerTitle: true,
        actions: [
          TextButton(
            onPressed: _done,
            child: const Text('Done',
                style: TextStyle(
                    color: Color(0xFFA78BFA),
                    fontSize: 14,
                    fontWeight: FontWeight.w600)),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding:
              const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _titleController,
                focusNode: _titleFocusNode,
                style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87),
                decoration: const InputDecoration(
                    hintText: 'Title', border: InputBorder.none),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _descriptionController,
                maxLines: null,
                style: const TextStyle(
                    fontSize: 14, color: Colors.black87, height: 1.5),
                decoration: const InputDecoration(
                    hintText: 'Description', border: InputBorder.none),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
