import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/models/appointment.dart';

void main() {
  test('Appointment.fromJson lit le rendez-vous et son médecin', () {
    final a = Appointment.fromJson({
      'id': 12,
      'doctor': {'id': 3, 'name': 'Dr Salma Trabelsi', 'specialty': 'Cardiologue'},
      'date': '2026-12-28',
      'start_time': '09:20:00',
      'end_time': '09:40:00',
      'status': 'booked',
    });

    expect(a.id, 12);
    expect(a.doctor.id, 3);
    expect(a.doctor.name, 'Dr Salma Trabelsi');
    expect(a.doctor.specialty, 'Cardiologue');
    expect(a.date, DateTime(2026, 12, 28));
    expect(a.startTime, '09:20:00');
    expect(a.endTime, '09:40:00');
    expect(a.status, 'booked');
  });
}
