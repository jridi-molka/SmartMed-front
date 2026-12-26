class Doctor {
  final int id;
  final int userId;
  final String name;
  final String specialty;
  final String? bio;
  final String? address;
  final String? city;
  final int consultationDurationMin;
  final double? latitude;
  final double? longitude;
  final double? distanceKm;
  final double? avgRating;   // null = pas encore d'avis
  final int reviewsCount;

  const Doctor({
    required this.id,
    required this.userId,
    required this.name,
    required this.specialty,
    this.bio,
    this.address,
    this.city,
    required this.consultationDurationMin,
    this.latitude,
    this.longitude,
    this.distanceKm,
    this.avgRating,
    required this.reviewsCount,
  });

  factory Doctor.fromJson(Map<String, dynamic> json) => Doctor(
        id: json['id'] as int,
        userId: json['user_id'] as int,
        name: json['name'] as String,
        specialty: json['specialty'] as String,
        bio: json['bio'] as String?,
        address: json['address'] as String?,
        city: json['city'] as String?,
        consultationDurationMin: json['consultation_duration_min'] as int,
        latitude: (json['latitude'] as num?)?.toDouble(),
        longitude: (json['longitude'] as num?)?.toDouble(),
        distanceKm: (json['distance_km'] as num?)?.toDouble(),
        avgRating: (json['avg_rating'] as num?)?.toDouble(),
        reviewsCount: json['reviews_count'] as int? ?? 0,
      );
}

/// Une page de résultats de la recherche : les médecins + le nombre total.
class DoctorPage {
  final List<Doctor> items;
  final int total;

  const DoctorPage({required this.items, required this.total});

  factory DoctorPage.fromJson(Map<String, dynamic> json) => DoctorPage(
        items: (json['items'] as List)
            .map((e) => Doctor.fromJson(e as Map<String, dynamic>))
            .toList(),
        total: json['total'] as int,
      );
}