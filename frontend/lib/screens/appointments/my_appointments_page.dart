import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/time_utils.dart';
import '../../models/appointment.dart';
import '../../providers/appointment_provider.dart';
import '../../services/review_service.dart'; // Sprint 4
import '../../widgets/app_card.dart';
import '../../widgets/appointment_card.dart';
import '../../widgets/hero_header.dart';
import '../../widgets/review_dialog.dart'; // Sprint 4
import '../../widgets/state_message.dart';

class MyAppointmentsPage extends StatefulWidget {
  const MyAppointmentsPage({super.key});

  @override
  State<MyAppointmentsPage> createState() => _MyAppointmentsPageState();
}

class _MyAppointmentsPageState extends State<MyAppointmentsPage> {
  bool _isCancelling = false;

  // Sprint 4 : service des avis + mémoire des rendez-vous déjà notés
  final _reviewService = ReviewService();
  Set<int> _reviewedIds = {};

  @override
  void initState() {
    super.initState();
    context.read<AppointmentProvider>().load();
    _loadReviewed(); // Sprint 4
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  // ---------- Sprint 4 : avis ----------

  /// Demande au serveur les avis du patient et garde les numéros de rendez-vous.
  Future<void> _loadReviewed() async {
    try {
      final mine = await _reviewService.mine();
      if (!mounted) return;
      setState(() => _reviewedIds = mine.map((r) => r.appointmentId).toSet());
    } catch (_) {
      // Pas grave : au pire le bouton s'affiche et le serveur répondra « déjà noté ».
    }
  }

  /// Ouvre la fenêtre « Noter » ; si l'avis est publié, cache le bouton.
  Future<void> _openReview(Appointment a) async {
    final published = await showDialog<bool>(
      context: context,
      builder: (_) => ReviewDialog(appointment: a),
    );
    if (published == true && mounted) {
      setState(() => _reviewedIds.add(a.id));
      _showMessage('Merci pour votre avis !');
    }
  }

  // ---------- Annulation ----------

  String _cancelMessage(ApiException e) {
    if (e.statusCode == 409 && e.message.toLowerCase().contains('too late')) {
      return 'Annulation impossible : il reste moins de 2 h avant le rendez-vous.';
    }
    return e.message;
  }

  Future<void> _confirmCancel(Appointment a) async {
    if (_isCancelling) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        icon: const Center(
          child: AvatarCircle(
            icon: Icons.event_busy_outlined,
            size: 64,
            color: AppColors.coral,
            background: AppColors.coralSoft,
          ),
        ),
        title: const Text(
          'Annuler le rendez-vous ?',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
          ),
        ),
        content: Text(
          '${a.doctor.name}\n'
          '${a.date.day}/${a.date.month}/${a.date.year} à ${hhmm(a.startTime)}',
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.muted, height: 1.5),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Non, garder'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 44),
              padding: const EdgeInsets.symmetric(horizontal: 22),
              backgroundColor: AppColors.coral,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Oui, annuler'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    await _cancel(a);
  }

  Future<void> _cancel(Appointment a) async {
    final provider = context.read<AppointmentProvider>();
    setState(() => _isCancelling = true);

    try {
      await provider.cancel(a.id);
      if (!mounted) return;
      _showMessage('Rendez-vous annulé');
    } on ApiException catch (e) {
      if (!mounted) return;
      _showMessage(_cancelMessage(e));
    } catch (_) {
      if (!mounted) return;
      _showMessage('Impossible de joindre le serveur');
    } finally {
      if (mounted) setState(() => _isCancelling = false);
    }
  }

  // ---------- Écran ----------

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppointmentProvider>();

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        body: Column(
          children: [
            HeroHeader(
              title: 'Mes rendez-vous',
              subtitle: 'Retrouvez vos consultations passées et à venir',
              illustration: const HeroIcon(icon: Icons.event_note),
              bottom: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(40),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: TabBar(
                  indicatorSize: TabBarIndicatorSize.tab,
                  dividerColor: Colors.transparent,
                  indicator: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  labelColor: AppColors.primary,
                  unselectedLabelColor: Colors.white,
                  labelStyle: const TextStyle(
                    fontFamily: 'Alexandria',
                    fontWeight: FontWeight.w800,
                  ),
                  tabs: const [
                    Tab(text: 'À venir', height: 42),
                    Tab(text: 'Passés', height: 42),
                  ],
                ),
              ),
            ),
            Expanded(child: _buildBody(provider)),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(AppointmentProvider provider) {
    if (provider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final error = provider.error;
    if (error != null) {
      return StateMessage.error(error, onRetry: provider.load);
    }

    return TabBarView(
      children: [
        _buildList(
          provider.upcoming,
          canCancel: true,
          emptyText: 'Aucun rendez-vous à venir',
        ),
        _buildList(
          provider.past,
          canCancel: false,
          emptyText: 'Aucun rendez-vous passé',
        ),
      ],
    );
  }

  Widget _buildList(
    List<Appointment> items, {
    required bool canCancel,
    required String emptyText,
  }) {
    if (items.isEmpty) {
      return StateMessage(icon: Icons.event_note_outlined, title: emptyText);
    }

    return MaxWidth(
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 16),
        itemBuilder: (context, i) {
          final a = items[i];
          final cancellable =
              canCancel && a.status == 'booked' && !_isCancelling;

          // Sprint 4 : onglet Passés + consultation terminée + pas encore notée
          final canReview = !canCancel &&
              a.status == 'completed' &&
              !_reviewedIds.contains(a.id);

          final card = AppointmentCard(
            appointment: a,
            onCancel: cancellable ? () => _confirmCancel(a) : null,
          );
          if (!canReview) return card;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              card,
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => _openReview(a),
                icon: const Icon(Icons.star_outline_rounded,
                    color: AppColors.amber),
                label: const Text('Noter cette consultation'),
              ),
            ],
          );
        },
      ),
    );
  }
}