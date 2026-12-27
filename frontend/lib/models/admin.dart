class AdminUser {
  final int id;
  final String name;
  final String email;
  final String role;
  final bool isActive;
  final int upcomingAppointments;

  const AdminUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.isActive,
    this.upcomingAppointments = 0,
  });

  factory AdminUser.fromJson(Map<String, dynamic> json) => AdminUser(
        id: json['id'] as int,
        name: json['name'] as String,
        email: json['email'] as String,
        role: json['role'] as String,
        isActive: json['is_active'] as bool,
        upcomingAppointments: json['upcoming_appointments'] as int? ?? 0,
      );
}

class AdminUserPage {
  final List<AdminUser> items;
  final int total;

  const AdminUserPage({required this.items, required this.total});

  factory AdminUserPage.fromJson(Map<String, dynamic> json) => AdminUserPage(
        items: (json['items'] as List)
            .map((e) => AdminUser.fromJson(e as Map<String, dynamic>))
            .toList(),
        total: json['total'] as int,
      );
}

class AdminDoctor {
  final int id;
  final String name;
  final String email;
  final String specialty;
  final String? city;
  final bool isVerified;
  final bool isActive;

  const AdminDoctor({
    required this.id,
    required this.name,
    required this.email,
    required this.specialty,
    this.city,
    required this.isVerified,
    required this.isActive,
  });

  factory AdminDoctor.fromJson(Map<String, dynamic> json) => AdminDoctor(
        id: json['id'] as int,
        name: json['name'] as String,
        email: json['email'] as String,
        specialty: json['specialty'] as String,
        city: json['city'] as String?,
        isVerified: json['is_verified'] as bool,
        isActive: json['is_active'] as bool,
      );
}

class AdminDoctorPage {
  final List<AdminDoctor> items;
  final int total;

  const AdminDoctorPage({required this.items, required this.total});

  factory AdminDoctorPage.fromJson(Map<String, dynamic> json) =>
      AdminDoctorPage(
        items: (json['items'] as List)
            .map((e) => AdminDoctor.fromJson(e as Map<String, dynamic>))
            .toList(),
        total: json['total'] as int,
      );
}

class AdminReview {
  final int id;
  final int doctorId;
  final String patientName;
  final int rating;
  final String? comment;
  final String? sentiment;
  final List<String> themes;
  final bool hidden;
  final String? hiddenReason;
  final bool contradiction; // l'IA contredit la note
  final DateTime createdAt;

  const AdminReview({
    required this.id,
    required this.doctorId,
    required this.patientName,
    required this.rating,
    this.comment,
    this.sentiment,
    required this.themes,
    required this.hidden,
    this.hiddenReason,
    required this.contradiction,
    required this.createdAt,
  });

  factory AdminReview.fromJson(Map<String, dynamic> json) => AdminReview(
        id: json['id'] as int,
        doctorId: json['doctor_id'] as int,
        patientName: json['patient_name'] as String,
        rating: json['rating'] as int,
        comment: json['comment'] as String?,
        sentiment: json['sentiment'] as String?,
        themes: (json['themes'] as List? ?? []).map((e) => e as String).toList(),
        hidden: json['hidden'] as bool,
        hiddenReason: json['hidden_reason'] as String?,
        contradiction: json['contradiction'] as bool,
        createdAt: DateTime.parse(json['created_at'] as String),
      );
}

class AdminReviewPage {
  final List<AdminReview> items;
  final int total;

  const AdminReviewPage({required this.items, required this.total});

  factory AdminReviewPage.fromJson(Map<String, dynamic> json) =>
      AdminReviewPage(
        items: (json['items'] as List)
            .map((e) => AdminReview.fromJson(e as Map<String, dynamic>))
            .toList(),
        total: json['total'] as int,
      );
}

class AdminStats {
  final Map<String, int> users, statuses, daily;
  final List<({String name, int count})> specialties;
  final num rate;
  final num? rating, model, formula;
  final int pairs;
  AdminStats.fromJson(Map<String, dynamic> json)
    : users = Map<String, int>.from(json['users_by_role']),
      statuses = Map<String, int>.from(json['appointments_by_status']),
      daily = {
        for (final row in json['appointments_per_day'])
          row['date'] as String: row['count'] as int,
      },
      specialties = [
        for (final row in json['top_specialties'])
          (name: row['specialty'] as String, count: row['count'] as int),
      ],
      rate = json['no_show_rate'],
      rating = json['avg_rating'],
      pairs = json['wait_prediction']['pairs'],
      model = json['wait_prediction']['mae_model'],
      formula = json['wait_prediction']['mae_formula'];
}
