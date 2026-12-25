import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../models/doctor.dart';
import 'app_card.dart';

class DoctorCard extends StatelessWidget {
  final Doctor doctor;
  final VoidCallback? onTap;

  const DoctorCard({super.key, required this.doctor, this.onTap});

  @override
  Widget build(BuildContext context) {
    final hasCity = doctor.city != null && doctor.city!.isNotEmpty;

    // Sprint 4 : « 4,5 (18) », ou « Nouveau » s'il n'y a pas encore d'avis
    final ratingText = doctor.avgRating == null
        ? 'Nouveau'
        : '${doctor.avgRating!.toStringAsFixed(1)} (${doctor.reviewsCount})';

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          const AvatarCircle(icon: Icons.person, size: 56),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  doctor.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  doctor.specialty,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.muted),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    // Sprint 4 : la note, en premier car c'est ce qu'on regarde d'abord
                    _tag(Icons.star_rounded, ratingText, iconColor: AppColors.amber),
                    if (hasCity) _tag(Icons.location_on_outlined, doctor.city!),
                    // Sprint 4 : la distance, seulement dans la recherche « à proximité »
                    if (doctor.distanceKm != null)
                      _tag(Icons.near_me_outlined,
                          '${doctor.distanceKm!.toStringAsFixed(1)} km'),
                    _tag(
                      Icons.timer_outlined,
                      '${doctor.consultationDurationMin} min',
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.muted),
        ],
      ),
    );
  }

  Widget _tag(IconData icon, String text, {Color iconColor = AppColors.primary}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: iconColor),
          const SizedBox(width: 4),
          Text(
            text,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}