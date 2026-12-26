import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import '../../core/network/api_exception.dart';
import '../../models/doctor.dart';
import '../../services/doctor_service.dart';
import '../../services/location_service.dart';
import '../../core/theme/app_colors.dart';
import '../../widgets/tunisian_motifs.dart';

class NearbyMapPage extends StatefulWidget {
  const NearbyMapPage({super.key});
  @override
  State<NearbyMapPage> createState() => _NearbyMapPageState();
}

class _NearbyMapPageState extends State<NearbyMapPage> {
  final _locationService = LocationService();
  final _doctorService = DoctorService();
  final _mapController = MapController();
  final _pageController = PageController(viewportFraction: 0.85);
  static const _radiusOptions = [5.0, 10.0, 25.0, 50.0];

  LatLng? _me;
  bool _isApproximate = false;
  bool _mapReady = false;
  double _radiusKm = 10;
  List<Doctor> _doctors = [];
  int? _selected;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    final result = await _locationService.getPosition();
    if (!mounted) return;
    setState(() {
      _me = result.position;
      _isApproximate = result.isApproximate;
    });
    await _load();
  }

  Future<void> _load() async {
    if (_me == null) return;
    // Nouvelle recherche : on revient au premier médecin de la liste.
    if (_pageController.hasClients) _pageController.jumpToPage(0);
    setState(() { _isLoading = true; _error = null; _selected = null; });
    try {
      final list = await _doctorService.getNearby(
          lat: _me!.latitude, lon: _me!.longitude, radiusKm: _radiusKm);
      if (!mounted) return;
      setState(() => _doctors = list.items
          .where((d) => d.latitude != null && d.longitude != null)
          .toList());
      _fitAll();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Impossible de joindre le serveur');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  LatLng _pos(Doctor d) => LatLng(d.latitude!, d.longitude!);

  /// Cadre la carte pour voir le patient et tous les médecins.
  void _fitAll() {
    if (!_mapReady || _me == null) return;
    if (_doctors.isEmpty) {
      _mapController.move(_me!, 13);
      return;
    }
    _mapController.fitCamera(CameraFit.coordinates(
      coordinates: [_me!, ..._doctors.map(_pos)],
      padding: const EdgeInsets.fromLTRB(50, 140, 50, 190),
      maxZoom: 15,
    ));
  }

  void _select(int index, {bool fromMarker = false}) {
    setState(() => _selected = index);
    _mapController.move(_pos(_doctors[index]), 15);
    if (fromMarker) {
      _pageController.animateToPage(index,
          duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    }
  }

  /// Les deux flèches et le compteur « 1 / 16 », au-dessus des cartes.
  Widget _buildArrows() {
    final current = _selected ?? 0;
    final last = _doctors.length - 1;

    return Material(
      color: Colors.white,
      elevation: 3,
      borderRadius: BorderRadius.circular(22),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Médecin précédent',
            color: AppColors.primary,
            icon: const Icon(Icons.chevron_left),
            onPressed: current > 0
                ? () => _select(current - 1, fromMarker: true)
                : null,
          ),
          Text(
            '${current + 1} / ${_doctors.length}',
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          IconButton(
            tooltip: 'Médecin suivant',
            color: AppColors.primary,
            icon: const Icon(Icons.chevron_right),
            onPressed: current < last
                ? () => _select(current + 1, fromMarker: true)
                : null,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const primary = AppColors.primary;
    if (_me == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      body: Stack(
        children: [
          // 1. La carte, en plein écran
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _me!,
              initialZoom: 13,
              onMapReady: () { _mapReady = true; _fitAll(); },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.smartmed.app',
              ),
              MarkerLayer(markers: [
                Marker(point: _me!, width: 22, height: 22, child: _MeDot(color: primary)),
                for (var i = 0; i < _doctors.length; i++)
                  Marker(
                    point: _pos(_doctors[i]),
                    width: 48, height: 48,
                    child: GestureDetector(
                      onTap: () => _select(i, fromMarker: true),
                      child: _DoctorPin(
                        letter: _doctors[i].name.replaceFirst('Dr ', '').characters.first,
                        selected: _selected == i,
                        color: primary,
                      ),
                    ),
                  ),
              ]),
              Align(
                alignment: Alignment.bottomLeft,
                child: Container(
                  margin: const EdgeInsets.all(4),
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  color: Colors.white.withAlpha(200),
                  child: const Text(
                    '© OpenStreetMap contributors',
                    style: TextStyle(fontSize: 10, color: Colors.black87),
                  ),
                ),
              ),
            ],
          ),

          // 2. La barre flottante en haut
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Material(
                elevation: 4,
                borderRadius: BorderRadius.circular(16),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(4, 8, 12, 8),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_back),
                          onPressed: () => context.pop(),
                        ),
                        const Expanded(
                          child: Text('Médecins à proximité',
                              style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.ink)),
                        ),
                        if (_isLoading)
                          const SizedBox(width: 18, height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2)),
                      ]),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: _radiusOptions.map((r) => Padding(
                            padding: const EdgeInsets.only(left: 8),
                            child: ChoiceChip(
                              label: Text('${r.toInt()} km'),
                              selected: _radiusKm == r,
                              onSelected: (_) { setState(() => _radiusKm = r); _load(); },
                            ),
                          )).toList(),
                        ),
                      ),
                      if (_isApproximate)
                        const Padding(
                          padding: EdgeInsets.only(top: 6),
                          child: Text('Position approximative (localisation refusée)',
                              style: TextStyle(fontSize: 12, color: AppColors.coral)),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // 3. Le bouton « recentrer »
          Positioned(
            right: 16,
            bottom: 170,
            child: FloatingActionButton.small(
              heroTag: 'fit',
              onPressed: _fitAll,
              backgroundColor: Colors.white,
              foregroundColor: AppColors.primary,
              child: const Icon(Icons.center_focus_strong),
            ),
          ),

          // 4. En bas : cartes des médecins, ou message vide / erreur
          Positioned(
            left: 0, right: 0, bottom: 20,
            child: _buildBottom(primary),
          ),

          // 5. Les flèches pour passer d'un médecin à l'autre
          if (_error == null && _doctors.length > 1)
            Positioned(
              left: 0, right: 0, bottom: 160,
              child: Center(child: _buildArrows()),
            ),
        ],
      ),
    );
  }

  Widget _buildBottom(Color primary) {
    if (_error != null) {
      return _InfoCard(
        icon: Icons.wifi_off,
        text: _error!,
        action: TextButton(onPressed: _load, child: const Text('Réessayer')),
      );
    }
    if (!_isLoading && _doctors.isEmpty) {
      final next = _radiusOptions.where((r) => r > _radiusKm).firstOrNull;
      return _InfoCard(
        icon: Icons.search_off,
        text: 'Aucun médecin à moins de ${_radiusKm.toInt()} km',
        action: next == null ? null : TextButton(
          onPressed: () { setState(() => _radiusKm = next); _load(); },
          child: Text('Élargir à ${next.toInt()} km'),
        ),
      );
    }
    return SizedBox(
      height: 130,
      // Permet aussi de glisser les cartes avec la souris, sur le web
      child: ScrollConfiguration(
        behavior: ScrollConfiguration.of(context).copyWith(
          dragDevices: {
            PointerDeviceKind.touch,
            PointerDeviceKind.mouse,
            PointerDeviceKind.trackpad,
          },
        ),
        child: PageView.builder(
        controller: _pageController,
        itemCount: _doctors.length,
        onPageChanged: _select,
        itemBuilder: (_, i) {
          final d = _doctors[i];
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Card(
              color: Colors.white,
              elevation: _selected == i ? 8 : 3,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => context.push('/doctors/${d.id}'),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(children: [
                    Container(
                      width: 52,
                      height: 52,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: archRadius(52),
                      ),
                      child: Text(d.name.replaceFirst('Dr ', '').characters.first,
                          style: TextStyle(fontSize: 20, color: primary,
                              fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(d.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.ink)),
                          const SizedBox(height: 2),
                          Text(d.specialty, style: const TextStyle(color: AppColors.muted)),
                          const SizedBox(height: 6),
                          Row(children: [
                            // Sprint 4 : la note
                            const Icon(Icons.star_rounded, size: 16, color: AppColors.amber),
                            const SizedBox(width: 4),
                            Text(
                              d.avgRating == null
                                ? 'Nouveau'
                                : '${d.avgRating!.toStringAsFixed(1)} (${d.reviewsCount})',
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(width: 12),
                            // La distance et la ville, comme avant
                            Icon(Icons.place, size: 16, color: primary),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                '${d.distanceKm?.toStringAsFixed(1)} km · ${d.city ?? ''}',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
        ]),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Voir',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ]),
                ),
              ),
            ),
          );
        },
        ),
      ),
    );
  }
}

