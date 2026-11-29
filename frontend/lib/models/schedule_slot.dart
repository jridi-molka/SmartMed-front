class ScheduleSlot {
  final int weekday; // 0 = lundi ... 6 = dimanche
  final String startTime; // "09:00"
  final String endTime; // "17:00"

  const ScheduleSlot({
    required this.weekday,
    required this.startTime,
    required this.endTime,
  });

  factory ScheduleSlot.fromJson(Map<String, dynamic> json) {
    return ScheduleSlot(
      weekday: json['weekday'] as int,
      startTime: json['start_time'] as String,
      endTime: json['end_time'] as String,
    );
  }

  Map<String, dynamic> toJson() => {
        'weekday': weekday,
        'start_time': startTime,
        'end_time': endTime,
      };
}