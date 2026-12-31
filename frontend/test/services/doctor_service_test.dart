import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/network/api_exception.dart';
import 'package:frontend/models/doctor.dart';
import 'package:frontend/services/doctor_service.dart';
import 'package:frontend/widgets/doctor_card.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const profile = {
  'id': 7,
  'user_id': 23,
  'name': 'Dr Exemple',
  'specialty': 'Médecine générale',
  'consultation_duration_min': 20,
};

Future<T> simulate<T>(
  String path,
  int status,
  Object body,
  Future<T> Function(DoctorService) run, {
  Map<String, String>? filters,
}) {
  return http.runWithClient(
    () => run(DoctorService()),
    () => MockClient((request) async {
      expect(request.method, 'GET');
      expect(request.url.path, path);
      expect(request.headers['Authorization'], 'Bearer test-session');
      if (filters != null) expect(request.url.queryParameters, filters);
      return http.Response(
        jsonEncode(body),
        status,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(
    () => FlutterSecureStorage.setMockInitialValues({
      'access_token': 'test-session',
    }),
  );
  test('200 : filtres encodés et liste de médecins', () async {
    final page = await simulate(
      '/doctors',
      200,
      {
        'items': [profile],
        'total': 1,
      },
      (s) => s.getDoctors(
        city: 'La Marsa',
        specialty: 'Médecine générale',
        name: 'Exemple',
      ),
      filters: {
        'skip': '0',
        'limit': '20',
        'sort': 'name',
        'city': 'La Marsa',
        'specialty': 'Médecine générale',
        'name': 'Exemple',
      },
    );
    expect(page.total, 1);
    expect(page.items.single.name, 'Dr Exemple');
  });
  for (final code in [401, 404, 422]) {
    test('$code : restitue le détail FastAPI', () async {
      final reason = {
        401: 'Connexion requise',
        404: 'Médecin introuvable',
        422: 'Identifiant invalide',
      }[code]!;
      final id = code == 422 ? -1 : 7;
      await expectLater(
        simulate('/doctors/$id', code, {
          'detail': code == 422
              ? [
                  {'msg': reason},
                ]
              : reason,
        }, (s) => s.getDoctor(id)),
        throwsA(
          isA<ApiException>().having((e) => e.message, 'message', reason),
        ),
      );
    });
  }
  test('404 sur mon profil : proposer la création', () async {
    expect(
      await simulate('/doctors/me', 404, {
        'detail': 'Profil absent',
      }, (s) => s.getMyProfile()),
      isNull,
    );
  });
  testWidgets('DoctorCard affiche le nom et la spécialité', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: DoctorCard(doctor: Doctor.fromJson(profile))),
      ),
    );
    expect(find.text('Dr Exemple'), findsOneWidget);
    expect(find.text('Médecine générale'), findsOneWidget);
  });
}
