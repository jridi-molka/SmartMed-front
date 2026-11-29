import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_exception.dart';
import '../../core/utils/time_utils.dart';
import '../../models/appointment.dart';
import '../../providers/appointment_provider.dart';
import '../../widgets/appointment_card.dart';

class MyAppointmentsPage extends StatefulWidget {
  const MyAppointmentsPage({super.key});

  @override
  State<MyAppointmentsPage> createState() => _MyAppointmentsPageState();
}

class _MyAppointmentsPageState extends State<MyAppointmentsPage> {
  bool _isCancelling = false;

  @override
  void initState() {
    super.initState();
    context.read<AppointmentProvider>().load();
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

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
        title: const Text('Annuler le rendez-vous ?'),
        content: Text(
          '${a.doctor.name}\n'
          '${a.date.day}/${a.date.month}/${a.date.year} à ${hhmm(a.startTime)}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Non, garder'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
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

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppointmentProvider>();

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Mes rendez-vous'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'À venir'),
              Tab(text: 'Passés'),
            ],
          ),
        ),
        body: _buildBody(provider),
      ),
    );
  }

  Widget _buildBody(AppointmentProvider provider) {
    if (provider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final error = provider.error;
    if (error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(error, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: provider.load,
                child: const Text('Réessayer'),
              ),
            ],
          ),
        ),
      );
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
      return Center(
        child: Text(emptyText, style: const TextStyle(fontSize: 16)),
      );
    }

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: ListView.separated(
          padding: const EdgeInsets.all(20),
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, i) {
            final a = items[i];
            final cancellable =
                canCancel && a.status == 'booked' && !_isCancelling;
            return AppointmentCard(
              appointment: a,
              onCancel: cancellable ? () => _confirmCancel(a) : null,
            );
          },
        ),
      ),
    );
  }
}