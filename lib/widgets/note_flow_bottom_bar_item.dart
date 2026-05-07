import 'package:flutter/material.dart';

/// Icon + label used on note detail / translate bottom bars (matches `EditTaskScreen`).
class NoteFlowBottomBarItem extends StatelessWidget {
  const NoteFlowBottomBarItem({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.isActive = false,
    this.enabled = true,
    this.loading = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isActive;
  final bool enabled;
  final bool loading;

  static const Color _purple = Color(0xFFA78BFA);

  @override
  Widget build(BuildContext context) {
    final Color color;
    if (loading) {
      color = _purple;
    } else if (!enabled) {
      color = Colors.grey.shade400;
    } else if (isActive) {
      color = _purple;
    } else {
      color = Colors.black87;
    }

    return InkWell(
      onTap: (enabled && !loading) ? onTap : null,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 6.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 22,
              width: 22,
              child: loading
                  ? const Padding(
                      padding: EdgeInsets.all(1),
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: _purple,
                      ),
                    )
                  : Icon(icon, color: color, size: 22),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w500,
                fontFamily: 'Roboto',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
