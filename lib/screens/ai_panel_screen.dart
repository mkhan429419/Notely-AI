import 'package:flutter/material.dart';
import '../models/note_store.dart';
import '../models/task.dart';
import '../services/groq_service.dart';

class AiPanelScreen extends StatefulWidget {
  const AiPanelScreen({super.key, required this.note});

  final Map<String, dynamic> note;

  @override
  State<AiPanelScreen> createState() => _AiPanelScreenState();
}

class _AiPanelScreenState extends State<AiPanelScreen> {
  bool _analyzing = false;
  bool _extracting = false;
  String? _error;

  String get _noteId => widget.note['id'] as String;

  String get _noteContent =>
      '${widget.note['title'] ?? ''}\n\n${widget.note['description'] ?? ''}';

  Map<String, dynamic>? get _meta => NoteStore.aiMeta(_noteId);
  List<Task> get _tasks => NoteStore.tasks(_noteId);

  // ── Actions ────────────────────────────────────────────────────────────────

  Future<void> _analyze() async {
    setState(() { _analyzing = true; _error = null; });
    try {
      final result = await GroqService.instance.analyzeNote(_noteContent);
      NoteStore.setAiMeta(_noteId, {
        'summary': result.summary,
        'suggestedTitle': result.suggestedTitle,
        'tags': result.tags,
      });
    } on GroqException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = 'No internet connection or request timed out.');
    } finally {
      if (mounted) setState(() => _analyzing = false);
    }
  }

  Future<void> _extractTasks() async {
    setState(() { _extracting = true; _error = null; });
    try {
      final texts = await GroqService.instance.extractTasks(_noteContent);
      final tasks = texts.asMap().entries.map((e) => Task(
            id: '${_noteId}_${DateTime.now().millisecondsSinceEpoch}_${e.key}',
            noteId: _noteId,
            text: e.value,
            status: TaskStatus.notStarted,
            order: e.key,
            createdAt: DateTime.now(),
          )).toList();
      NoteStore.setTasks(_noteId, tasks);
    } on GroqException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = 'No internet connection or request timed out.');
    } finally {
      if (mounted) setState(() => _extracting = false);
    }
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final meta = _meta;
    final tasks = _tasks;

    return Scaffold(
      backgroundColor: const Color(0xFFF9F8FD),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF9F8FD),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'AI Assistant',
          style: TextStyle(
            color: Colors.black87,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _NoteChip(title: widget.note['title'] as String? ?? ''),
          if (_error != null) ...[
            const SizedBox(height: 12),
            _ErrorBanner(message: _error!, onDismiss: () => setState(() => _error = null)),
          ],
          const SizedBox(height: 20),

          // ── Section 1: Analyze ───────────────────────────────────────────
          _SectionCard(
            icon: Icons.auto_awesome_outlined,
            title: 'Note Analysis',
            subtitle: 'Summary · Suggested title · Tags',
            actionLabel: meta != null ? 'Re-analyse' : 'Analyse',
            isLoading: _analyzing,
            onAction: _analyze,
            child: meta == null
                ? null
                : _AnalysisResult(
                    summary: meta['summary'] as String? ?? '',
                    suggestedTitle: meta['suggestedTitle'] as String? ?? '',
                    tags: (meta['tags'] as List?)?.cast<String>() ?? [],
                  ),
          ),

          const SizedBox(height: 16),

          // ── Section 2: Extract tasks ─────────────────────────────────────
          _SectionCard(
            icon: Icons.checklist_rtl_outlined,
            title: 'Task Extraction',
            subtitle: 'Pull actionable items from this note',
            actionLabel: tasks.isEmpty ? 'Extract tasks' : 'Re-extract',
            isLoading: _extracting,
            onAction: _extractTasks,
            child: tasks.isEmpty
                ? null
                : _TaskPreviewList(tasks: tasks),
          ),

          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

// ── Sub-widgets ───────────────────────────────────────────────────────────────

class _NoteChip extends StatelessWidget {
  const _NoteChip({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          const Icon(Icons.notes, size: 16, color: Color(0xFFA78BFA)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message, required this.onDismiss});
  final String message;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.red.shade100),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: Colors.red, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(message,
                style: const TextStyle(color: Colors.red, fontSize: 13)),
          ),
          GestureDetector(
            onTap: onDismiss,
            child: const Icon(Icons.close, color: Colors.red, size: 18),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    required this.isLoading,
    required this.onAction,
    this.child,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String actionLabel;
  final bool isLoading;
  final VoidCallback onAction;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
            child: Row(
              children: [
                Icon(icon, size: 20, color: const Color(0xFF6B46C1)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Colors.black87)),
                      Text(subtitle,
                          style: TextStyle(
                              fontSize: 12, color: Colors.grey.shade500)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                isLoading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          valueColor:
                              AlwaysStoppedAnimation(Color(0xFFA78BFA)),
                        ),
                      )
                    : _ActionButton(label: actionLabel, onTap: onAction),
              ],
            ),
          ),
          if (child != null) ...[
            Divider(height: 1, color: Colors.grey.shade100),
            Padding(
              padding: const EdgeInsets.all(16),
              child: child!,
            ),
          ],
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFFA78BFA).withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: Color(0xFF6B46C1),
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _AnalysisResult extends StatelessWidget {
  const _AnalysisResult({
    required this.summary,
    required this.suggestedTitle,
    required this.tags,
  });

  final String summary;
  final String suggestedTitle;
  final List<String> tags;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (summary.isNotEmpty) ...[
          const _Label('Summary'),
          const SizedBox(height: 4),
          Text(summary,
              style: const TextStyle(
                  fontSize: 14, color: Colors.black87, height: 1.5)),
        ],
        if (suggestedTitle.isNotEmpty) ...[
          const SizedBox(height: 12),
          const _Label('Suggested title'),
          const SizedBox(height: 4),
          Text(suggestedTitle,
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87)),
        ],
        if (tags.isNotEmpty) ...[
          const SizedBox(height: 12),
          const _Label('Tags'),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: tags
                .map((t) => _TagChip(label: t))
                .toList(),
          ),
        ],
      ],
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(text,
        style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: Colors.grey.shade500,
            letterSpacing: 0.5));
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFA78BFA).withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text('#$label',
          style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF6B46C1),
              fontWeight: FontWeight.w500)),
    );
  }
}

class _TaskPreviewList extends StatelessWidget {
  const _TaskPreviewList({required this.tasks});
  final List<Task> tasks;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: tasks.map((t) {
        final color = switch (t.status) {
          TaskStatus.notStarted => Colors.grey.shade300,
          TaskStatus.inProgress => const Color(0xFFA78BFA),
          TaskStatus.completed => Colors.green,
        };
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Container(
                  width: 10,
                  height: 10,
                  decoration:
                      BoxDecoration(color: color, shape: BoxShape.circle),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(t.text,
                    style: const TextStyle(
                        fontSize: 13,
                        color: Colors.black87,
                        height: 1.4)),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
