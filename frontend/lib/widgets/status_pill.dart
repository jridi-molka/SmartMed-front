import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

/// Pastille arrondie de statut (rendez-vous ou file d'attente).
class StatusPill extends StatelessWidget {
  final String status;
  final String label;

  const StatusPill({super.key, required this.status, required this.label});

  /// Couleurs (fond, texte) associées à chaque statut.
  static (Color, Color) colorsOf(String status) => switch (status) {
    'booked' || 'called' => (AppColors.primarySoft, AppColors.primary),
    'completed' ||
    'in_consultation' ||
    'done' => (AppColors.accentSoft, AppColors.accent),
    'cancelled' || 'skipped' => (AppColors.coralSoft, AppColors.coral),
    'no_show' || 'waiting' => (AppColors.amberSoft, AppColors.amber),
    _ => (AppColors.primarySoft, AppColors.muted),
  };

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = colorsOf(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: foreground,
        ),
      ),
    );
  }
}
