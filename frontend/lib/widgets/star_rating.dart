import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';

class StarRating extends StatelessWidget {
  final int value;                      // nombre d'étoiles pleines (0 à 5)
  final double size;
  final ValueChanged<int>? onChanged;   // null = étoiles en lecture seule

  const StarRating({super.key, required this.value, this.size = 28, this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        final filled = i < value;
        final star = Icon(
          filled ? Icons.star_rounded : Icons.star_outline_rounded,
          size: size,
          color: AppColors.amber,
        );
        if (onChanged == null) return star;
        return IconButton(
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
          tooltip: '${i + 1} étoile${i == 0 ? '' : 's'}',
          onPressed: () => onChanged!(i + 1),
          icon: star,
        );
      }),
    );
  }
}