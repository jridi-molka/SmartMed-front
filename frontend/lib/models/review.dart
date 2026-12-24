class Review {
  final int id;
  final int doctorId;
  final int appointmentId;
  final String patientName;
  final int rating;
  final String? comment;
  final String? sentiment;
  final List<String> themes;
  final DateTime createdAt;

  const Review({
    required this.id,
    required this.doctorId,
    required this.appointmentId,
    required this.patientName,
    required this.rating,
    this.comment,
    this.sentiment,
    this.themes = const [],
    required this.createdAt,
  });

  factory Review.fromJson(Map<String, dynamic> json) => Review(
        id: json['id'] as int,
        doctorId: json['doctor_id'] as int,
        appointmentId: json['appointment_id'] as int,
        patientName: json['patient_name'] as String,
        rating: json['rating'] as int,
        comment: json['comment'] as String?,
        sentiment: json['sentiment'] as String?,
        themes: (json['themes'] as List?)?.cast<String>() ?? const [],
        createdAt: DateTime.parse(json['created_at'] as String),
      );
}