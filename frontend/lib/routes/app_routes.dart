class AppRoutes {
  static const String splash = '/splash';
  static const String login = '/login';
  static const String home = '/home';
  static const String register = '/register';
  static const String profile = '/profile';
  static const String doctors = '/doctors';
  static const String doctorDetail = '/doctors/:id';
  static String doctorDetailPath(int id) => '/doctors/$id';
  static const doctorBook = '/doctors/:id/book';
  static const String doctorProfile = '/doctor-profile';
  static const String doctorSchedule = '/doctor-schedule';
  static const String myAppointments = '/my-appointments';
  static const String doctorAgenda = '/doctor-agenda';
  static const String queue = '/queue';
  static String doctorBookPath(int id) => '/doctors/$id/book';
  static const String doctorQueue = '/doctor-queue';
  static const notifications = '/notifications';
  static const String adminStats = '/admin/stats';
  static const String adminUsers = '/admin/users';
  static const String adminDoctors = '/admin/doctors';
  static const adminReviews = '/admin/reviews';
  static const nearbyMap = '/doctors/map';
  static const recommendations = '/recommendations';
  static const cabinetLocation = '/doctor/location';
}
