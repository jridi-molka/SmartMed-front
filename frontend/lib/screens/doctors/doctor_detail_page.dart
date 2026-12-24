import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../models/doctor.dart';
import '../../models/review.dart'; // Sprint 4
import '../../models/schedule_slot.dart';
import '../../routes/app_routes.dart';
import '../../services/doctor_service.dart';
import '../../services/review_service.dart'; // Sprint 4
import '../../widgets/app_card.dart';
import '../../widgets/hero_header.dart';
import '../../widgets/star_rating.dart'; // Sprint 4
import '../../widgets/state_message.dart';

const _jours = [
  'Lundi',
  'Mardi',
  'Mercredi',
  'Jeudi',
  'Vendredi',
  'Samedi',
  'Dimanche',
];

class DoctorDetailPage extends StatefulWidget {
  final int doctorId;

  const DoctorDetailPage({super.key, required this.doctorId});

  @override
  State<DoctorDetailPage> createState() => _DoctorDetailPageState();
}

class _DoctorDetailPageState extends State<DoctorDetailPage> {
  final DoctorService _service = DoctorService();
  final ReviewService _reviewService = ReviewService(); // Sprint 4
  late Future<Doctor> _future;
  late Future<List<ScheduleSlot>> _scheduleFuture;
  late Future<List<Review>> _reviewsFuture; // Sprint 4

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// Lance les trois chargements : la fiche, les horaires et les avis.
  void _load() {
    _future = _service.getDoctor(widget.doctorId);
    _scheduleFuture = _service.getDoctorSchedule(widget.doctorId);
    _reviewsFuture = _reviewService.forDoctor(widget.doctorId); // Sprint 4
  }

  void _retry() {
    setState(_load);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Doctor>(
      future: _future,
      builder: (context, snapshot) {
        final doctor =
            snapshot.connectionState == ConnectionState.done &&
                !snapshot.hasError
            ? snapshot.data
            : null;

        Widget body;
        if (snapshot.connectionState != ConnectionState.done) {
          body = const Center(child: CircularProgressIndicator());
        } else if (snapshot.hasError) {
          body = StateMessage.error('${snapshot.error}', onRetry: _retry);
        } else {
          body = _buildDetail(snapshot.data!);
        }

        return Scaffold(
          body: Column(
            children: [
              _buildHero(doctor),
              Expanded(child: body),
            ],
          ),
          bottomNavigationBar: doctor == null ? null : _buildBottomBar(doctor),
        );
      },
    );
  }

  String _orDefault(String? v) => v == null || v.isEmpty ? 'Non renseignée' : v;

  Widget _buildHero(Doctor? d) {
    if (d == null) {
      return const HeroHeader(
        title: 'Fiche du médecin',
        subtitle: 'Chargement du profil…',
        illustration: HeroIcon(icon: Icons.person),
      );
    }

    return HeroHeader(
      content: Row(
        children: [
          const HeroIcon(icon: Icons.person, size: 80),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  d.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(45),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    d.specialty,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
                if (d.city != null && d.city!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 16,
                        color: AppColors.heroSubtitle,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          d.city!,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: AppColors.heroSubtitle),
                        ),
                      ),
                    ],
                  ),
                ],
                // Sprint 4 : la note dans l'en-tête
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.star_rounded, size: 18, color: AppColors.amber),
                    const SizedBox(width: 4),
                    Text(
                      d.avgRating == null
                          ? 'Pas encore d\'avis'
                          : '${d.avgRating!.toStringAsFixed(1)} · ${d.reviewsCount} avis',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetail(Doctor d) {
    final hasBio = d.bio != null && d.bio!.isNotEmpty;

    return ContentList(
      children: [
        const SectionTitle('Informations'),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          child: Column(
            children: [
              InfoRow(
                icon: Icons.location_city_outlined,
                label: 'Ville',
                value: _orDefault(d.city),
              ),
              InfoRow(
                icon: Icons.place_outlined,
                label: 'Adresse',
                value: _orDefault(d.address),
              ),
              InfoRow(
                icon: Icons.timer_outlined,
                label: "Durée d'une consultation",
                value: '${d.consultationDurationMin} min',
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        const SectionTitle('À propos'),
        AppCard(
          child: SizedBox(
            width: double.infinity,
            child: Text(
              hasBio ? d.bio! : 'Aucune présentation pour le moment.',
              style: TextStyle(
                height: 1.5,
                color: hasBio ? AppColors.ink : AppColors.muted,
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
        const SectionTitle('Horaires'),
        AppCard(child: _buildSchedule()),
        // Sprint 4 : les avis
        const SizedBox(height: 24),
        const SectionTitle('Avis des patients'),
        _buildRatingSummary(d),
        const SizedBox(height: 12),
        _buildReviews(),
      ],
    );
  }

  Widget _buildBottomBar(Doctor d) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: AppCard.shadow,
      ),
      child: SafeArea(
        top: false,
        child: MaxWidth(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
            child: FilledButton.icon(
              onPressed: () =>
                  context.push(AppRoutes.doctorBookPath(d.id), extra: d.name),
              icon: const Icon(Icons.event_available),
              label: const Text('Prendre rendez-vous'),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSchedule() {
    return FutureBuilder<List<ScheduleSlot>>(
      future: _scheduleFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return const Text(
            'Horaires indisponibles pour le moment.',
            style: TextStyle(color: AppColors.muted),
          );
        }
        final slots = snapshot.data!;
        if (slots.isEmpty) {
          return const Text(
            'Horaires non renseignés.',
            style: TextStyle(color: AppColors.muted),
          );
        }
        return Column(
          children: [
            for (var i = 0; i < slots.length; i++) ...[
              if (i > 0) const Divider(height: 1, color: AppColors.border),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _jours[slots[i].weekday],
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${slots[i].startTime} – ${slots[i].endTime}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  // ---------- Sprint 4 : avis ----------

  /// Grand chiffre de la note + étoiles + nombre d'avis.
  Widget _buildRatingSummary(Doctor d) {
    final avg = d.avgRating;

    return AppCard(
      child: Row(
        children: [
          Text(
            avg == null ? '–' : avg.toStringAsFixed(1),
            style: const TextStyle(
              fontSize: 36,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                StarRating(value: (avg ?? 0).round(), size: 22),
                const SizedBox(height: 4),
                Text(
                  avg == null
                      ? 'Ce médecin n\'a pas encore été noté.'
                      : '${d.reviewsCount} avis de patients',
                  style: const TextStyle(color: AppColors.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Les derniers avis, chargés comme les horaires.
  Widget _buildReviews() {
    return FutureBuilder<List<Review>>(
      future: _reviewsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return const Text(
            'Avis indisponibles pour le moment.',
            style: TextStyle(color: AppColors.muted),
          );
        }
        final reviews = snapshot.data!;
        if (reviews.isEmpty) return const SizedBox.shrink();

        return Column(
          children: [
            for (var i = 0; i < reviews.length; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              _buildReviewCard(reviews[i]),
            ],
          ],
        );
      },
    );
  }

  Widget _buildReviewCard(Review r) {
    final d = r.createdAt;
    final date =
        '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                r.patientName,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                date,
                style: const TextStyle(fontSize: 12, color: AppColors.muted),
              ),
              const Spacer(),
              StarRating(value: r.rating, size: 16),
            ],
          ),
          if (r.comment != null) ...[
            const SizedBox(height: 8),
            Text(
              r.comment!,
              style: const TextStyle(height: 1.4, color: AppColors.ink),
            ),
          ],
        ],
      ),
    );
  }
}