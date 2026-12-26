import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import 'app_card.dart';
import 'tunisian_motifs.dart';

class DayChip extends StatelessWidget {
  final String weekday;
  final int day;
  final String month;
  final bool selected;
  final VoidCallback onTap;

  const DayChip({
    super.key,
    required this.weekday,
    required this.day,
    required this.month,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fg = selected ? Colors.white : AppColors.ink;
    final soft = selected ? AppColors.heroSubtitle : AppColors.muted;
    final radius = archRadius(64);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: selected ? null : AppCard.shadow,
      ),
      child: Material(
        color: selected ? AppColors.primary : Colors.white,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: SizedBox(
            width: 64,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(weekday, style: TextStyle(fontSize: 12, color: soft)),
                const SizedBox(height: 4),
                Text(
                  '$day',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: fg,
                  ),
                ),
                const SizedBox(height: 2),
                Text(month, style: TextStyle(fontSize: 12, color: soft)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
