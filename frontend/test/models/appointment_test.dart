import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/models/appointment.dart';

void main() {
  test('fromJson lit le médecin imbriqué et formate les heures', () {
    final a = Appointment.fromJson({
      'id': 12,
      'date': '2026-12-01',
      'start_time': '09:20:00',
      'end_time': '09:40:00',
      'status': 'booked',
      'doctor': {'id': 3, 'name': 'Dr Amel Gharbi', 'specialty': 'Dermatologue'},
    });

    expect(a.id, 12);
    expect(a.doctor.name, 'Dr Amel Gharbi');
    expect(a.startLabel, '09:20');
    expect(a.endLabel, '09:40');
    expect(a.isBooked, isTrue);
  });
}