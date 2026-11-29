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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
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
      final isToday = a.date.year == now.year &&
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
      appBar: AppBar(title: const Text("Ma file d'attente")),
      body: _buildBody(queue, appointments),
    );
  }

  Widget _buildBody(QueueProvider queue, AppointmentProvider appointments) {
    if (queue.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final status = queue.status;

    if (status == null && queue.error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(queue.error!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: queue.refresh,
                child: const Text('Réessayer'),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: queue.refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: [
          Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: status == null
                  ? _buildEmpty(_todayAppointment(appointments))
                  : _buildStatus(status, queue),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty(Appointment? today) {
    return Column(
      children: [
        const SizedBox(height: 48),
        Icon(Icons.hourglass_empty, size: 56, color: Colors.grey.shade400),
        const SizedBox(height: 16),
        const Text(
          "Vous n'êtes dans aucune file aujourd'hui",
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.muted,
          ),
        ),
        if (today != null) ...[
          const SizedBox(height: 8),
          Text(
            "Rendez-vous aujourd'hui à ${hhmm(today.startTime)} "
            'avec ${today.doctor.name}',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _isCheckingIn ? null : () => _checkIn(today),
            child: _isCheckingIn
                ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Je suis là'),
          ),
        ],
      ],
    );
  }

  Widget _buildStatus(QueueStatus s, QueueProvider queue) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (s.status == 'called')
          _banner(
            Icons.notifications_active_outlined,
            "C'est bientôt à vous, présentez-vous",
            AppColors.teal,
          ),
        if (s.status == 'in_consultation')
          _banner(
            Icons.medical_services_outlined,
            'Vous êtes en consultation',
            AppColors.tealDark,
          ),
        if (s.status == 'waiting') _buildPositionCard(s),
        const SizedBox(height: 16),
        Text(
          'Mis à jour à ${_hm(s.updatedAt)}',
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.muted),
        ),
        if (queue.error != null) ...[
          const SizedBox(height: 6),
          Text(
            'Mise à jour impossible : ${queue.error}',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: Colors.red.shade400),
          ),
        ],
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: queue.refresh,
          icon: const Icon(Icons.refresh),
          label: const Text('Rafraîchir'),
        ),
      ],
    );
  }

  Widget _banner(IconData icon, String text, Color color) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.white, size: 32),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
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

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          const Text(
            'Votre position',
            style: TextStyle(color: AppColors.muted),
          ),
          Text(
            '${s.position}',
            style: const TextStyle(
              fontSize: 72,
              fontWeight: FontWeight.w800,
              color: AppColors.tealDark,
            ),
          ),
          Text(
            before,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
          if (wait != null) ...[
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.timelapse, color: AppColors.teal),
                const SizedBox(width: 8),
                Flexible(child: Text(wait)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}