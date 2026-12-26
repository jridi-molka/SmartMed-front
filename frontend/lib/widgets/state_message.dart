import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import 'tunisian_motifs.dart';

/// État vide ou d'erreur : grand arc bleu clair, titre, phrase et
/// bouton « Réessayer » si [onRetry] est fourni.
class StateMessage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onRetry;
  final String actionLabel;
  final IconData actionIcon;

  const StateMessage({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.onRetry,
    this.actionLabel = 'Réessayer',
    this.actionIcon = Icons.refresh,
  });

  const StateMessage.error(
    this.title, {
    super.key,
    this.onRetry,
    this.subtitle = 'Vérifiez votre connexion puis réessayez.',
    }) : icon = Icons.cloud_off_outlined,
        actionLabel = 'Réessayer',
        actionIcon = Icons.refresh;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 112,
                height: 112,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: archRadius(112),
                ),
                child: Icon(icon, size: 52, color: AppColors.primary),
              ),
              const SizedBox(height: 20),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 6),
                Text(
                  subtitle!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.muted),
                ),
              ],
              if (onRetry != null) ...[
                const SizedBox(height: 22),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 22),
                  ),
                  onPressed: onRetry,
                  icon: Icon(actionIcon),
                  label: Text(actionLabel),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
