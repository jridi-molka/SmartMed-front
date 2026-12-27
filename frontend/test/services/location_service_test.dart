import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/location_service.dart';
import 'package:geolocator/geolocator.dart';

class _GpsUnavailable extends GeolocatorPlatform {
  int calls = 0;

  @override
  Future<bool> isLocationServiceEnabled() async {
    calls++;
    return false;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('GPS indisponible : Tunis approximatif, sans mise en cache', () async {
    final original = GeolocatorPlatform.instance;
    final gps = _GpsUnavailable();
    addTearDown(() {
      GeolocatorPlatform.instance = original;
      LocationService.clearCache();
    });
    LocationService.clearCache();
    GeolocatorPlatform.instance = gps;
    final service = LocationService();
    final result = await service.getPosition();
    expect(result.isApproximate, isTrue);
    expect(result.position.latitude, closeTo(36.8065, 0.0001));
    expect(result.position.longitude, closeTo(10.1815, 0.0001));
    await service.getPosition();
    expect(gps.calls, 2);
  });
}
