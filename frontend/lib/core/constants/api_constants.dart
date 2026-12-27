class ApiConstants {
  static const String baseUrl = 'http://localhost:8000';

  static const String login = '/auth/login';
  static const String register = '/auth/register';
  static const String logout = '/auth/logout';
  static const String me = '/users/me';
    static const String doctors = '/doctors';
  static const String specialties = '/doctors/specialties';
  static const String doctorsMe = '/doctors/me';
  static const String doctorsMeSchedule = '/doctors/me/schedule';

  static String doctor(int id) => '/doctors/$id';
  static String doctorSchedule(int id) => '/doctors/$id/schedule';

    // ---- Sprint 3 : rendez-vous ----
  static String doctorSlots(int doctorId, String date) =>
      '/doctors/$doctorId/slots?date=$date';
  static const appointments = '/appointments';
  static const myAppointments = '/appointments/me';
  static String cancelAppointment(int id) => '/appointments/$id/cancel';
  static const doctorAgenda = '/doctors/me/appointments';
  static String appointmentStatus(int id) => '/appointments/$id/status';

  // ---- Sprint 3 : file d'attente ----
  static const queueCheckIn = '/queue/check-in';
  static const queueMe = '/queue/me';
  static const queueDoctor = '/queue/doctor';
  static const queueCallNext = '/queue/call-next';
  static String queueStart(int id) => '/queue/$id/start';
  static String queueFinish(int id) => '/queue/$id/finish';
  static const devices = '/devices';
  static const notifications = '/notifications/me';
  static const notificationsUnreadCount = '/notifications/me/unread-count';
  static const notificationsReadAll = '/notifications/read-all';
  static String notificationRead(int id) => '/notifications/$id/read';


  // ---- Sprint 4 : administration ----
  static const String adminStats = '/admin/stats';
  static const String adminUsers = '/admin/users';
  static const String adminDoctors = '/admin/doctors';
  static const adminReviews = '/admin/reviews';
  static String adminUser(int id) => '/admin/users/$id';
  static String adminDoctor(int id) => '/admin/doctors/$id';
  static String adminReview(int id) => '/admin/reviews/$id'; 

  static const doctorsNearby = '/doctors/nearby';
  static String appointmentReview(int id) => '/appointments/$id/review';
  static String doctorReviews(int id) => '/doctors/$id/reviews';
  static const myReviews = '/reviews/me';
  static const recommendations = '/recommendations';
  static const doctorMyLocation = '/doctors/me/location';

}
  

