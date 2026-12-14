import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

/// Indicateur de chargement affiché dans un bouton désactivé.
class ButtonLoader extends StatelessWidget {
  const ButtonLoader({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 22,
      width: 22,
      child: CircularProgressIndicator(
        strokeWidth: 2.4,
        color: AppColors.primary,
      ),
    );
  }
}
