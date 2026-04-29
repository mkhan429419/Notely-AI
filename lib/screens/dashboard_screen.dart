import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/session_user.dart';
import '../providers/auth_provider.dart';
import 'edit_task_screen.dart';
import 'login_screen.dart';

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

  // Sample notes data
  final List<Map<String, dynamic>> _allNotes = [
    {
      'id': 1,
      'title': 'Meeting with sales manager - Kareem',
      'description': 'This meeting shouldn\'t be missed at any cost, It\'s really an important meeting with Kareem, I have to give an update on Sales.',
      'dateTime': '25 Sept. 2025 05:20 PM',
      'status': 'In Progress',
      'icon': Icons.call_made, // upward-right arrow
      'color': const LinearGradient(
        colors: [Color(0xFF9F7AEA), Color(0xFFF687B3)], // Soft purple to soft pink gradient
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
    },
    {
      'id': 2,
      'title': 'Weekly lab assignment - Due Monday',
      'description': 'I need to submit a proposal with full project requirements, mockups, wireframes, and',
      'dateTime': '27 Sept. 2025 On Hold',
      'status': 'On Hold',
      'icon': Icons.pause,
      'color': const LinearGradient(
        colors: [Color(0xFFFF9A6B), Color(0xFFFFB088)], // Soft orange gradient
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
    },
    {
      'id': 3,
      'title': 'Car wash and hangout with Aimen',
      'description': 'Need to go car wash as it\'s too dirty last night and then have to hangout with Aimen as I\'d promised her.',
      'dateTime': 'Today In Progress',
      'status': 'In Progress',
      'icon': Icons.call_received, // downward-left arrow
      'color': const LinearGradient(
        colors: [Color(0xFF7AB8F5), Color(0xFF9BC5F7)], // Soft blue to soft light blue gradient
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
    },
  ];

  @override
  void initState() {
    super.initState();
    _cardSlideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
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

  List<Map<String, dynamic>> get _filteredNotes {
    if (_selectedFilter == 'All') {
      return _allNotes;
    } else if (_selectedFilter == 'In Progress') {
      return _allNotes.where((note) => note['status'] == 'In Progress').toList();
    } else if (_selectedFilter == 'On Hold') {
      return _allNotes.where((note) => note['status'] == 'On Hold').toList();
    }
    return _allNotes;
  }

  void _openEdit(Map<String, dynamic> note) {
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
        child: Column(
          children: [
            // Header Section
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
              child: Column(
                children: [
                  // Top row with profile, search, and plus icon
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _ProfileMenu(
                        displayName: profileMenuDisplayName(context.watch<AuthProvider>().user),
                        email: context.watch<AuthProvider>().user?.email ?? '',
                        onLogout: () async {
                          await context.read<AuthProvider>().logout();
                          if (!context.mounted) return;
                          Navigator.of(context).pushAndRemoveUntil(
                            MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
                            (_) => false,
                          );
                        },
                      ),
                      // Search and Plus icons
                      Row(
                        children: [
                          IconButton(
                            onPressed: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Search')),
                              );
                            },
                            icon: const Icon(
                              Icons.search,
                              color: Colors.black87,
                              size: 28,
                            ),
                          ),
                          IconButton(
                            onPressed: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Add new note')),
                              );
                            },
                            icon: const Icon(
                              Icons.add,
                              color: Colors.black87,
                              size: 28,
                            ),
                          ),
                        ],
                      ),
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
                  // Filter Tabs
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      _buildFilterTab('All', _allNotes.length.toString().padLeft(2, '0')),
                      _buildFilterTab('In Progress', _allNotes.where((n) => n['status'] == 'In Progress').length.toString().padLeft(2, '0')),
                      _buildFilterTab('On Hold', _allNotes.where((n) => n['status'] == 'On Hold').length.toString().padLeft(2, '0')),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            // Notes List
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                itemCount: _filteredNotes.length,
                itemBuilder: (context, index) {
                  final note = _filteredNotes[index];
                  final total = _filteredNotes.length;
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
              ),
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
                GestureDetector(
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Add new note')),
                    );
                  },
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: const BoxDecoration(
                      color: Color(0xFFA78BFA),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.note_add,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                ),
                // Notes Icon
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      onPressed: () {
                        // Already on dashboard
                      },
                      icon: const Icon(
                        Icons.menu,
                        color: Colors.grey,
                        size: 28,
                      ),
                    ),
                    const Text(
                      'Notes',
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                // Progress Icon
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      onPressed: () {
                        if (_filteredNotes.isNotEmpty) {
                          _openEdit(_filteredNotes.first);
                        }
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

  Widget _buildNoteCard(Map<String, dynamic> note) {
    final colorValue = note['color'];
    final isGradient = colorValue is LinearGradient;
    final Color iconColor;
    if (isGradient) {
      iconColor = colorValue.colors.first;
    } else if (colorValue is Color) {
      iconColor = colorValue;
    } else {
      iconColor = Colors.grey;
    }
    
    return Hero(
      tag: 'note-card-${note['id']}',
      child: Material(
        type: MaterialType.transparency,
        child: Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: isGradient ? colorValue : null,
        color: isGradient ? null : (colorValue is Color ? colorValue : Colors.grey),
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.all(16),
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top row with date/time/status and icon
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Date and time/status (combined)
              Expanded(
                child: Text(
                  note['dateTime'] ?? '',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    fontFamily: 'Roboto',
                  ),
                ),
              ),
              // Icon in white circle
              Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  note['icon'] as IconData,
                  color: iconColor,
                  size: 18,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Title
          Text(
            note['title'] ?? '',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
              fontFamily: 'Roboto',
            ),
          ),
          const SizedBox(height: 8),
          // Description
          Text(
            note['description'] ?? '',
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

// Account dropdown palette (matches reference: neutral grays, soft surfaces).
const Color _kAccountMenuGrayText = Color(0xFF6B7280);
const Color _kAccountMenuGrayBorder = Color(0xFFE5E7EB);
const Color _kAccountMenuGrayBg = Color(0xFFF3F4F6);
const Color _kAccountMenuPrimaryText = Color(0xFF111827);

/// Profile avatar + account dropdown (reference-style card: header strip, rows, divider, sign out).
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
    void showSnack(String message) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    }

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
                  icon: Icons.verified_outlined,
                  label: 'Profile',
                  selected: true,
                  onTap: () => showSnack('Profile'),
                ),
                const SizedBox(height: 6),
                const Divider(height: 1, thickness: 1, color: _kAccountMenuGrayBorder),
                const SizedBox(height: 6),
                _AccountDropdownRow(
                  icon: Icons.info_outline_rounded,
                  label: 'Help center',
                  verticalPadding: 10,
                  onTap: () => showSnack('Help center'),
                ),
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
    this.selected = false,
    required this.onTap,
    this.verticalPadding = 12,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final double verticalPadding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: selected ? _kAccountMenuGrayBg : Colors.transparent,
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
