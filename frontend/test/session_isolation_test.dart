import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/models/appointment.dart';
import 'package:frontend/models/queue_status.dart';
import 'package:frontend/providers/appointment_provider.dart';
import 'package:frontend/providers/queue_provider.dart';
import 'package:frontend/services/appointment_service.dart';
import 'package:frontend/services/queue_service.dart';

class _Queue extends QueueService {
  final result = Completer<QueueStatus>();
  @override
  Future<QueueStatus?> getMyQueue() => result.future;
  @override
  Future<QueueStatus> checkIn(int appointmentId) => result.future;
}

class _Appointments extends AppointmentService {
  final result = Completer<List<Appointment>>();
  @override
  Future<List<Appointment>> getMyAppointments(String when) => result.future;
}

void main() {
  for (final checkIn in [false, true]) {
    test(
      'Ignore une ancienne file apres changement de compte (checkIn=$checkIn)',
      () async {
        final service = _Queue();
        final provider = QueueProvider(service: service);
        final pending = checkIn ? provider.checkIn(1) : provider.refresh();
        provider.clear();
        service.result.complete(
          QueueStatus(
            queueEntryId: 1,
            status: 'waiting',
            position: 1,
            patientsBefore: 0,
            estimatedWaitMinutes: 7,
            method: 'model',
            updatedAt: DateTime.now(),
          ),
        );
        await pending;
        expect(provider.status, isNull);
      },
    );
  }
  test('Ignore les rendez-vous du compte precedent', () async {
    final service = _Appointments();
    final provider = AppointmentProvider(service: service);
    final pending = provider.load();
    provider.clear();
    service.result.complete([
      Appointment(
        id: 1,
        doctor: const DoctorSummary(id: 1, name: 'Test', specialty: 'Test'),
        date: DateTime.now(),
        startTime: '00:56',
        endTime: '01:11',
        status: 'booked',
      ),
    ]);
    await pending;
    expect(provider.upcoming, isEmpty);
    expect(provider.past, isEmpty);
  });
}
