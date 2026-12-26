import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../widgets/app_card.dart';
import '../../widgets/tunisian_motifs.dart';

/// Mise en page commune à la connexion et à l'inscription : en haut, la porte
/// de Sidi Bou Saïd et le mot d'accueil ; en dessous, le formulaire.
class AuthLayout extends StatelessWidget {
  /// Petit mot tunisien au-dessus du titre (facultatif).
  final String? greeting;
  final String title;
  final String subtitle;
  final Widget form;
  final Widget footer;

  /// Largeur maximale de la porte (elle rétrécit sur les petits écrans).
  final double doorWidth;

  const AuthLayout({
    super.key,
    this.greeting,
    required this.title,
    required this.subtitle,
    required this.form,
    required this.footer,
    this.doorWidth = 160,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeader(context),
            MaxWidth(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [form, const SizedBox(height: 12), footer],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final width = (screenWidth * 0.38).clamp(100.0, doorWidth);

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(34)),
      child: ColoredBox(
        color: AppColors.primary,
        child: Stack(
          children: [
            const Positioned.fill(child: StudsBackground()),
            SafeArea(
              bottom: false,
              child: MaxWidth(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'SmartMed',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(child: _buildTexts()),
                          const SizedBox(width: 12),
                          TunisianDoor(width: width),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTexts() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (greeting != null) ...[
            Text(
              greeting!,
              style: const TextStyle(
                fontSize: 22,
                color: AppColors.heroSubtitle,
              ),
            ),
            const SizedBox(height: 4),
          ],
          Text(
            title,
            style: const TextStyle(
              fontSize: 28,
              height: 1.2,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: const TextStyle(fontSize: 14, color: AppColors.heroSubtitle),
          ),
        ],
      ),
    );
  }
}
