import 'package:flutter/material.dart';
import '../models/note_store.dart';
import 'add_note_screen.dart';
import 'edit_task_screen.dart';
import 'search_screen.dart';
import 'tasks_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with TickerProviderStateMixin {
  String _selectedFilter = 'All';
  bool _loading = true;
  late final AnimationController _cardSlideController;

  List<Map<String, dynamic>> get _allNotes => NoteStore.notes;

  @override
  void initState() {
    super.initState();
    _cardSlideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _loadNotes();
  }

  Future<void> _loadNotes() async {
    await NoteStore.initialize();
    if (mounted) {
      setState(() => _loading = false);
      _cardSlideController.forward();
    }
  }

  @override
  void dispose() {
    _cardSlideController.dispose();
    super.dispose();
  }

  void _replayCardAnimations() {
    _cardSlideController.reset();
    _cardSlideController.forward();
  }

  Animation<Offset> _getSlideAnimation(int index) {
    const stagger = 0.15;
    final start = (index * stagger).clamp(0.0, 0.5);
    final end = (start + 0.55).clamp(0.0, 1.0);
    return Tween<Offset>(
      begin: const Offset(0, 0.15),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _cardSlideController,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    ));
  }

  Animation<double> _getFadeAnimation(int index) {
    const stagger = 0.15;
    final start = (index * stagger).clamp(0.0, 0.5);
    final end = (start + 0.4).clamp(0.0, 1.0);
    return Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(
      parent: _cardSlideController,
      curve: Interval(start, end, curve: Curves.easeIn),
    ));
  }

  List<Map<String, dynamic>> get _filteredNotes {
    if (_selectedFilter == 'All') return _allNotes;
    return _allNotes
        .where((n) => n['status'] == _selectedFilter)
        .toList();
  }

  Future<void> _openEdit(Map<String, dynamic> note) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => EditTaskScreen(note: note)),
    );
    if (mounted) setState(() {});
  }

  Future<void> _openAddNote() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const AddNoteScreen()),
    );
    if (mounted) {
      setState(() {});
      _replayCardAnimations();
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredNotes;

    if (_loading) {
      return const Scaffold(
        backgroundColor: Color(0xFFF9F8FD),
        body: Center(child: CircularProgressIndicator(color: Color(0xFF6B46C1))),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF9F8FD),
      body: SafeArea(
        child: Column(
          children: [
            // ── Header ────────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: 20.0, vertical: 16.0),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const CircleAvatar(
                        radius: 24,
                        backgroundColor: Color(0xFF6B46C1),
                        backgroundImage:
                            AssetImage('assets/images/profile_picture.png'),
                      ),
                      Row(
                        children: [
                          IconButton(
                            onPressed: () async {
                              await Navigator.of(context).push(
                                MaterialPageRoute(
                                    builder: (_) => const SearchScreen()),
                              );
                              if (mounted) setState(() {});
                            },
                            icon: const Icon(Icons.search,
                                color: Colors.black87, size: 28),
                          ),
                          IconButton(
                            onPressed: _openAddNote,
                            icon: const Icon(Icons.add,
                                color: Colors.black87, size: 28),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Manage Your Daily Notes',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Filter tabs
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      _buildFilterTab('All',
                          _allNotes.length.toString().padLeft(2, '0')),
                      _buildFilterTab(
                          'In Progress',
                          _allNotes
                              .where((n) => n['status'] == 'In Progress')
                              .length
                              .toString()
                              .padLeft(2, '0')),
                      _buildFilterTab(
                          'On Hold',
                          _allNotes
                              .where((n) => n['status'] == 'On Hold')
                              .length
                              .toString()
                              .padLeft(2, '0')),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 8),

            // ── Note cards ────────────────────────────────────────────────
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.note_add,
                              size: 52,
                              color: Colors.grey.shade300),
                          const SizedBox(height: 12),
                          Text(
                            _selectedFilter == 'All'
                                ? 'No notes yet. Tap + to create one.'
                                : 'No $_selectedFilter notes.',
                            style: TextStyle(
                                color: Colors.grey.shade400, fontSize: 15),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 20.0),
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final note = filtered[index];
                        return SlideTransition(
                          position: _getSlideAnimation(index),
                          child: FadeTransition(
                            opacity: _getFadeAnimation(index),
                            child: Padding(
                              padding:
                                  const EdgeInsets.only(bottom: 16.0),
                              child: Material(
                                color: Colors.transparent,
                                borderRadius: BorderRadius.circular(16),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(16),
                                  onTap: () => _openEdit(note),
                                  child: _buildNoteCard(note),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),

      // ── Bottom nav ────────────────────────────────────────────────────────
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: const Color(0xFFF9F8FD),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withValues(alpha: 0.2),
              spreadRadius: 1,
              blurRadius: 5,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: 20.0, vertical: 12.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                // Add note FAB
                GestureDetector(
                  onTap: _openAddNote,
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: const BoxDecoration(
                      color: Color(0xFFA78BFA),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.note_add,
                        color: Colors.white, size: 28),
                  ),
                ),
                // Tasks
                _NavItem(
                  icon: Icons.checklist_rtl,
                  label: 'Tasks',
                  onTap: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => const TasksScreen()),
                    );
                    if (mounted) setState(() {});
                  },
                ),
                // Search
                _NavItem(
                  icon: Icons.search,
                  label: 'Search',
                  onTap: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => const SearchScreen()),
                    );
                    if (mounted) setState(() {});
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterTab(String label, String count) {
    final isSelected = _selectedFilter == label;
    return GestureDetector(
      onTap: () {
        setState(() => _selectedFilter = label);
        _replayCardAnimations();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
        padding: EdgeInsets.symmetric(
          horizontal: isSelected ? 24 : 20,
          vertical: isSelected ? 12 : 10,
        ),
        decoration: BoxDecoration(
          color: isSelected ? Colors.black : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? Colors.black : Colors.grey.shade300,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeInOut,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.grey[700],
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
              child: Text(label),
            ),
            const SizedBox(width: 8),
            AnimatedContainer(
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeInOut,
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: isSelected
                    ? Colors.white.withValues(alpha: 0.3)
                    : Colors.grey[200],
                borderRadius: BorderRadius.circular(10),
              ),
              child: AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeInOut,
                style: TextStyle(
                  color: isSelected ? Colors.white : Colors.grey[700],
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
                child: Text(count),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoteCard(Map<String, dynamic> note) {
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
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            gradient: isGradient ? colorValue : null,
            color: isGradient
                ? null
                : (colorValue is Color ? colorValue : Colors.grey),
            borderRadius: BorderRadius.circular(16),
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      note['dateTime'] ?? '',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w500),
                    ),
                  ),
                  Container(
                    width: 32,
                    height: 32,
                    decoration: const BoxDecoration(
                        color: Colors.white, shape: BoxShape.circle),
                    child: Icon(note['icon'] as IconData,
                        color: iconColor, size: 18),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                note['title'] ?? '',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                note['description'] ?? '',
                style: const TextStyle(
                    color: Colors.white, fontSize: 14, height: 1.4),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          onPressed: onTap,
          icon: Icon(icon, color: Colors.grey, size: 26),
        ),
        Text(label,
            style: const TextStyle(
                color: Colors.grey,
                fontSize: 12,
                fontWeight: FontWeight.w500)),
      ],
    );
  }
}
