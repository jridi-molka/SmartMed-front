import 'package:frontend/core/utils/time_utils.dart';

class DoctorSummary {
  final int id;
  final String name;
  final String specialty;

  const DoctorSummary({
    required this.id,
    required this.name,
    required this.specialty,
  });

  factory DoctorSummary.fromJson(Map<String, dynamic> json) => DoctorSummary(
        id: json['id'] as int,
        name: json['name'] as String,
        specialty: json['specialty'] as String,
      );
}

class Appointment {
  final int id;
  final DoctorSummary doctor;
  final DateTime date;
  final String startTime;
  final String endTime;
  final String status;

  const Appointment({
    required this.id,
    required this.doctor,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.status,
  });

  /// "09:20:00" devient "09:20" pour l'affichage.
  String get startLabel => hhmm(startTime);
  String get endLabel => hhmm(endTime);

  bool get isBooked => status == 'booked';

  factory Appointment.fromJson(Map<String, dynamic> json) => Appointment(
        id: json['id'] as int,
        doctor: DoctorSummary.fromJson(json['doctor'] as Map<String, dynamic>),
        date: DateTime.parse(json['date'] as String),
        startTime: json['start_time'] as String,
        endTime: json['end_time'] as String,
        status: json['status'] as String,
      );
}