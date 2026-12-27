import 'dart:async';

import 'package:flutter/material.dart';
import '../../services/push_service.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/time_utils.dart';
import '../../models/appointment.dart';
import '../../models/user.dart';
import '../../providers/appointment_provider.dart';
import '../../providers/doctor_provider.dart';
import '../../providers/notification_provider.dart';
import '../../providers/queue_provider.dart';
import '../../providers/user_provider.dart';
import '../../routes/app_routes.dart';
import '../../services/auth_service.dart';
import '../../services/location_service.dart';
import '../../widgets/app_card.dart';
import '../../widgets/find_doctor_button.dart';
import '../../widgets/hero_header.dart';
import '../../widgets/home_action_card.dart';
import '../../widgets/state_message.dart';
import '../../widgets/tunisian_motifs.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _authService = AuthService();

  static const _weekdays = [
    'Lun.',
    'Mar.',
    'Mer.',
    'Jeu.',
    'Ven.',
    'Sam.',
    'Dim.',
  ];
  static const _months = [
    'janv.',
    'févr.',
    'mars',
    'avr.',
    'mai',
    'juin',
    'juil.',
    'août',
    'sept.',
    'oct.',
    'nov.',
    'déc.',
  ];

  /// Couleurs (fond, icône) des tuiles de spécialités, utilisées à tour de rôle.
  static const _tileColors = [
    (AppColors.primarySoft, AppColors.primary),
    (AppColors.accentSoft, AppColors.accent),
    (AppColors.amberSoft, AppColors.amber),
    (AppColors.coralSoft, AppColors.coral),
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final userProvider = context.read<UserProvider>();
    final appointmentProvider = context.read<AppointmentProvider>();
    final doctorProvider = context.read<DoctorProvider>();

    await userProvider.loadUser();
    if (!mounted) return;
    if (userProvider.user != null) {
      final notifications = context.read<NotificationProvider>();
      notifications.startPolling();
      final messenger = ScaffoldMessenger.of(context);
      unawaited(PushService.instance.start(userProvider.user!.id, () {
        unawaited(notifications.refreshCount());
        if (messenger.mounted) {
          messenger.showSnackBar(const SnackBar(
            content: Text('Nouvelle notification SmartMed'),
          ));
        }
      }));
    }

    if (userProvider.user?.role == 'patient') {
      appointmentProvider.load();
      doctorProvider.loadSpecialties();
    }
  }

  Future<void> _logout() async {
    final userProvider = context.read<UserProvider>();
    final appointmentProvider = context.read<AppointmentProvider>();
    final doctorProvider = context.read<DoctorProvider>();
    final queueProvider = context.read<QueueProvider>();
    final notificationProvider = context.read<NotificationProvider>();

    try {
      await PushService.instance.stop();
      await _authService.logout();
    } catch (_) {
      // Le service supprime déjà le token local dans tous les cas.
    }
    userProvider.clear();
    appointmentProvider.clear();
    doctorProvider.clear();
    queueProvider.clear();
    notificationProvider.clear();
    LocationService.clearCache();
    if (!mounted) return;
    context.go(AppRoutes.login);
  }

  void _openSpecialty(String specialty) {
    context.read<DoctorProvider>().setSpecialty(specialty);
    context.push(AppRoutes.doctors);
  }

  // ---------- Écran ----------

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<UserProvider>();
    final user = provider.user;

    return Scaffold(
      body: Column(
        children: [
          _buildHero(user),
          Expanded(child: _buildContent(provider)),
        ],
      ),
    );
  }

  Widget _buildContent(UserProvider provider) {
    if (provider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final error = provider.error;
    if (error != null) {
      return StateMessage.error(error, onRetry: _loadData);
    }

    final user = provider.user;
    if (user == null) return const SizedBox.shrink();

    return ContentList(
      children: [
        if (user.role == 'patient') ..._buildPatientSections(),
        if (user.role == 'doctor') ..._buildDoctorSections(),
        if (user.role == 'admin') ..._buildAdminSections(),
      ],
    );
  }

  // ---------- Hero ----------

  Widget _buildHero(User? user) {
    final firstName = (user?.name ?? '').trim().split(' ').first;
    final isPatient = user?.role == 'patient';
    final tagline = switch (user?.role) {
      'doctor' => 'Gérez votre agenda et votre file de patients.',
      'admin' => 'Gérez les comptes et les médecins.',
      _ => "Comment vous sentez-vous aujourd'hui ?",
    };

    return HeroHeader(
      showBack: false,
      leading: const Text(
        'SmartMed',
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
      trailing: user == null
          ? null
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [_buildNotificationBell(), _buildAccountMenu(user)],
            ),
      greeting: 'عسلامة',
      title: firstName.isEmpty ? 'Aslema' : 'Aslema, $firstName',
      subtitle: tagline,
      illustration: const TunisianDoor(width: 76),
      bottom: isPatient
          ? FindDoctorButton(onTap: () => context.push(AppRoutes.doctors))
          : null,
    );
  }

  Widget _buildNotificationBell() {
    return Consumer<NotificationProvider>(
      builder: (context, p, _) => IconButton(
        tooltip: 'Notifications',
        onPressed: () => context.push(AppRoutes.notifications),
        icon: Badge(
          isLabelVisible: p.unreadCount > 0,
          label: Text(p.unreadCount > 99 ? '99+' : '${p.unreadCount}'),
          child: const Icon(Icons.notifications_outlined, color: Colors.white),
        ),
      ),
    );
  }

  Widget _buildAccountMenu(User user) {
    final initial = user.name.isEmpty ? '?' : user.name[0].toUpperCase();

    return PopupMenuButton<String>(
      tooltip: 'Mon compte',
      offset: const Offset(0, 52),
      onSelected: (value) {
        if (value == 'profile') context.push(AppRoutes.profile);
        if (value == 'logout') _logout();
      },
      itemBuilder: (_) => const <PopupMenuEntry<String>>[
        PopupMenuItem(
          value: 'profile',
          child: Row(
            children: [
              Icon(Icons.person_outline, size: 20, color: AppColors.primary),
              SizedBox(width: 12),
              Text('Mon profil'),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'logout',
          child: Row(
            children: [
              Icon(Icons.logout, size: 20, color: AppColors.coral),
              SizedBox(width: 12),
              Text('Se déconnecter'),
            ],
          ),
        ),
      ],
      child: Container(
        width: 44,
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white.withAlpha(90), width: 3),
        ),
        child: Text(
          initial,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.primary,
          ),
        ),
      ),
    );
  }

  // ---------- Patient ----------

  List<Widget> _buildPatientSections() {
    final appointments = context.watch<AppointmentProvider>();
    final specialties = context.watch<DoctorProvider>().specialties;
    final now = DateTime.now();
    final hasAppointmentToday = [...appointments.upcoming, ...appointments.past]
        .any(
          (a) =>
              a.status == 'booked' &&
              a.date.year == now.year &&
              a.date.month == now.month &&
              a.date.day == now.day,
        );
    final next = appointments.upcoming.isEmpty
        ? null
        : appointments.upcoming.first;

    return [
      const SectionTitle('Prochain rendez-vous'),
      next == null ? _buildNoAppointment() : _buildTicket(next),
      if (specialties.isNotEmpty) ...[
        const SizedBox(height: 28),
        const SectionTitle('Spécialités'),
        SizedBox(
          height: 112,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            itemCount: specialties.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, i) => _buildSpecialtyTile(
              specialties[i],
              _tileColors[i % _tileColors.length],
            ),
          ),
        ),
      ],
      const SizedBox(height: 28),
      const SectionTitle('Accès rapide'),
      HomeActionCard(
        icon: Icons.event_note_outlined,
        title: 'Mes rendez-vous',
        subtitle: 'Consulter ou annuler mes rendez-vous',
        onTap: () => context.push(AppRoutes.myAppointments),
      ),
      const SizedBox(height: 16),
      HomeActionCard(
        icon: Icons.map_outlined,
        title: 'Médecins à proximité',
        subtitle: 'Voir les médecins autour de moi sur la carte',
        color: AppColors.amber,
        background: AppColors.amberSoft,
        onTap: () => context.push(AppRoutes.nearbyMap),
      ),
      const SizedBox(height: 16),
      HomeActionCard(
        icon: Icons.auto_awesome,
        title: 'Recommandés pour vous',
        subtitle: 'Les meilleurs médecins selon vos critères',
        color: AppColors.coral,
        background: AppColors.coralSoft,
        onTap: () => context.push(AppRoutes.recommendations),
      ),
      if (hasAppointmentToday) ...[
        const SizedBox(height: 16),
        HomeActionCard(
          icon: Icons.timelapse,
          title: 'Suivre ma file',
          subtitle: 'Position et attente estimée',
          color: AppColors.accent,
          background: AppColors.accentSoft,
          onTap: () => context.push(AppRoutes.queue),
        ),
      ],
    ];
  }

  Widget _buildTicket(Appointment next) {
    final d = next.date;
    final dateText =
        '${_weekdays[d.weekday - 1]} ${d.day} ${_months[d.month - 1]}';

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        boxShadow: AppCard.shadow,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: ColoredBox(
          color: Colors.white,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
                child: Row(
                  children: [
                    const AvatarCircle(icon: Icons.person, size: 54),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            next.doctor.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            next.doctor.specialty,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: AppColors.muted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              _buildTicketDivider(),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _ticketInfo(
                            Icons.event_outlined,
                            'Date',
                            dateText,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _ticketInfo(
                            Icons.schedule,
                            'Heure',
                            hhmm(next.startTime),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => context.push(AppRoutes.myAppointments),
                      child: const Text('Voir mes rendez-vous'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Ligne de clous avec deux encoches, façon ticket.
  Widget _buildTicketDivider() {
    return SizedBox(
      height: 22,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          const Positioned.fill(
            left: 22,
            right: 22,
            child: Center(child: StudDivider()),
          ),
          Positioned(left: -11, top: 0, child: _notch()),
          Positioned(right: -11, top: 0, child: _notch()),
        ],
      ),
    );
  }

  Widget _notch() {
    return Container(
      width: 22,
      height: 22,
      decoration: const BoxDecoration(
        color: AppColors.background,
        shape: BoxShape.circle,
      ),
    );
  }

  Widget _ticketInfo(IconData icon, String label, String value) {
    return Row(
      children: [
        AvatarCircle(icon: icon, size: 38),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(fontSize: 12, color: AppColors.muted),
              ),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildNoAppointment() {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              AvatarCircle(icon: Icons.event_available_outlined, size: 54),
              SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Aucun rendez-vous à venir',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Réservez en quelques secondes avec un médecin.',
                      style: TextStyle(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () => context.push(AppRoutes.doctors),
            child: const Text('Prendre rendez-vous'),
          ),
        ],
      ),
    );
  }

  Widget _buildSpecialtyTile(String specialty, (Color, Color) colors) {
    final (background, foreground) = colors;

    return SizedBox(
      width: 96,
      child: AppCard(
        padding: const EdgeInsets.all(10),
        onTap: () => _openSpecialty(specialty),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: background,
                borderRadius: archRadius(46),
              ),
              child: Icon(_specialtyIcon(specialty), color: foreground),
            ),
            const SizedBox(height: 8),
            Text(
              specialty,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _specialtyIcon(String specialty) {
    final s = specialty.toLowerCase();
    if (s.contains('cardio')) return Icons.favorite_outline;
    if (s.contains('dermato')) return Icons.face_retouching_natural;
    if (s.contains('pédiat') || s.contains('pediat')) return Icons.child_care;
    if (s.contains('dent')) return Icons.mood;
    if (s.contains('ophtal')) return Icons.visibility_outlined;
    if (s.contains('gynéco') || s.contains('gyneco')) {
      return Icons.pregnant_woman;
    }
    if (s.contains('neuro')) return Icons.psychology_outlined;
    if (s.contains('généra') || s.contains('genera')) {
      return Icons.local_hospital_outlined;
    }
    return Icons.medical_services_outlined;
  }

  List<Widget> _buildAdminSections() {
    return [
      const SectionTitle('Administration'),
      _tileRow(
        _doctorTile(
          Icons.people_outline,
          'Utilisateurs',
          'Comptes et accès',
          AppColors.primarySoft,
          AppColors.primary,
          AppRoutes.adminUsers,
        ),
        _doctorTile(
          Icons.verified_outlined,
          'Médecins',
          'Validation des profils',
          AppColors.accentSoft,
          AppColors.accent,
          AppRoutes.adminDoctors,
        ),
      ),
      const SizedBox(height: 16),
      _tileRow(
        _doctorTile(
          Icons.rate_review_outlined,
          'Avis',
          'Modération',
          AppColors.primarySoft,
          AppColors.primary,
          AppRoutes.adminReviews,
        ),
        _doctorTile(
          Icons.insights_outlined,
          'Statistiques',
          'Activité et attente',
          AppColors.accentSoft,
          AppColors.accent,
          AppRoutes.adminStats,
        ),
      ),
    ];
  }

  // ---------- Médecin ----------

  List<Widget> _buildDoctorSections() {
    return [
      const SectionTitle('Espace médecin'),
      // Ligne 1 : Agenda + File d'attente
      _tileRow(
        _doctorTile(
          Icons.calendar_month_outlined,
          'Agenda',
          'Rendez-vous du jour',
          AppColors.primarySoft,
          AppColors.primary,
          AppRoutes.doctorAgenda,
        ),
        _doctorTile(
          Icons.groups_outlined,
          "File d'attente",
          'Appeler les patients',
          AppColors.accentSoft,
          AppColors.accent,
          AppRoutes.doctorQueue,
        ),
      ),
      const SizedBox(height: 16),
      // Ligne 2 : Profil pro + Horaires
      _tileRow(
        _doctorTile(
          Icons.badge_outlined,
          'Profil pro',
          'Spécialité, cabinet',
          AppColors.amberSoft,
          AppColors.amber,
          AppRoutes.doctorProfile,
        ),
        _doctorTile(
          Icons.schedule,
          'Horaires',
          'Plages de consultation',
          AppColors.coralSoft,
          AppColors.coral,
          AppRoutes.doctorSchedule,
        ),
      ),
      const SizedBox(height: 16),
      // En dessous, sur toute la largeur : Position du cabinet
      HomeActionCard(
        icon: Icons.location_on_outlined,
        title: 'Position du cabinet',
        subtitle: 'Placer mon cabinet sur la carte',
        onTap: () => context.push(AppRoutes.cabinetLocation),
      ),
    ];
  }

  Widget _tileRow(Widget left, Widget right) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: left),
          const SizedBox(width: 16),
          Expanded(child: right),
        ],
      ),
    );
  }

  Widget _doctorTile(
    IconData icon,
    String title,
    String subtitle,
    Color background,
    Color foreground,
    String route,
  ) {
    return AppCard(
      onTap: () => context.push(route),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AvatarCircle(icon: icon, color: foreground, background: background),
          const SizedBox(height: 14),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}
