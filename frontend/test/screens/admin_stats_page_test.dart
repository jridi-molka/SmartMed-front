import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/screens/admin/admin_stats_page.dart';
import 'package:frontend/models/admin.dart';
import 'package:frontend/core/utils/time_utils.dart';
import 'package:fl_chart/fl_chart.dart';

AdminStats data(bool empty) => AdminStats.fromJson({
  'users_by_role': {'doctor': 2},
  'appointments_by_status': {'completed': empty ? 0 : 3},
  'no_show_rate': 0,
  'avg_rating': empty ? null : 4.5,
  'wait_prediction': {
    'pairs': empty ? 0 : 2,
    'mae_model': empty ? null : 3.5,
    'mae_formula': empty ? null : 7,
  },
  'appointments_per_day': [
    if (!empty) {'date': apiDate(DateTime.now()), 'count': 3},
  ],
  'top_specialties': [
    if (!empty) {'specialty': 'Cardiologie', 'count': 3},
  ],
});

void main() {
  test('Période inclusive et changement d’année', () {
    final days = statsPeriod(DateTime(2027, 1, 2), 30);
    expect(apiDate(days.first), '2026-12-04');
    expect(apiDate(days.last), '2027-01-02');
  });
  testWidgets('Téléphone, graphiques et période vide', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 740));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final calls = <int>[];
    await tester.pumpWidget(
      MaterialApp(
        home: AdminStatsPage(
          load: (days) async {
            calls.add(days.length);
            return data(days.length == 30);
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(LineChart), findsOneWidget);
    expect(find.byType(BarChart), findsOneWidget);
    expect(find.text('3,5 min'), findsOneWidget);
    expect(find.text('Cardiologie'), findsOneWidget);
    await tester.tap(find.text('30 jours'));
    await tester.pumpAndSettle();
    expect(calls, [7, 30]);
    expect(find.textContaining('Aucun rendez-vous'), findsOneWidget);
    expect(find.textContaining('Aucune consultation'), findsOneWidget);
  });
  testWidgets('Nouvel essai après erreur réseau', (tester) async {
    var attempts = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: AdminStatsPage(
          load: (days) async {
            if (++attempts == 1) throw Exception();
            return data(false);
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.byType(LineChart), findsOneWidget);
  });
}
