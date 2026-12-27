import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/notification_service.dart';
import 'package:frontend/services/push_service.dart';

class _Devices extends NotificationService {
  int requests = 0;

  @override
  Future<void> registerDevice(String token, String platform) async {
    requests++;
  }

  @override
  Future<void> unregisterDevice(String token) async {
    requests++;
  }
}

void main() {
  test('Sans configuration Firebase les sessions restent utilisables', () async {
    final devices = _Devices();
    final push = PushService(service: devices);
    for (final id in [1, 2]) {
      await push.start(id, () => fail('Aucun push attendu'));
      await push.stop();
    }
    expect(devices.requests, 0);
  });
}
