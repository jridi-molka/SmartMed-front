import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

class LocationResult {
  final LatLng position;
  final bool isApproximate;
  const LocationResult(this.position, {this.isApproximate = false});
}

class LocationService {
  static const _fallback = LatLng(36.8065, 10.1815); // centre de Tunis

  Future<LocationResult> getPosition() async {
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
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 10),
        ),
      );
      return LocationResult(LatLng(pos.latitude, pos.longitude));
    } catch (_) {
      // GPS lent, navigateur qui bloque... : jamais d'écran bloqué
      return const LocationResult(_fallback, isApproximate: true);
    }
  }
}