import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../providers/doctor_provider.dart';
import '../../routes/app_routes.dart';
import '../../widgets/app_card.dart';
import '../../widgets/doctor_card.dart';
import '../../widgets/hero_header.dart';
import '../../widgets/state_message.dart';

class DoctorsPage extends StatefulWidget {
  const DoctorsPage({super.key});

  @override
  State<DoctorsPage> createState() => _DoctorsPageState();
}

class _DoctorsPageState extends State<DoctorsPage> {
  final _scrollController = ScrollController();
  final _searchController = TextEditingController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final p = context.read<DoctorProvider>();
      p.loadSpecialties();
      p.setName(''); // la barre est vide, donc la recherche aussi
      p.search();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel(); // on arrête le minuteur si on quitte l'écran
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    final pos = _scrollController.position;
    if (pos.pixels >= pos.maxScrollExtent - 200) {
      context.read<DoctorProvider>().loadMore();
    }
  }


    // Vide la barre de recherche ET remet les filtres à zéro.
  void _resetAll() {
    _debounce?.cancel();
    _searchController.clear();
    context.read<DoctorProvider>().clearFilters();
  }

  void _onSearchChanged(String value) {
    final p = context.read<DoctorProvider>();
    p.setName(value);
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), p.search);
  }

  // Les villes du seed. Il n'existe pas de route "liste des villes" : on les écrit ici.
  static const _cities = ['Tunis', 'Sfax', 'Sousse'];

  // Sprint 4 : (note minimale, texte du bouton)
  static const _ratings = [(3.0, '3+'), (4.0, '4+'), (4.5, '4,5+')];

  void _openFilters() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) {
        // Consumer : le panneau se redessine quand on change un choix.
        return Consumer<DoctorProvider>(
          builder: (context, p, _) {
            const titleStyle = TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            );
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Filtres',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text('Ville', style: titleStyle),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Toutes'),
                        selected: p.city == null,
                        onSelected: (_) => p.setCity(null),
                      ),
                      for (final c in _cities)
                        ChoiceChip(
                          label: Text(c),
                          selected: p.city == c,
                          onSelected: (_) => p.setCity(c),
                        ),
                    ],
                  ),
                  // Sprint 4 : note minimale
                  const SizedBox(height: 20),
                  Text('Note minimale', style: titleStyle),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Toutes'),
                        selected: p.minRating == null,
                        onSelected: (_) => p.setMinRating(null),
                      ),
                      for (final (value, label) in _ratings)
                        ChoiceChip(
                          label: Text(label),
                          selected: p.minRating == value,
                          onSelected: (_) => p.setMinRating(value),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text('Trier par', style: titleStyle),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Nom A à Z'),
                        selected: p.sort == 'name',
                        onSelected: (_) => p.setSort('name'),
                      ),
                      ChoiceChip(
                        label: const Text('Nom Z à A'),
                        selected: p.sort == '-name',
                        onSelected: (_) => p.setSort('-name'),
                      ),
                      // Sprint 4 : les mieux notés d'abord
                      ChoiceChip(
                        label: const Text('Mieux notés'),
                        selected: p.sort == 'rating',
                        onSelected: (_) => p.setSort('rating'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: () => Navigator.pop(sheetContext),
                    child: const Text('Voir les résultats'),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: p.hasFilters ? _resetAll : null,
                    child: const Text('Tout réinitialiser'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Consumer<DoctorProvider>(
        builder: (context, p, _) {
          return Column(
            children: [
              HeroHeader(
                title: 'Trouver un médecin',
                subtitle: 'Des spécialistes disponibles près de chez vous',
                illustration: const HeroIcon(icon: Icons.person_search),
                bottom: _buildSearchBar(p),
              ),
              MaxWidth(
                child: SizedBox(
                  height: 60,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                    children: [
                      _specialtyChip(
                        'Toutes',
                        p.specialty == null,
                        () => p.setSpecialty(null),
                      ),
                      for (final s in p.specialties)
                        _specialtyChip(
                          s,
                          p.specialty == s,
                          () => p.setSpecialty(p.specialty == s ? null : s),
                        ),
                    ],
                  ),
                ),
              ),
              if (!p.isLoading && p.error == null)
                MaxWidth(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 4),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '${p.total} médecin(s)',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              Expanded(child: _buildBody(p)),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSearchBar(DoctorProvider p) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _searchController,
            onChanged: _onSearchChanged,
            decoration: const InputDecoration(
              hintText: 'Rechercher par nom',
              prefixIcon: Icon(Icons.search, color: AppColors.primary),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(16)),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          child: IconButton(
            tooltip: 'Filtres',
            onPressed: _openFilters,
            padding: const EdgeInsets.all(14),
            icon: Badge(
              // Petit point quand un filtre de ville, de note ou de tri est actif.
              isLabelVisible:
                  p.city != null || p.minRating != null || p.sort != 'name',
              child: const Icon(Icons.tune, color: AppColors.primary),
            ),
          ),
        ),
      ],
    );
  }

  Widget _specialtyChip(String label, bool selected, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
      ),
    );
  }

  Widget _buildBody(DoctorProvider p) {
    // État 1 : premier chargement
    if (p.isLoading && p.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    // État 2 : erreur
    if (p.error != null && p.items.isEmpty) {
      return StateMessage.error(p.error!, onRetry: p.search);
    }
    // État 3 : aucun résultat
    if (p.items.isEmpty) {
          return StateMessage(
      icon: Icons.person_search_outlined,
      title: 'Aucun médecin trouvé',
      subtitle: 'Essayez un autre nom ou une autre spécialité.',
      onRetry: p.hasFilters ? _resetAll : null,
      actionLabel: 'Réinitialiser les filtres',
      actionIcon: Icons.filter_alt_off,
    );
    }
    // État 4 : la liste
    return MaxWidth(
      child: ListView.separated(
        controller: _scrollController,
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        itemCount: p.items.length + (p.hasMore ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(height: 16),
        itemBuilder: (context, index) {
          if (index == p.items.length) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          final doctor = p.items[index];
          return DoctorCard(
            doctor: doctor,
            onTap: () => context.push(AppRoutes.doctorDetailPath(doctor.id)),
          );
        },
      ),
    );
  }
}