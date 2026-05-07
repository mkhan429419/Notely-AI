import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/note.dart';
import '../models/session_user.dart';
import '../providers/auth_provider.dart';
import '../providers/notes_provider.dart';
import 'edit_task_screen.dart';
import 'login_screen.dart';
import 'manual_task_editor_screen.dart';
import 'tasks_screen.dart';

String profileMenuDisplayName(SessionUser? user) {
  if (user == null) return 'User';
  final n = user.name.trim();
  if (n.isNotEmpty) return n;
  final e = user.email;
  final i = e.indexOf('@');
  if (i > 0) return e.substring(0, i);
  return 'User';
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with TickerProviderStateMixin {
  String _selectedFilter = 'All'; // 'All', 'In Progress', 'On Hold'
  late final AnimationController _cardSlideController;
  bool _searchActive = false;
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  bool _tasksSearchActive = false;
  final TextEditingController _tasksSearchController = TextEditingController();
  final FocusNode _tasksSearchFocusNode = FocusNode();
  /// 0 = notes dashboard, 1 = tasks.
  int _bottomNavIndex = 0;
  final ScrollController _notesScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _cardSlideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
    _searchFocusNode.addListener(_onSearchFocusChanged);
    _tasksSearchFocusNode.addListener(_onTasksSearchFocusChanged);
  }

  void _onSearchFocusChanged() {
    if (mounted) setState(() {});
  }

  void _onTasksSearchFocusChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _searchFocusNode.removeListener(_onSearchFocusChanged);
    _tasksSearchFocusNode.removeListener(_onTasksSearchFocusChanged);
    _cardSlideController.dispose();
    _searchController.dispose();
    _searchFocusNode.dispose();
    _tasksSearchController.dispose();
    _tasksSearchFocusNode.dispose();
    _notesScrollController.dispose();
    super.dispose();
  }

  void _goToNotesTab() {
    setState(() => _bottomNavIndex = 0);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_notesScrollController.hasClients) return;
      _notesScrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    });
  }

  void _goToTasksTab() {
    setState(() => _bottomNavIndex = 1);
  }

  void _replayCardAnimations() {
    _cardSlideController.reset();
    _cardSlideController.forward();
  }

  Animation<Offset> _getSlideAnimation(int index, int total) {
    const staggerDelay = 0.15;
    final start = (index * staggerDelay).clamp(0.0, 0.5);
    final end = (start + 0.55).clamp(0.0, 1.0);
    return Tween<Offset>(
      begin: const Offset(0, 0.15),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _cardSlideController,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    ));
  }

  Animation<double> _getFadeAnimation(int index, int total) {
    const staggerDelay = 0.15;
    final start = (index * staggerDelay).clamp(0.0, 0.5);
    final fadeEnd = (start + 0.4).clamp(0.0, 1.0);
    return Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(
      parent: _cardSlideController,
      curve: Interval(start, fadeEnd, curve: Curves.easeIn),
    ));
  }

  List<Note> _filteredNotesFrom(List<Note> notes) {
    final visible = notes.where((n) => !n.dashboardHidden).toList();
    switch (_selectedFilter) {
      case 'In Progress':
        return visible.where((n) => n.status == 'In Progress').toList();
      case 'On Hold':
        return visible.where((n) => n.status == 'On Hold').toList();
      case 'All':
      default:
        return visible;
    }
  }

  List<Note> _filterNotesBySearch(List<Note> notes, String rawQuery) {
    final q = rawQuery.trim().toLowerCase();
    if (q.isEmpty) return notes;
    return notes.where((n) {
      return n.title.toLowerCase().contains(q) ||
          n.description.toLowerCase().contains(q);
    }).toList();
  }

  List<Note> _visibleNotes(List<Note> notes) {
    final byStatus = _filteredNotesFrom(notes);
    return _filterNotesBySearch(byStatus, _searchController.text);
  }

  void _toggleSearch() {
    setState(() {
      _searchActive = !_searchActive;
      if (!_searchActive) {
        _searchController.clear();
      }
    });
    if (_searchActive) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _searchFocusNode.requestFocus();
      });
    } else {
      _searchFocusNode.unfocus();
    }
  }

  void _toggleTasksSearch() {
    setState(() {
      _tasksSearchActive = !_tasksSearchActive;
      if (!_tasksSearchActive) {
        _tasksSearchController.clear();
      }
    });
    if (_tasksSearchActive) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _tasksSearchFocusNode.requestFocus();
      });
    } else {
      _tasksSearchFocusNode.unfocus();
    }
  }

  /// Matches login/sign-up fields: white fill, grey outline, purple focus ring (`login_screen.dart`).
  Widget _buildDashboardSearchField({
    required TextEditingController controller,
    required FocusNode focusNode,
    required String hintText,
  }) {
    final focused = focusNode.hasFocus;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      height: 46,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: focused ? const Color(0xFF6B46C1) : Colors.grey.shade300,
          width: focused ? 2 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.centerLeft,
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        textInputAction: TextInputAction.search,
        style: const TextStyle(
          fontFamily: 'Roboto',
          fontSize: 15,
          height: 1.2,
          color: Colors.black87,
        ),
        decoration: InputDecoration(
          isDense: true,
          hintText: hintText,
          hintStyle: TextStyle(
            fontFamily: 'Roboto',
            fontSize: 14,
            color: Colors.grey.shade600,
          ),
          prefixIcon: Icon(Icons.search_rounded, size: 22, color: Colors.grey.shade700),
          prefixIconConstraints: const BoxConstraints(minWidth: 44, maxHeight: 46),
          suffixIcon: controller.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Clear',
                  icon: Icon(Icons.close_rounded, size: 22, color: Colors.grey.shade700),
                  onPressed: () => setState(() => controller.clear()),
                ),
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          contentPadding: const EdgeInsets.fromLTRB(0, 12, 8, 12),
        ),
        onChanged: (_) => setState(() {}),
        onSubmitted: (_) => focusNode.unfocus(),
      ),
    );
  }

  void _openComposer() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const EditTaskFormScreen(),
      ),
    );
  }

  void _openManualTaskComposer() {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => const ManualTaskEditorScreen(),
      ),
    );
  }

  void _openEdit(Note note) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => EditTaskScreen(note: note),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F8FD),
      body: SafeArea(
        child: IndexedStack(
          index: _bottomNavIndex,
          children: [
            Column(
              children: [
            // Header Section
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
              child: Column(
                children: [
                  // Top row: profile + actions, or profile + inline search (same height as filters / chips)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      _ProfileMenu(
                        displayName: profileMenuDisplayName(context.watch<AuthProvider>().user),
                        email: context.watch<AuthProvider>().user?.email ?? '',
                        onLogout: () async {
                          context.read<NotesProvider>().resetLocal();
                          await context.read<AuthProvider>().logout();
                          if (!context.mounted) return;
                          Navigator.of(context).pushAndRemoveUntil(
                            MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
                            (_) => false,
                          );
                        },
                      ),
                      if (_searchActive) ...[
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildDashboardSearchField(
                            controller: _searchController,
                            focusNode: _searchFocusNode,
                            hintText: 'Search notes',
                          ),
                        ),
                        IconButton(
                          tooltip: 'Close search',
                          onPressed: _toggleSearch,
                          icon: const Icon(Icons.close_rounded, color: Colors.black87, size: 28),
                        ),
                        IconButton(
                          tooltip: 'New note',
                          onPressed: _openComposer,
                          icon: const Icon(Icons.add, color: Colors.black87, size: 28),
                        ),
                      ] else ...[
                        const Spacer(),
                        IconButton(
                          tooltip: 'Search notes',
                          onPressed: _toggleSearch,
                          icon: const Icon(Icons.search, color: Colors.black87, size: 28),
                        ),
                        IconButton(
                          tooltip: 'New note',
                          onPressed: _openComposer,
                          icon: const Icon(Icons.add, color: Colors.black87, size: 28),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Title
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Manage Your Daily Notes',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                        fontFamily: 'Roboto',
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Consumer<NotesProvider>(
                    builder: (context, notesProvider, _) {
                      final all =
                          notesProvider.notes.where((n) => !n.dashboardHidden).toList();
                      return Wrap(
                        spacing: 12,
                        runSpacing: 8,
                        children: [
                          _buildFilterTab('All', all.length.toString().padLeft(2, '0')),
                          _buildFilterTab(
                            'In Progress',
                            all.where((n) => n.status == 'In Progress').length.toString().padLeft(2, '0'),
                          ),
                          _buildFilterTab(
                            'On Hold',
                            all.where((n) => n.status == 'On Hold').length.toString().padLeft(2, '0'),
                          ),
                        ],
                      );
                    },
                  ),
                  Consumer<NotesProvider>(
                    builder: (context, np, _) {
                      if (np.lastError == null) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Material(
                          color: const Color(0xFFFFF4F4),
                          borderRadius: BorderRadius.circular(12),
                          elevation: 0,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            child: Row(
                              children: [
                                Icon(Icons.warning_amber_rounded, color: Colors.red.shade700, size: 22),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    np.lastError!,
                                    style: TextStyle(
                                      color: Colors.red.shade900,
                                      fontSize: 13,
                                      height: 1.35,
                                      fontFamily: 'Roboto',
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () {
                                    np.clearError();
                                    np.load();
                                  },
                                  child: const Text('Retry'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            // Notes List
            Expanded(
              child: Consumer<NotesProvider>(
                builder: (context, notesProvider, _) {
                  final dashNotes =
                      notesProvider.notes.where((n) => !n.dashboardHidden).toList();
                  if (notesProvider.isLoading && notesProvider.notes.isEmpty) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFFA78BFA),
                      ),
                    );
                  }
                  if (notesProvider.lastError != null && dashNotes.isEmpty) {
                    return _NotesErrorState(
                      message: notesProvider.lastError!,
                      onRetry: () {
                        notesProvider.clearError();
                        notesProvider.load();
                      },
                    );
                  }
                  final filtered = _visibleNotes(notesProvider.notes);
                  if (dashNotes.isEmpty) {
                    return _NotesEmptyState(onCreate: _openComposer);
                  }
                  if (filtered.isEmpty) {
                    if (_searchController.text.trim().isNotEmpty) {
                      return _NotesSearchEmptyState(
                        onClearSearch: () => setState(() => _searchController.clear()),
                      );
                    }
                    return _NotesEmptyState(onCreate: _openComposer);
                  }
                  return ListView.builder(
                    controller: _notesScrollController,
                    padding: const EdgeInsets.symmetric(horizontal: 20.0),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final note = filtered[index];
                      final total = filtered.length;
                      return SlideTransition(
                        position: _getSlideAnimation(index, total),
                        child: FadeTransition(
                          opacity: _getFadeAnimation(index, total),
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 16.0),
                            child: Material(
                              color: Colors.transparent,
                              borderRadius: BorderRadius.circular(16),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(16),
                                onTap: () {
                                  _openEdit(note);
                                },
                                child: _buildNoteCard(note),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      _ProfileMenu(
                        displayName: profileMenuDisplayName(context.watch<AuthProvider>().user),
                        email: context.watch<AuthProvider>().user?.email ?? '',
                        onLogout: () async {
                          context.read<NotesProvider>().resetLocal();
                          await context.read<AuthProvider>().logout();
                          if (!context.mounted) return;
                          Navigator.of(context).pushAndRemoveUntil(
                            MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
                            (_) => false,
                          );
                        },
                      ),
                      if (_tasksSearchActive) ...[
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildDashboardSearchField(
                            controller: _tasksSearchController,
                            focusNode: _tasksSearchFocusNode,
                            hintText: 'Search tasks',
                          ),
                        ),
                        IconButton(
                          tooltip: 'Close search',
                          onPressed: _toggleTasksSearch,
                          icon: const Icon(Icons.close_rounded, color: Colors.black87, size: 28),
                        ),
                        IconButton(
                          tooltip: 'New task',
                          onPressed: _openManualTaskComposer,
                          icon: const Icon(Icons.add, color: Colors.black87, size: 28),
                        ),
                      ] else ...[
                        const Spacer(),
                        IconButton(
                          tooltip: 'Search tasks',
                          onPressed: _toggleTasksSearch,
                          icon: const Icon(Icons.search, color: Colors.black87, size: 28),
                        ),
                        IconButton(
                          tooltip: 'New task',
                          onPressed: _openManualTaskComposer,
                          icon: const Icon(Icons.add, color: Colors.black87, size: 28),
                        ),
                      ],
                    ],
                  ),
                ),
                Expanded(
                  child: TasksScreen(
                    searchQuery: _tasksSearchController.text,
                    onClearTasksSearch: () => setState(() => _tasksSearchController.clear()),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      // Bottom Navigation Bar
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
            padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      onPressed: _goToNotesTab,
                      icon: Icon(
                        Icons.article_rounded,
                        color: _bottomNavIndex == 0
                            ? const Color(0xFFA78BFA)
                            : Colors.grey,
                        size: 28,
                      ),
                    ),
                    Text(
                      'Notes',
                      style: TextStyle(
                        color: _bottomNavIndex == 0
                            ? const Color(0xFFA78BFA)
                            : Colors.grey,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        fontFamily: 'Roboto',
                      ),
                    ),
                  ],
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      onPressed: _goToTasksTab,
                      icon: Icon(
                        Icons.task_alt_rounded,
                        color: _bottomNavIndex == 1
                            ? const Color(0xFFA78BFA)
                            : Colors.grey,
                        size: 28,
                      ),
                    ),
                    Text(
                      'Tasks',
                      style: TextStyle(
                        color: _bottomNavIndex == 1
                            ? const Color(0xFFA78BFA)
                            : Colors.grey,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        fontFamily: 'Roboto',
                      ),
                    ),
                  ],
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      onPressed: () {
                        final all = context.read<NotesProvider>().notes;
                        final visible = _visibleNotes(all);
                        if (visible.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                _searchController.text.trim().isNotEmpty
                                    ? 'No notes match your search.'
                                    : 'No notes to open.',
                              ),
                            ),
                          );
                          return;
                        }
                        _openEdit(visible.first);
                      },
                      icon: const Icon(
                        Icons.edit,
                        color: Colors.grey,
                        size: 28,
                      ),
                    ),
                    const Text(
                      'Edit',
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        fontFamily: 'Roboto',
                      ),
                    ),
                  ],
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
        setState(() {
          _selectedFilter = label;
        });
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
            color: isSelected ? Colors.black : Colors.grey[300]!,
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
                fontFamily: 'Roboto',
              ),
              child: Text(label),
            ),
            const SizedBox(width: 8),
            AnimatedContainer(
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeInOut,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: isSelected ? Colors.white.withValues(alpha: 0.3) : Colors.grey[200],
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

  Widget _buildNoteCard(Note note) {
    final gradient = note.cardGradient;
    final iconColor = gradient.colors.first;

    return Hero(
      tag: 'note-card-${note.id}',
      child: Material(
        type: MaterialType.transparency,
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            gradient: gradient,
            borderRadius: BorderRadius.circular(16),
          ),
          padding: const EdgeInsets.all(16),
          child: SingleChildScrollView(
            physics: const NeverScrollableScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        note.dateTimeLabel,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          fontFamily: 'Roboto',
                        ),
                      ),
                    ),
                    Container(
                      width: 32,
                      height: 32,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        note.iconData,
                        color: iconColor,
                        size: 18,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  note.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Roboto',
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  note.description,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.normal,
                    fontFamily: 'Roboto',
                    height: 1.4,
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NotesEmptyState extends StatelessWidget {
  const _NotesEmptyState({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.note_alt_outlined, size: 72, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text(
              'No notes yet',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: Colors.grey.shade800,
                fontFamily: 'Roboto',
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Tap + to write something down. Notes are saved to your account.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                height: 1.45,
                color: Colors.grey.shade600,
                fontFamily: 'Roboto',
              ),
            ),
            const SizedBox(height: 28),
            FilledButton.icon(
              onPressed: onCreate,
              icon: const Icon(Icons.add),
              label: const Text('New note'),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFA78BFA),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotesSearchEmptyState extends StatelessWidget {
  const _NotesSearchEmptyState({required this.onClearSearch});

  final VoidCallback onClearSearch;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off_rounded, size: 72, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text(
              'No matching notes',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: Colors.grey.shade800,
                fontFamily: 'Roboto',
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Try a different word or clear the search.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                height: 1.45,
                color: Colors.grey.shade600,
                fontFamily: 'Roboto',
              ),
            ),
            const SizedBox(height: 24),
            TextButton(
              onPressed: onClearSearch,
              child: const Text(
                'Clear search',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFFA78BFA),
                  fontFamily: 'Roboto',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotesErrorState extends StatelessWidget {
  const _NotesErrorState({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.cloud_off_outlined, size: 64, color: Colors.grey.shade500),
            const SizedBox(height: 16),
            Text(
              'Something went wrong',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Colors.grey.shade800,
                fontFamily: 'Roboto',
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                height: 1.45,
                color: Colors.grey.shade600,
                fontFamily: 'Roboto',
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: onRetry,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFA78BFA),
                foregroundColor: Colors.white,
              ),
              child: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}

// Account dropdown palette (matches reference: neutral grays, soft surfaces).
const Color _kAccountMenuGrayText = Color(0xFF6B7280);
const Color _kAccountMenuGrayBorder = Color(0xFFE5E7EB);
const Color _kAccountMenuGrayBg = Color(0xFFF3F4F6);
const Color _kAccountMenuPrimaryText = Color(0xFF111827);

/// Profile avatar + account dropdown (header + sign out).
class _ProfileMenu extends StatelessWidget {
  const _ProfileMenu({
    required this.displayName,
    required this.email,
    required this.onLogout,
  });

  final String displayName;
  final String email;
  final VoidCallback onLogout;

  static const Color _fabPurple = Color(0xFFA78BFA);

  @override
  Widget build(BuildContext context) {
    return MenuAnchor(
      style: MenuStyle(
        backgroundColor: WidgetStateProperty.all(Colors.transparent),
        surfaceTintColor: WidgetStateProperty.all(Colors.transparent),
        elevation: WidgetStateProperty.all(0),
        shadowColor: WidgetStateProperty.all(Colors.transparent),
        padding: WidgetStateProperty.all(EdgeInsets.zero),
        shape: WidgetStateProperty.all(
          const RoundedRectangleBorder(side: BorderSide.none),
        ),
      ),
      alignmentOffset: const Offset(-8, 6),
      builder: (context, controller, child) {
        return Material(
          color: Colors.transparent,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () {
              if (controller.isOpen) {
                controller.close();
              } else {
                controller.open();
              }
            },
            child: Ink(
              width: 48,
              height: 48,
              decoration: const BoxDecoration(
                color: _fabPurple,
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: Icon(Icons.person_rounded, color: Colors.white, size: 26),
              ),
            ),
          ),
        );
      },
      menuChildren: [
        _UserMenuCard(
          displayName: displayName,
          email: email,
          onLogout: onLogout,
        ),
      ],
    );
  }
}

class _UserMenuCard extends StatelessWidget {
  const _UserMenuCard({
    required this.displayName,
    required this.email,
    required this.onLogout,
  });

  final String displayName;
  final String email;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Material(
        color: Colors.white,
        elevation: 16,
        shadowColor: Colors.black.withValues(alpha: 0.08),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(26),
          side: const BorderSide(color: _kAccountMenuGrayBorder),
        ),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 280, maxWidth: 308),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                  decoration: BoxDecoration(
                    color: _kAccountMenuGrayBg,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: _kAccountMenuGrayBorder),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              displayName,
                              style: const TextStyle(
                                fontFamily: 'Roboto',
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: _kAccountMenuPrimaryText,
                                height: 1.2,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              email.isEmpty ? '—' : email,
                              style: const TextStyle(
                                fontFamily: 'Roboto',
                                fontSize: 13,
                                fontWeight: FontWeight.w400,
                                color: _kAccountMenuGrayText,
                                height: 1.25,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      _GradientRingAvatar(initial: displayName.isNotEmpty ? displayName[0] : '?'),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                _AccountDropdownRow(
                  icon: Icons.logout_rounded,
                  label: 'Sign out',
                  verticalPadding: 10,
                  onTap: onLogout,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GradientRingAvatar extends StatelessWidget {
  const _GradientRingAvatar({required this.initial});

  final String initial;

  @override
  Widget build(BuildContext context) {
    final letter = initial.toUpperCase();
    return Container(
      width: 50,
      height: 50,
      padding: const EdgeInsets.all(2.5),
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFF472B6),
            Color(0xFFFB923C),
            Color(0xFFFACC15),
          ],
        ),
      ),
      child: Container(
        decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white),
        padding: const EdgeInsets.all(2),
        child: CircleAvatar(
          backgroundColor: _kAccountMenuGrayBg,
          child: Text(
            letter,
            style: const TextStyle(
              fontFamily: 'Roboto',
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: _kAccountMenuPrimaryText,
            ),
          ),
        ),
      ),
    );
  }
}

class _AccountDropdownRow extends StatelessWidget {
  const _AccountDropdownRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.verticalPadding = 12,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final double verticalPadding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            MenuController.maybeOf(context)?.close();
            Future.microtask(onTap);
          },
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 12, vertical: verticalPadding),
            child: Row(
              children: [
                Icon(icon, size: 22, color: _kAccountMenuGrayText),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontFamily: 'Roboto',
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: _kAccountMenuPrimaryText,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
