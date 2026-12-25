import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

class LocationResult {
  final LatLng position;
  final bool isApproximate;
  const LocationResult(this.position, {this.isApproximate = false});
}

class LocationService {
  static const _fallback = LatLng(36.8065, 10.1815); // centre de Tunis

  /// Dernière vraie position trouvée, gardée tant que l'appli est ouverte.
  static LocationResult? _cache;

  /// Renvoie la position : depuis la mémoire si on la connaît déjà, sinon on la cherche.
  Future<LocationResult> getPosition() async {
    if (_cache != null) return _cache!; // déjà connue : réponse immédiate

    final result = await _findPosition();
    if (!result.isApproximate) _cache = result; // on ne garde que la vraie position
    return result;
  }

  /// Oublie la position en mémoire (par exemple à la déconnexion).
  static void clearCache() => _cache = null;

  /// Demande la position au téléphone ou au navigateur.
  Future<LocationResult> _findPosition() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return const LocationResult(_fallback, isApproximate: true);
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return const LocationResult(_fallback, isApproximate: true);
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,     // plus rapide, assez précis pour des médecins à quelques km
          timeLimit: Duration(seconds: 5),    // on n'attend pas plus de 5 secondes
        ),
      );
      return LocationResult(LatLng(pos.latitude, pos.longitude));
    } catch (_) {
      // GPS lent, navigateur qui bloque... : jamais d'écran bloqué
      return const LocationResult(_fallback, isApproximate: true);
    }
  }
}