import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/models/time_slots.dart';
import 'package:frontend/screens/appointments/slot_picker_page.dart';
import 'package:frontend/services/appointment_service.dart';



class FakeAppointmentService extends AppointmentService {
  final List<TimeSlot> slots;
  FakeAppointmentService(this.slots);

  @override
  Future<List<TimeSlot>> getSlots(int doctorId, DateTime day) async => slots;
}

Widget _page(List<TimeSlot> slots) => MaterialApp(
      home: SlotPickerPage(doctorId: 1, service: FakeAppointmentService(slots)),
    );

void main() {
  testWidgets("liste vide : affiche 'Pas de consultation ce jour'", (tester) async {
    await tester.pumpWidget(_page([]));
    await tester.pumpAndSettle();
    expect(find.text('Pas de consultation ce jour'), findsOneWidget);
  });

  testWidgets('un créneau pris est désactivé', (tester) async {
    await tester.pumpWidget(_page([
      const TimeSlot(startTime: '09:00', endTime: '09:20', available: true),
      const TimeSlot(startTime: '09:20', endTime: '09:40', available: false),
    ]));
    await tester.pumpAndSettle();

    InkWell inkOf(String label) => tester.widget<InkWell>(find.descendant(
          of: find.byKey(Key('slot-$label')),
          matching: find.byType(InkWell),
        ));

    expect(inkOf('09:00').onTap, isNotNull);
    expect(inkOf('09:20').onTap, isNull);
  });

  testWidgets("choisir une heure active le bouton du bas", (tester) async {
    await tester.pumpWidget(_page([
      const TimeSlot(startTime: '09:00', endTime: '09:20', available: true),
    ]));
    await tester.pumpAndSettle();

    FilledButton button() =>
        tester.widget<FilledButton>(find.byType(FilledButton));

    expect(button().onPressed, isNull);
    await tester.tap(find.byKey(const Key('slot-09:00')));
    await tester.pump();
    expect(button().onPressed, isNotNull);
  });
}