import 'package:go_router/go_router.dart';

import '../core/storage/token_storage.dart';
import '../screens/appointments/my_appointments_page.dart';
import '../screens/appointments/slot_picker_page.dart';
import '../screens/auth/login_page.dart';
import '../screens/auth/register_page.dart';
import '../screens/auth/splash_page.dart';
import '../screens/doctors/doctor_detail_page.dart';
import '../screens/doctors/doctor_profile_page.dart';
import '../screens/doctors/doctor_schedule_page.dart';
import '../screens/doctors/doctors_page.dart';
import '../screens/home/home_page.dart';
import '../screens/profile/profile_page.dart';
import 'app_routes.dart';
import '../screens/doctors/doctor_agenda_page.dart';
import '../screens/queue/queue_page.dart';
import '../screens/doctors/doctor_queue_page.dart';
import '../screens/notifications/notifications_page.dart';



import '../screens/admin/admin_doctors_page.dart';
import '../screens/admin/admin_users_page.dart';
import '../screens/admin/admin_stats_page.dart';
import '../screens/admin/admin_reviews_page.dart';

import '../screens/patient/nearby_map_page.dart';
import '../screens/patient/recommendations_page.dart';
import '../screens/doctors/cabinet_location_page.dart';
final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.splash,
  redirect: (context, state) async {
    if (state.matchedLocation == AppRoutes.splash) return null;

    final token = await TokenStorage().getToken();
    final isLoggedIn = token != null;
    const publicRoutes = [AppRoutes.login, AppRoutes.register];
    final isPublic = publicRoutes.contains(state.matchedLocation);

    if (!isLoggedIn && !isPublic) return AppRoutes.login;
    if (isLoggedIn && isPublic) return AppRoutes.home;
    return null;
  },
  routes: [
    GoRoute(
      path: AppRoutes.splash,
      builder: (context, state) => const SplashPage(),
    ),
    GoRoute(
      path: AppRoutes.login,
      builder: (context, state) => const LoginPage(),
    ),
    GoRoute(
      path: AppRoutes.home,
      builder: (context, state) => const HomePage(),
    ),
    GoRoute(
      path: AppRoutes.register,
      builder: (context, state) => const RegisterPage(),
    ),
    GoRoute(
      path: AppRoutes.profile,
      builder: (context, state) => const ProfilePage(),
    ),
    GoRoute(
      path: AppRoutes.nearbyMap, 
      builder: (_, _) => const NearbyMapPage()
    ),
    GoRoute(
      path: AppRoutes.doctors,
      builder: (context, state) => const DoctorsPage(),
    ),
    GoRoute(
      path: AppRoutes.doctorDetail,
      builder: (context, state) {
        final id = int.parse(state.pathParameters['id']!);
        return DoctorDetailPage(doctorId: id);
      },
    ),
    GoRoute(
      path: AppRoutes.doctorBook,
      builder: (context, state) {
        final id = int.parse(state.pathParameters['id']!);
        return SlotPickerPage(doctorId: id);
      },
    ),
    GoRoute(
      path: AppRoutes.doctorProfile,
      builder: (context, state) => const DoctorProfilePage(),
    ),
    GoRoute(
      path: AppRoutes.doctorSchedule,
      builder: (context, state) => const DoctorSchedulePage(),
    ),
    GoRoute(
        path: AppRoutes.adminUsers,
        builder: (context, state) => const AdminUsersPage(),
      ),
    GoRoute(
        path: AppRoutes.adminDoctors,
        builder: (context, state) => const AdminDoctorsPage(),
      ),
    GoRoute(
      path: AppRoutes.adminStats,
      builder: (_, _) => const AdminStatsPage(),
    ),
    GoRoute(
      path: AppRoutes.adminReviews,
      builder: (_, _) => const AdminReviewsPage(),
    ),
    GoRoute(
      path: AppRoutes.myAppointments,
      builder: (context, state) => const MyAppointmentsPage(),
    ),
    GoRoute(
      path: AppRoutes.doctorAgenda,
      builder: (context, state) => DoctorAgendaPage(),
    ),
    GoRoute(
      path: AppRoutes.queue,
      builder: (context, state) => const QueuePage(),
    ),
    GoRoute(
      path: AppRoutes.doctorQueue,
      builder: (context, state) => DoctorQueuePage(),
    ),
        GoRoute(
      path: AppRoutes.notifications,
      builder: (_, _) => const NotificationsPage(),
    ),
    GoRoute(
      path: AppRoutes.recommendations,
      builder: (_, _) => const RecommendationsPage(),
    ),
    GoRoute(
      path: AppRoutes.cabinetLocation,
      builder: (_, _) => const CabinetLocationPage(),
    ),
  ],
);