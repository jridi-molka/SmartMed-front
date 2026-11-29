class TimeSlot {
  final String startTime;
  final String endTime;
  final bool available;

  const TimeSlot({
    required this.startTime,
    required this.endTime,
    required this.available,
  });

  factory TimeSlot.fromJson(Map<String, dynamic> json) => TimeSlot(
        startTime: json['start_time'] as String,
        endTime: json['end_time'] as String,
        available: json['available'] as bool,
      );
}