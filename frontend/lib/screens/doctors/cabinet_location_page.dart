import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../services/doctor_service.dart';
import '../../services/location_service.dart';
import '../../widgets/hero_header.dart';
import '../../widgets/state_message.dart';
import '../../widgets/tunisian_motifs.dart';

class CabinetLocationPage extends StatefulWidget {
  const CabinetLocationPage({super.key});

  @override
  State<CabinetLocationPage> createState() => _CabinetLocationPageState();
}

class _CabinetLocationPageState extends State<CabinetLocationPage> {
  final _doctorService = DoctorService();
  final _locationService = LocationService();
  final _mapController = MapController();

  /// Où ouvrir la carte si le médecin n'a pas encore de position.
  static const _tunis = LatLng(36.8065, 10.1815);
  static const _cityCenters = {
    'tunis': _tunis,
    'sfax': LatLng(34.7406, 10.7603),
    'sousse': LatLng(35.8256, 10.6084),
  };

  LatLng _center = _tunis;
  LatLng? _saved; // position enregistrée sur le serveur
  LatLng? _picked; // position choisie sur la carte
  bool _isLoading = true;
  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  /// Charge la position actuelle du cabinet.
  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final doctor = await _doctorService.getMyProfile();
      if (!mounted) return;

      // null = le médecin n'a pas encore créé son profil
      if (doctor == null) {
        setState(() => _error = "Créez d'abord votre profil professionnel.");
        return;
      }

      final lat = doctor.latitude;
      final lon = doctor.longitude;
      setState(() {
        _saved = lat != null && lon != null ? LatLng(lat, lon) : null;
        _picked = _saved;
        _center = _saved ??
            _cityCenters[doctor.city?.trim().toLowerCase()] ??
            _tunis;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Impossible de joindre le serveur');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }
  /// Place l'épingle là où se trouve le médecin en ce moment.
  Future<void> _useMyPosition() async {
    final result = await _locationService.getPosition();
    if (!mounted) return;
    if (result.isApproximate) {
      _showMessage('Localisation indisponible : appuyez sur la carte.');
      return;
    }
    setState(() => _picked = result.position);
    _mapController.move(result.position, 16);
  }

  Future<void> _save() async {
    final position = _picked;
    if (position == null) return;
    setState(() => _isSaving = true);
    try {
      await _doctorService.updateMyLocation(
          position.latitude, position.longitude);
      if (!mounted) return;
      setState(() => _saved = position);
      _showMessage('Position du cabinet enregistrée');
    } on ApiException catch (e) {
      if (mounted) _showMessage(e.message);
    } catch (_) {
      if (mounted) _showMessage('Impossible de joindre le serveur');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          const HeroHeader(
            title: 'Position du cabinet',
            subtitle: 'Appuyez sur la carte pour placer votre cabinet',
            illustration: HeroIcon(icon: Icons.location_on),
          ),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    final error = _error;
    if (error != null) return StateMessage.error(error, onRetry: _load);

    final picked = _picked;
    final canSave = picked != null && picked != _saved && !_isSaving;

    return Column(
      children: [
        Expanded(
          child: Stack(
            children: [
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: _center,
                  initialZoom: _saved == null ? 13 : 16,
                  onTap: (_, point) {
                    if (!_isSaving) setState(() => _picked = point);
                  },
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.smartmed.app',
                  ),
                  if (picked != null)
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: picked,
                          width: 48,
                          height: 48,
                          alignment: Alignment.topCenter,
                          child: Container(
                            decoration: BoxDecoration(
                              color: AppColors.coral,
                              borderRadius: archRadius(48),
                              border: Border.all(
                                  color: AppColors.primary, width: 3),
                            ),
                            child: const Icon(Icons.medical_services,
                                size: 22, color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
              // Mention obligatoire d'OpenStreetMap
              Positioned(
                left: 4,
                bottom: 4,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  color: Colors.white.withAlpha(200),
                  child: const Text('© OpenStreetMap contributors',
                      style: TextStyle(fontSize: 10, color: AppColors.ink)),
                ),
              ),
              Positioned(
                right: 16,
                bottom: 16,
                child: FloatingActionButton.small(
                  tooltip: 'Utiliser ma position',
                  onPressed: _isSaving ? null : _useMyPosition,
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(borderRadius: archRadius(40)),
                  child: const Icon(Icons.my_location),
                ),
              ),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: canSave ? _save : null,
                child: Text(_isSaving ? 'Enregistrement…' : 'Enregistrer'),
              ),
            ),
          ),
        ),
      ],
    );
  }
}