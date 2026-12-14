DateTime? _parseDate(Object? value) =>
    value == null ? null : DateTime.parse(value as String);

class QueueEntry {
  final int id;
  final String patientName;
  final String appointmentTime;
  final String status;
  final DateTime checkedInAt;
  final DateTime? calledAt;
  final DateTime? startedAt;
  final DateTime? endedAt;

  const QueueEntry({
    required this.id,
    required this.patientName,
    required this.appointmentTime,
    required this.status,
    required this.checkedInAt,
    this.calledAt,
    this.startedAt,
    this.endedAt,
  });

  factory QueueEntry.fromJson(Map<String, dynamic> json) => QueueEntry(
        id: json['id'] as int,
        patientName: json['patient_name'] as String,
        appointmentTime: json['appointment_time'] as String,
        status: json['status'] as String,
        checkedInAt: DateTime.parse(json['checked_in_at'] as String),
        calledAt: _parseDate(json['called_at']),
        startedAt: _parseDate(json['started_at']),
        endedAt: _parseDate(json['ended_at']),
      );
}