/// Point bleu de la position du patient.
class _MeDot extends StatelessWidget {
  final Color color;
  const _MeDot({required this.color});
  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: Colors.blue,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 3),
          boxShadow: const [BoxShadow(blurRadius: 6, color: Colors.black26)],
        ),
      );
}

/// Repère en forme d'arc, avec l'initiale du médecin (rose s'il est choisi).
class _DoctorPin extends StatelessWidget {
  final String letter;
  final bool selected;
  final Color color;
  const _DoctorPin({required this.letter, required this.selected, required this.color});
  @override
  Widget build(BuildContext context) => AnimatedScale(
        scale: selected ? 1.25 : 1,
        duration: const Duration(milliseconds: 200),
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.coral : Colors.white,
            borderRadius: archRadius(48),
            border: Border.all(color: color, width: 3),
            boxShadow: const [BoxShadow(blurRadius: 6, color: Colors.black26)],
          ),
          child: Text(letter,
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: selected ? Colors.white : color)),
        ),
      );
}

/// Carte d'information en bas (liste vide ou erreur).
class _InfoCard extends StatelessWidget {
  final IconData icon;
  final String text;
  final Widget? action;
  const _InfoCard({required this.icon, required this.text, this.action});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Card(
          color: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              Icon(icon, color: AppColors.primary),
              const SizedBox(width: 12),
              Expanded(child: Text(text)),
              ?action,
            ]),
          ),
        ),
      );
}