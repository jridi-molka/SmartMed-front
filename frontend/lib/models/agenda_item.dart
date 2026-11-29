class AgendaItem {
  final int id;
  final String patientName;
  final DateTime date;
  final String startTime;
  final String endTime;
  final String status;

  const AgendaItem({
    required this.id,
    required this.patientName,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.status,
  });

  factory AgendaItem.fromJson(Map<String, dynamic> json) => AgendaItem(
        id: json['id'] as int,
        patientName: json['patient_name'] as String,
        date: DateTime.parse(json['date'] as String),
        startTime: json['start_time'] as String,
        endTime: json['end_time'] as String,
        status: json['status'] as String,
      );
}