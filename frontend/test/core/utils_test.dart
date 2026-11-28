import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:frontend/core/utils/response_utils.dart';
import 'package:frontend/core/utils/time_utils.dart';

void main() {
  test('hhmm accepte HH:MM et HH:MM:SS', () {
    expect(hhmm('09:00'), '09:00');
    expect(hhmm('09:00:00'), '09:00');
  });

  test('apiDate donne yyyy-MM-dd', () {
    expect(apiDate(DateTime(2026, 12, 7)), '2026-12-07');
  });

  test('errorMessage lit un detail texte', () {
    final r = http.Response('{"detail":"Too late to cancel"}', 409);
    expect(errorMessage(r), 'Too late to cancel');
  });

  test('errorMessage lit un detail en liste (422)', () {
    final r = http.Response('{"detail":[{"msg":"Date invalide"}]}', 422);
    expect(errorMessage(r), 'Date invalide');
  });
}