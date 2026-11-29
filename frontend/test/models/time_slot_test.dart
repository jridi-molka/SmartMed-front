import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/constants/api_constants.dart';
import 'package:frontend/models/time_slots.dart';

void main() {
  test('TimeSlot.fromJson lit start_time, end_time et available', () {
    final slot = TimeSlot.fromJson({
      'start_time': '09:00',
      'end_time': '09:20',
      'available': true,
    });
    expect(slot.startTime, '09:00');
    expect(slot.endTime, '09:20');
    expect(slot.available, true);
  });

  test("l'adresse des créneaux contient la date", () {
    expect(
      ApiConstants.doctorSlots(7, '2026-12-07'),
      '/doctors/7/slots?date=2026-12-07',
    );
  });
}