import '../core/utils/time_utils.dart';

class AppointmentDoctor {
  const AppointmentDoctor({
    required this.id,
    required this.name,
    required this.specialty,
  });

  final int id;
  final String name;
  final String specialty;

  factory AppointmentDoctor.fromJson(Map<String, dynamic> json) {
    return AppointmentDoctor(
      id: json['id'] as int,
      name: json['name'] as String,
      specialty: json['specialty'] as String,
    );
  }
}

class Appointment {
  const Appointment({
    required this.id,
    required this.doctor,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.status,
  });

  final int id;
  final AppointmentDoctor doctor;
  final String date;       // "2026-12-01"
  final String startTime;  // "09:20:00"
  final String endTime;
  final String status;     // booked | cancelled | completed | no_show

  factory Appointment.fromJson(Map<String, dynamic> json) {
    return Appointment(
      id: json['id'] as int,
      doctor: AppointmentDoctor.fromJson(
          json['doctor'] as Map<String, dynamic>),
      date: json['date'] as String,
      startTime: json['start_time'] as String,
      endTime: json['end_time'] as String,
      status: json['status'] as String,
    );
  }

  String get startLabel => hhmm(startTime);
  String get endLabel => hhmm(endTime);
  bool get isBooked => status == 'booked';
}