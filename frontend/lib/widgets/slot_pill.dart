import 'package:flutter/material.dart';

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
    final scheme = Theme.of(context).colorScheme;
    final Color background;
    final Color borderColor;
    final Color textColor;
    if (!available) {
      background = const Color(0xFFEEF2F4);
      borderColor = Colors.transparent;
      textColor = const Color(0xFF9AA8AD);
    } else if (selected) {
      background = scheme.primary;
      borderColor = scheme.primary;
      textColor = scheme.onPrimary;
    } else {
      background = Colors.white;
      borderColor = scheme.primary.withAlpha(110);
      textColor = scheme.primary;
    }

    return Material(
      color: background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: borderColor),
      ),
      child: InkWell(
        customBorder: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        onTap: available ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: textColor,
              decoration: available ? null : TextDecoration.lineThrough,
            ),
          ),
        ),
      ),
    );
  }
}