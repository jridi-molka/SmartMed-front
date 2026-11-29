import 'package:flutter/material.dart';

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
    final scheme = Theme.of(context).colorScheme;
    final fg = selected ? scheme.onPrimary : const Color(0xFF12333A);
    final border = selected ? scheme.primary : const Color(0xFFD9E4E8);

    return Material(
      color: selected ? scheme.primary : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: border),
      ),
      child: InkWell(
        customBorder: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        onTap: onTap,
        child: SizedBox(
          width: 64,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(weekday, style: TextStyle(fontSize: 12, color: fg.withAlpha(204))),
              const SizedBox(height: 4),
              Text('$day',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: fg)),
              const SizedBox(height: 2),
              Text(month, style: TextStyle(fontSize: 12, color: fg.withAlpha(204))),
            ],
          ),
        ),
      ),
    );
  }
}