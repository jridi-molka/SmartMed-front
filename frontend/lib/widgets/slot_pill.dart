import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

class SlotPill extends StatelessWidget {
  final String label;
  final bool available;
  final bool selected;
  final VoidCallback onTap;

  const SlotPill({
    super.key,
    required this.label,
    required this.available,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final Color background;
    final Color borderColor;
    final Color textColor;
    if (!available) {
      background = AppColors.background;
      borderColor = AppColors.border;
      textColor = AppColors.muted;
    } else if (selected) {
      background = AppColors.primary;
      borderColor = AppColors.primary;
      textColor = Colors.white;
    } else {
      background = AppColors.primarySoft;
      borderColor = AppColors.primarySoft;
      textColor = AppColors.primary;
    }
    final radius = BorderRadius.circular(20);

    return Material(
      color: background,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: borderColor),
      ),
      child: InkWell(
        customBorder: RoundedRectangleBorder(borderRadius: radius),
        onTap: available ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: textColor,
              decoration: available ? null : TextDecoration.lineThrough,
            ),
          ),
        ),
      ),
    );
  }
}
