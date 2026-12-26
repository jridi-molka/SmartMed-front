class AdminUser {
  final int id;
  final String name;
  final String email;
  final String role;
  final bool isActive;

  const AdminUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.isActive,
  });

  factory AdminUser.fromJson(Map<String, dynamic> json) => AdminUser(
        id: json['id'] as int,
        name: json['name'] as String,
        email: json['email'] as String,
        role: json['role'] as String,
        isActive: json['is_active'] as bool,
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