import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/time_utils.dart';
import '../../models/appointment.dart';
import '../../models/queue_status.dart';
import '../../providers/appointment_provider.dart';
import '../../providers/queue_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/button_loader.dart';
import '../../widgets/hero_header.dart';
import '../../widgets/state_message.dart';
import '../../widgets/status_pill.dart';

class QueuePage extends StatefulWidget {
  const QueuePage({super.key});

  @override
  State<QueuePage> createState() => _QueuePageState();
}

class _QueuePageState extends State<QueuePage> {
  Timer? _timer;
  bool _isCheckingIn = false;

  @override
  void initState() {
    super.initState();
    context.read<QueueProvider>().refresh();

    final appointments = context.read<AppointmentProvider>();
    if (appointments.upcoming.isEmpty) appointments.load();

    _timer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (!mounted) return;
      context.read<QueueProvider>().refresh();
    });
  }

  @override
  void dispose() {
    _timer?.cancel(); // sans cette ligne, l'écran continuerait d'appeler l'API
    super.dispose();
  }

  // ---------- Actions ----------

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  String _checkInMessage(ApiException e) {
    final m = e.message.toLowerCase();
    if (m.contains('only on the day')) {
      return "Le check-in n'est possible que le jour du rendez-vous.";
    }
    if (m.contains('already checked in')) {
      return 'Vous êtes déjà dans la file.';
    }
    if (m.contains('not active')) {
      return "Ce rendez-vous n'est plus actif.";
    }
    return e.message;
  }

  Future<void> _checkIn(Appointment appointment) async {
    if (_isCheckingIn) return;
    final queue = context.read<QueueProvider>();
    setState(() => _isCheckingIn = true);

    try {
      await queue.checkIn(appointment.id);
      if (!mounted) return;
      _showMessage('Vous êtes dans la file');
    } on ApiException catch (e) {
      if (!mounted) return;
      _showMessage(_checkInMessage(e));
      if (e.message.toLowerCase().contains('already checked in')) {
        await queue.refresh();
      }
    } catch (_) {
      if (!mounted) return;
      _showMessage('Impossible de joindre le serveur');
    } finally {
      if (mounted) setState(() => _isCheckingIn = false);
    }
  }

  Appointment? _todayAppointment(AppointmentProvider appointments) {
    final now = DateTime.now();
    for (final a in appointments.upcoming) {
      final isToday =
          a.date.year == now.year &&
          a.date.month == now.month &&
          a.date.day == now.day;
      if (a.status == 'booked' && isToday) return a;
    }
    return null;
  }

  String _hm(DateTime t) {
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  // ---------- Écran ----------

  @override
  Widget build(BuildContext context) {
    final queue = context.watch<QueueProvider>();
    final appointments = context.watch<AppointmentProvider>();

    return Scaffold(
      body: Column(
        children: [
          const HeroHeader(
            title: "Ma file d'attente",
            subtitle: 'Suivez votre passage en temps réel',
            illustration: HeroIcon(icon: Icons.timelapse),
          ),
          Expanded(child: _buildBody(queue, appointments)),
        ],
      ),
    );
  }

  Widget _buildBody(QueueProvider queue, AppointmentProvider appointments) {
    if (queue.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final status = queue.status;

    if (status == null && queue.error != null) {
      return StateMessage.error(queue.error!, onRetry: queue.refresh);
    }

    return RefreshIndicator(
      onRefresh: queue.refresh,
      child: ContentList(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          status == null
              ? _buildEmpty(_todayAppointment(appointments))
              : _buildStatus(status, queue),
        ],
      ),
    );
  }

  Widget _buildEmpty(Appointment? today) {
    return AppCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 112,
              height: 112,
              decoration: const BoxDecoration(
                color: AppColors.primarySoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.hourglass_empty,
                size: 52,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            "Vous n'êtes dans aucune file aujourd'hui",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          if (today == null) ...[
            const SizedBox(height: 6),
            const Text(
              "Le check-in s'ouvre le jour de votre rendez-vous.",
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted),
            ),
          ] else ...[
            const SizedBox(height: 6),
            Text(
              "Rendez-vous aujourd'hui à ${hhmm(today.startTime)} "
              'avec ${today.doctor.name}',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.muted),
            ),
            const SizedBox(height: 22),
            FilledButton.icon(
              onPressed: _isCheckingIn ? null : () => _checkIn(today),
              icon: _isCheckingIn
                  ? const ButtonLoader()
                  : const Icon(Icons.how_to_reg_outlined),
              label: const Text('Je suis là'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatus(QueueStatus s, QueueProvider queue) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (s.status == 'called')
          _banner(
            Icons.notifications_active_outlined,
            "C'est bientôt à vous",
            'Présentez-vous au cabinet.',
            AppColors.primary,
          ),
        if (s.status == 'in_consultation')
          _banner(
            Icons.medical_services_outlined,
            'Vous êtes en consultation',
            'Bonne consultation !',
            AppColors.accent,
          ),
        if (s.status == 'waiting') _buildPositionCard(s),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.update, size: 16, color: AppColors.muted),
            const SizedBox(width: 6),
            Text(
              'Mis à jour à ${_hm(s.updatedAt)}',
              style: const TextStyle(color: AppColors.muted),
            ),
          ],
        ),
        if (queue.error != null) ...[
          const SizedBox(height: 6),
          Text(
            'Mise à jour impossible : ${queue.error}',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: AppColors.coral),
          ),
        ],
        const SizedBox(height: 16),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
          onPressed: queue.refresh,
          icon: const Icon(Icons.refresh),
          label: const Text('Rafraîchir'),
        ),
      ],
    );
  }

  Widget _banner(IconData icon, String title, String subtitle, Color color) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color, Color.lerp(color, Colors.white, 0.25)!],
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: color.withAlpha(60),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 30),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(color: Colors.white.withAlpha(220)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPositionCard(QueueStatus s) {
    final before = s.patientsBefore == 0
        ? 'Vous êtes le prochain'
        : '${s.patientsBefore} patient${s.patientsBefore > 1 ? 's' : ''} '
              'avant vous';
    final wait = waitText(s);

    return AppCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const StatusPill(status: 'waiting', label: 'En attente'),
          const SizedBox(height: 18),
          Container(
            width: 168,
            height: 168,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primarySoft,
              border: Border.all(
                color: AppColors.primary.withAlpha(50),
                width: 10,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Position',
                  style: TextStyle(fontSize: 13, color: AppColors.muted),
                ),
                FittedBox(
                  child: Text(
                    '${s.position}',
                    style: const TextStyle(
                      fontSize: 72,
                      height: 1.05,
                      fontWeight: FontWeight.w900,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(
            before,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          if (wait != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.timelapse, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      wait,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
