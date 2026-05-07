import 'package:flutter/material.dart';

import '../models/note.dart';

/// Gradient chip shown on note detail / translate / composer (matches dashboard cards).
class NotePreviewCard extends StatelessWidget {
  const NotePreviewCard({super.key, required this.note, this.useHero = true});

  final Note note;

  /// When false, skips [Hero] so drafts / composers do not collide with list heroes.
  final bool useHero;

  @override
  Widget build(BuildContext context) {
    final gradient = note.cardGradient;
    final iconColor = gradient.colors.first;

    final card = Material(
      type: MaterialType.transparency,
      child: Container(
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(16),
        ),
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                note.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Roboto',
                ),
              ),
            ),
            const SizedBox(width: 12),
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
      ),
    );

    if (!useHero) return card;

    return Hero(
      tag: 'note-card-${note.id}',
      child: card,
    );
  }
}
