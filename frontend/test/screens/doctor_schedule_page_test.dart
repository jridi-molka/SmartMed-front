import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/models/schedule_slot.dart';
import 'package:frontend/screens/doctors/doctor_schedule_page.dart';
import 'package:frontend/services/doctor_service.dart';

class FakeDoctorService extends DoctorService {
  final List<ScheduleSlot> slots;
  final bool serverDown;
  List<String>? saved; // null = rien n'a été envoyé

  FakeDoctorService(this.slots, {this.serverDown = false});

  @override
  Future<List<ScheduleSlot>> getMySchedule() async => slots;

  @override
  Future<List<ScheduleSlot>> saveMySchedule(List<ScheduleSlot> slots) async {
    if (serverDown) throw Exception('serveur éteint');
    saved = [
      for (final s in slots) '${s.weekday} ${s.startTime}-${s.endTime}',
    ];
    return slots;
  }
}

ScheduleSlot _monday(String start, String end) =>
    ScheduleSlot(weekday: 0, startTime: start, endTime: end);

void main() {
  /// Ouvre la page sur un écran assez haut pour voir toute la semaine.
  Future<FakeDoctorService> open(
    WidgetTester tester,
    List<ScheduleSlot> slots, {
    bool serverDown = false,
  }) async {
    tester.view.physicalSize = const Size(600, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final service = FakeDoctorService(slots, serverDown: serverDown);
    await tester.pumpWidget(
      MaterialApp(home: DoctorSchedulePage(service: service)),
    );
    await tester.pumpAndSettle();
    return service;
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  final save = find.text('Enregistrer');
  final add = find.text('Ajouter une plage');
  final remove = find.byTooltip('Supprimer cette plage');

  testWidgets('charger deux plages puis enregistrer renvoie les deux', (
    tester,
  ) async {
    final service = await open(tester, [
      _monday('09:00', '12:00'),
      _monday('14:00', '17:00'),
    ]);
    expect(find.text('09:00'), findsOneWidget);
    expect(find.text('14:00'), findsOneWidget);

    await tap(tester, save);
    expect(service.saved, ['0 09:00-12:00', '0 14:00-17:00']);
  });

  testWidgets('deux plages qui se chevauchent sont refusées', (tester) async {
    final service = await open(tester, [
      _monday('11:00', '14:00'),
      _monday('09:00', '12:00'),
    ]);
    await tap(tester, save);
    expect(
      find.text('Lundi : les plages 09:00-12:00 et 11:00-14:00 se chevauchent'),
      findsOneWidget,
    );
    expect(service.saved, isNull);
  });

  testWidgets('deux plages qui se touchent sont acceptées', (tester) async {
    final service = await open(tester, [
      _monday('09:00', '12:00'),
      _monday('12:00', '14:00'),
    ]);
    await tap(tester, save);
    expect(service.saved, ['0 09:00-12:00', '0 12:00-14:00']);
  });

  for (final end in ['08:00', '09:00']) {
    testWidgets('une plage 09:00-$end est refusée', (tester) async {
      final service = await open(tester, [_monday('09:00', end)]);
      await tap(tester, save);
      expect(
        find.text(
          'Lundi : dans la plage 09:00-$end, la fin doit être après le début',
        ),
        findsOneWidget,
      );
      expect(service.saved, isNull);
    });
  }

  testWidgets('ajouter puis supprimer une plage', (tester) async {
    final service = await open(tester, [_monday('09:00', '12:00')]);
    expect(remove, findsNothing); // une seule plage : pas de croix

    await tap(tester, add);
    await tap(tester, save);
    expect(service.saved, ['0 09:00-12:00', '0 12:00-13:00']);

    await tap(tester, remove.first);
    await tap(tester, save);
    expect(service.saved, ['0 12:00-13:00']);
  });

  testWidgets('une plage ajoutée ne dépasse jamais minuit', (tester) async {
    final service = await open(tester, [_monday('20:00', '23:00')]);
    await tap(tester, add);
    expect(
      find.text(
        'Lundi : il ne reste pas assez de place après la dernière plage',
      ),
      findsOneWidget,
    );
    expect(remove, findsNothing); // rien n'a été ajouté
    expect(service.saved, isNull);
  });

  testWidgets('désactiver puis réactiver un jour garde ses plages', (
    tester,
  ) async {
    final service = await open(tester, [
      _monday('09:00', '12:00'),
      _monday('14:00', '17:00'),
    ]);
    await tap(tester, find.byType(Switch).first);
    expect(find.text('09:00'), findsNothing);

    await tap(tester, find.byType(Switch).first);
    await tap(tester, save);
    expect(service.saved, ['0 09:00-12:00', '0 14:00-17:00']);
  });

  testWidgets("si l'enregistrement échoue, les plages restent à l'écran", (
    tester,
  ) async {
    await open(tester, [_monday('09:00', '12:00')], serverDown: true);
    await tap(tester, add);
    await tap(tester, save);
    expect(find.text('Impossible de joindre le serveur'), findsOneWidget);
    expect(find.text('09:00'), findsOneWidget);
    expect(find.text('13:00'), findsOneWidget);
    expect(remove, findsNWidgets(2));
  });
}
