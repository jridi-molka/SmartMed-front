import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/doctor_provider.dart';
import '../../widgets/doctor_card.dart';

import 'package:go_router/go_router.dart';

import '../../routes/app_routes.dart';




class DoctorsPage extends StatefulWidget {
  const DoctorsPage({super.key});

  @override
  State<DoctorsPage> createState() => _DoctorsPageState();
}

class _DoctorsPageState extends State<DoctorsPage> {
  final _scrollController = ScrollController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final p = context.read<DoctorProvider>();
      p.loadSpecialties();
      p.search();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel(); // on arrête le minuteur si on quitte l'écran
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    final pos = _scrollController.position;
    if (pos.pixels >= pos.maxScrollExtent - 200) {
      context.read<DoctorProvider>().loadMore();
    }
  }

  void _onSearchChanged(String value) {
    final p = context.read<DoctorProvider>();
    p.setName(value);
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), p.search);
  }

  // Les villes du seed. Il n'existe pas de route "liste des villes" : on les écrit ici.
  static const _cities = ['Tunis', 'Sfax', 'Sousse'];

  void _openFilters() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        // Consumer : le panneau se redessine quand on change un choix.
        return Consumer<DoctorProvider>(
          builder: (context, p, _) {
            final titleStyle = Theme.of(context).textTheme.titleMedium;
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Ville', style: titleStyle),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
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
                  const SizedBox(height: 20),
                  Text('Trier par', style: titleStyle),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Nom A → Z'),
                        selected: p.sort == 'name',
                        onSelected: (_) => p.setSort('name'),
                      ),
                      ChoiceChip(
                        label: const Text('Nom Z → A'),
                        selected: p.sort == '-name',
                        onSelected: (_) => p.setSort('-name'),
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
                    onPressed: p.hasFilters ? p.clearFilters : null,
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
      appBar: AppBar(title: const Text('Trouver un médecin')),
      body: Consumer<DoctorProvider>(
        builder: (context, p, _) {
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        onChanged: _onSearchChanged,
                        decoration: const InputDecoration(
                          hintText: 'Rechercher par nom',
                          prefixIcon: Icon(Icons.search),
                          border: OutlineInputBorder(),
                          filled: true,
                          fillColor: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      tooltip: 'Filtres',
                      onPressed: _openFilters,
                      icon: Badge(
                        // Petit point quand un filtre de ville ou de tri est actif.
                        isLabelVisible: p.city != null || p.sort != 'name',
                        child: const Icon(Icons.tune),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 48,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ChoiceChip(
                        label: const Text('Toutes'),
                        selected: p.specialty == null,
                        onSelected: (_) => p.setSpecialty(null),
                      ),
                    ),
                    for (final s in p.specialties)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: ChoiceChip(
                          label: Text(s),
                          selected: p.specialty == s,
                          onSelected: (_) =>
                              p.setSpecialty(p.specialty == s ? null : s),
                        ),
                      ),
                  ],
                ),
              ),
              if (!p.isLoading && p.error == null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text('${p.total} médecin(s)'),
                ),
              Expanded(child: _buildBody(p)),
            ],
          );
        },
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
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(p.error!),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: p.search,
              child: const Text('Réessayer'),
            ),
          ],
        ),
      );
    }
    // État 3 : aucun résultat
    if (p.items.isEmpty) {
      return const Center(child: Text('Aucun médecin trouvé'));
    }
    // État 4 : la liste
    return ListView.builder(
      controller: _scrollController,
      itemCount: p.items.length + (p.hasMore ? 1 : 0),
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
    );
  }
}