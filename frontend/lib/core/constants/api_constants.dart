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
}