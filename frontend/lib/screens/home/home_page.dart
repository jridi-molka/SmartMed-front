import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/time_utils.dart';
import '../../providers/appointment_provider.dart';
import '../../providers/user_provider.dart';
import '../../routes/app_routes.dart';
import '../../services/auth_service.dart';
import '../../widgets/find_doctor_button.dart';
import '../../widgets/home_action_card.dart';
import '../../widgets/step_tile.dart';
import '../../providers/queue_provider.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _authService = AuthService();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final userProvider = context.read<UserProvider>();
    final appointmentProvider = context.read<AppointmentProvider>();

    await userProvider.loadUser();
    if (!mounted) return;

    if (userProvider.user?.role == 'patient') {
      appointmentProvider.load();
    }
  }

  Future<void> _logout() async {
    final userProvider = context.read<UserProvider>();
    final appointmentProvider = context.read<AppointmentProvider>();
    try {
      await _authService.logout();
    } catch (_) {
      // Le service supprime déjà le token local dans tous les cas.
    }
    userProvider.clear();
    appointmentProvider.clear();
    if (!mounted) return;
    context.go(AppRoutes.login);
    final queueProvider = context.read<QueueProvider>();
    queueProvider.clear();
  }

  // ---------- Contenu ----------

  Widget _buildContent(UserProvider provider) {
    if (provider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final error = provider.error;
    if (error != null) {
      return Center(child: Text(error));
    }

    final user = provider.user;
    if (user == null) return const SizedBox.shrink();

    final isDoctor = user.role == 'doctor';

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            _buildHero(user.name, user.role),
            const SizedBox(height: 24),
            if (user.role == 'patient') ..._buildPatientSections(),
            if (isDoctor) ..._buildDoctorSections(),
          ],
        ),
      ),
    );
    
  }

  List<Widget> _buildPatientSections() {
    final appointments = context.watch<AppointmentProvider>();
    final now = DateTime.now();
    final hasAppointmentToday = appointments.upcoming.any((a) =>
        a.status == 'booked' &&
        a.date.year == now.year &&
        a.date.month == now.month &&
        a.date.day == now.day);

    return [
      FindDoctorButton(onTap: () => context.push(AppRoutes.doctors)),
      if (hasAppointmentToday) ...[
        const SizedBox(height: 12),
        HomeActionCard(
          icon: Icons.timelapse,
          title: 'Suivre ma file',
          subtitle: 'Position et attente estimée',
          onTap: () => context.push(AppRoutes.queue),
        ),
      ],
      const SizedBox(height: 28),
      _sectionTitle('Prochain rendez-vous'),
      _buildNextAppointmentCard(appointments),
      const SizedBox(height: 12),
      HomeActionCard(
        icon: Icons.event_note_outlined,
        title: 'Mes rendez-vous',
        subtitle: 'Consulter ou annuler mes rendez-vous',
        onTap: () => context.push(AppRoutes.myAppointments),
      ),
      const SizedBox(height: 28),
      _sectionTitle('Comment ça marche'),
      const IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: StepTile(
                icon: Icons.search,
                title: 'Trouvez',
                subtitle: 'le bon médecin',
              ),
            ),
            SizedBox(width: 10),
            Expanded(
              child: StepTile(
                icon: Icons.event_available_outlined,
                title: 'Réservez',
                subtitle: 'un créneau libre',
              ),
            ),
            SizedBox(width: 10),
            Expanded(
              child: StepTile(
                icon: Icons.timelapse,
                title: 'Suivez',
                subtitle: 'votre file en direct',
              ),
            ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _buildDoctorSections() {
    return [
      _sectionTitle('Espace médecin'),
      HomeActionCard(
        icon: Icons.badge_outlined,
        title: 'Mon profil professionnel',
        subtitle: 'Spécialité, adresse, durée de consultation',
        onTap: () => context.push(AppRoutes.doctorProfile),
      ),
      const SizedBox(height: 12),
      HomeActionCard(
        icon: Icons.schedule,
        title: 'Mes horaires',
        subtitle: 'Définissez vos plages de consultation',
        onTap: () => context.push(AppRoutes.doctorSchedule),
      ),
      const SizedBox(height: 12),
      HomeActionCard(
        icon: Icons.calendar_month_outlined,
        title: 'Mon agenda',
        subtitle: 'Rendez-vous du jour et statuts',
        onTap: () => context.push(AppRoutes.doctorAgenda),
      ),
      const SizedBox(height: 12),
      HomeActionCard(
        icon: Icons.groups_outlined,
        title: "Ma file d'attente",
        subtitle: 'Appeler, démarrer et terminer les consultations',
        onTap: () => context.push(AppRoutes.doctorQueue),
      ),
    ];
  }

  // ---------- Morceaux de dessin ----------

  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
        ),
      ),
    );
  }

  Widget _buildHero(String name, String role) {
    final greeting = DateTime.now().hour >= 18 ? 'Bonsoir' : 'Bonjour';
    final isDoctor = role == 'doctor';
    final tagline = isDoctor
        ? 'Gérez votre agenda et votre file de patients.'
        : 'Réservez, suivez votre file, évitez l\'attente.';
    const labels = {
      'patient': 'Patient',
      'doctor': 'Médecin',
      'admin': 'Administrateur',
    };

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.tealDark, AppColors.tealLight],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.teal.withAlpha(70),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            Positioned(right: -30, top: -30, child: _circle(150, 28)),
            Positioned(right: 50, bottom: -60, child: _circle(120, 20)),
            Positioned(
              right: 22,
              top: 22,
              child: Icon(
                Icons.health_and_safety_outlined,
                size: 56,
                color: Colors.white.withAlpha(90),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 22, 90, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    greeting,
                    style: TextStyle(
                      fontSize: 15,
                      color: Colors.white.withAlpha(220),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(45),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      labels[role] ?? role,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    tagline,
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.white.withAlpha(220),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _circle(double size, int alpha) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withAlpha(alpha),
      ),
    );
  }

  Widget _buildNextAppointmentCard(AppointmentProvider appointments) {
    final next =
        appointments.upcoming.isEmpty ? null : appointments.upcoming.first;

    final title = next == null
        ? 'Aucun rendez-vous à venir'
        : next.doctor.name;
    final subtitle = next == null
        ? 'Réservez en quelques secondes avec un médecin.'
        : '${next.date.day}/${next.date.month}/${next.date.year} '
            'à ${hhmm(next.startTime)} · ${next.doctor.specialty}';

    return GestureDetector(
      onTap: next == null ? null : () => context.push(AppRoutes.myAppointments),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: AppColors.mint,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(
                Icons.event_available_outlined,
                color: AppColors.teal,
                size: 26,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(color: AppColors.muted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(UserProvider provider) {
    final name = provider.user?.name ?? '';
    final initial = name.isEmpty ? '?' : name[0].toUpperCase();

    return AppBar(
      centerTitle: false,
      titleSpacing: 20,
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.tealDark, AppColors.tealLight],
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.health_and_safety,
                color: Colors.white, size: 20),
          ),
          const SizedBox(width: 10),
          const Text(
            'SmartMed',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: AppColors.tealDark,
            ),
          ),
        ],
      ),
      actions: [
        PopupMenuButton<String>(
          tooltip: 'Mon compte',
          offset: const Offset(0, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          onSelected: (value) {
            if (value == 'profile') context.push(AppRoutes.profile);
            if (value == 'logout') _logout();
          },
          itemBuilder: (_) => const <PopupMenuEntry<String>>[
            PopupMenuItem(
              value: 'profile',
              child: Row(
                children: [
                  Icon(Icons.person_outline, size: 20),
                  SizedBox(width: 12),
                  Text('Mon profil'),
                ],
              ),
            ),
            PopupMenuItem(
              value: 'logout',
              child: Row(
                children: [
                  Icon(Icons.logout, size: 20),
                  SizedBox(width: 12),
                  Text('Se déconnecter'),
                ],
              ),
            ),
          ],
          child: Padding(
            padding: const EdgeInsets.only(right: 20),
            child: CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.teal,
              child: Text(
                initial,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<UserProvider>();

    return Scaffold(
      appBar: _buildAppBar(provider),
      body: _buildContent(provider),
    );
  }
}