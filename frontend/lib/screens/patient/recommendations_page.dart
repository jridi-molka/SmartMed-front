import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../models/recommendation.dart';
import '../../providers/doctor_provider.dart';
import '../../services/location_service.dart';
import '../../services/recommendation_service.dart';
import '../../widgets/app_card.dart';
import '../../widgets/hero_header.dart';
import '../../widgets/state_message.dart';
import '../../widgets/tunisian_motifs.dart';

class RecommendationsPage extends StatefulWidget {
  const RecommendationsPage({super.key});

  @override
  State<RecommendationsPage> createState() => _RecommendationsPageState();
}

class _RecommendationsPageState extends State<RecommendationsPage> {
  final _service = RecommendationService();
  final _locationService = LocationService();

  String? _specialty;              // null = toutes les spécialités
  List<Recommendation> _items = [];
  bool _isLoading = true;
  bool _isApproximate = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final doctors = context.read<DoctorProvider>();
    if (doctors.specialties.isEmpty) doctors.loadSpecialties();
    _load();
  }

  Future<void> _load() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final position = await _locationService.getPosition();   // gardée en mémoire
      final result = await _service.get(
        lat: position.position.latitude,
        lon: position.position.longitude,
        specialty: _specialty,
      );
      if (!mounted) return;
      setState(() {
        _items = result.items;
        _isApproximate = position.isApproximate;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Impossible de joindre le serveur');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _selectSpecialty(String? specialty) {
    setState(() => _specialty = specialty);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final specialties = context.watch<DoctorProvider>().specialties;

    return Scaffold(
      body: Column(
        children: [
          const HeroHeader(
            title: 'Recommandés pour vous',
            subtitle: 'Selon la distance, les avis et les disponibilités',
            illustration: HeroIcon(icon: Icons.auto_awesome),
          ),
          // Les spécialités, en puces qui défilent
          SizedBox(
            height: 56,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              children: [
                _chip('Toutes', _specialty == null, () => _selectSpecialty(null)),
                for (final s in specialties)
                  _chip(s, _specialty == s, () => _selectSpecialty(s)),
              ],
            ),
          ),
          if (_isApproximate)
            const Padding(
              padding: EdgeInsets.only(bottom: 4),
              child: Text('Position approximative (localisation refusée)',
                  style: TextStyle(fontSize: 12, color: AppColors.amber)),
            ),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(label: Text(label), selected: selected, onSelected: (_) => onTap()),
    );
  }

  Widget _buildBody() {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_error != null) return StateMessage.error(_error!, onRetry: _load);
    if (_items.isEmpty) {
      return const StateMessage(
        icon: Icons.search_off,
        title: 'Aucun médecin à recommander près de vous',
      );
    }

    return MaxWidth(
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        itemCount: _items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 14),
        itemBuilder: (context, i) => _buildCard(_items[i], i + 1),
      ),
    );
  }

  Widget _buildCard(Recommendation r, int rank) {
    final d = r.doctor;
    final isFirst = rank == 1;

    return AppCard(
      onTap: () => context.push('/doctors/${d.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isFirst) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.coralSoft,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text('Meilleur choix',
                  style: TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.coral)),
            ),
            const SizedBox(height: 12),
          ],
          Row(
            children: [
              // Le rang : 1er en rose, les autres en bleu
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isFirst ? AppColors.coralSoft : AppColors.primarySoft,
                  borderRadius: archRadius(48),
                ),
                child: Text('$rank',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: isFirst ? AppColors.coral : AppColors.primary,
                    )),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(d.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.ink)),
                    Text(d.specialty, style: const TextStyle(color: AppColors.muted)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.muted),
            ],
          ),
          const SizedBox(height: 10),
          // Les raisons, en petites étiquettes
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [for (final reason in r.reasons) _reasonTag(reason)],
          ),
        ],
      ),
    );
  }

  Widget _reasonTag(String text) {
    final icon = text.startsWith('à ')
        ? Icons.near_me_outlined
        : text.startsWith('créneau')
            ? Icons.event_available_outlined
            : text.startsWith('note')
                ? Icons.star_rounded
                : Icons.fiber_new_outlined;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14,
              color: icon == Icons.star_rounded ? AppColors.amber : AppColors.primary),
          const SizedBox(width: 4),
          Text(text,
              style: const TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.ink)),
        ],
      ),
    );
  }
}