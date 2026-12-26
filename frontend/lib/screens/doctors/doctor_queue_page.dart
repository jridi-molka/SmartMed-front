import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/time_utils.dart';
import '../../models/queue_entry.dart';
import '../../services/queue_service.dart';
import '../../widgets/app_card.dart';
import '../../widgets/hero_header.dart';
import '../../widgets/state_message.dart';
import '../../widgets/status_pill.dart';
import '../../widgets/tunisian_motifs.dart';

class DoctorQueuePage extends StatefulWidget {
  final QueueService service;

  DoctorQueuePage({super.key, QueueService? service})
    : service = service ?? QueueService();

  @override
  State<DoctorQueuePage> createState() => _DoctorQueuePageState();
}

class _DoctorQueuePageState extends State<DoctorQueuePage> {
  Timer? _timer;
  List<QueueEntry> _entries = [];
  bool _isLoading = true;
  bool _isBusy = false;
  String? _error;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (!mounted) return;
      _load(silent: true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel(); // sans cette ligne, l'écran continuerait d'appeler l'API
    super.dispose();
  }

  // ---------- Données ----------

  Future<void> _load({bool silent = false}) async {
    final requestId = ++_requestId;
    if (!silent) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }
    try {
      final entries = await widget.service.getDoctorQueue();
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _entries = entries;
        _error = null;
      });
    } on ApiException catch (e) {
      if (!mounted || requestId != _requestId) return;
      setState(() => _error = e.message);
    } catch (_) {
      if (!mounted || requestId != _requestId) return;
      setState(() => _error = 'Impossible de joindre le serveur');
    } finally {
      if (mounted && requestId == _requestId) {
        setState(() => _isLoading = false);
      }
    }
  }

  // ---------- Actions ----------

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  /// Exécute une action du médecin, puis recharge la file.
  Future<void> _perform(Future<void> Function() action) async {
    if (_isBusy) return;
    setState(() => _isBusy = true);

    try {
      await action();
      if (!mounted) return;
      await _load(silent: true);
    } on ApiException catch (e) {
      if (!mounted) return;
      _showMessage(e.message);
      if (e.statusCode == 409 || e.statusCode == 404) {
        await _load(silent: true);
      }
    } catch (_) {
      if (!mounted) return;
      _showMessage('Impossible de joindre le serveur');
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _callNext() {
    return _perform(() async {
      final entry = await widget.service.callNext();
      if (!mounted) return;
      _showMessage(
        entry == null
            ? 'Personne en attente'
            : '${entry.patientName} est appelé(e)',
      );
    });
  }

  Future<void> _start(QueueEntry entry) {
    return _perform(() async {
      await widget.service.start(entry.id);
      if (!mounted) return;
      _showMessage('Consultation démarrée');
    });
  }

  Future<void> _finish(QueueEntry entry) {
    return _perform(() async {
      await widget.service.finish(entry.id);
      if (!mounted) return;
      _showMessage('Consultation terminée');
    });
  }

  // ---------- Affichage ----------

  String _statusLabel(String status) => switch (status) {
    'waiting' => 'En attente',
    'called' => 'Appelé',
    'in_consultation' => 'En consultation',
    'done' => 'Terminé',
    'skipped' => 'Ignoré',
    _ => status,
  };

  String _hm(DateTime t) {
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  @override
  Widget build(BuildContext context) {
    final waiting = _entries.where((e) => e.status == 'waiting').length;

    return Scaffold(
      body: Column(
        children: [
          HeroHeader(
            title: "Ma file d'attente",
            subtitle: _entries.isEmpty
                ? "Les patients du jour s'affichent ici"
                : '$waiting patient${waiting > 1 ? 's' : ''} en attente',
            illustration: const HeroIcon(icon: Icons.groups),
          ),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading && _entries.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null && _entries.isEmpty) {
      return StateMessage.error(_error!, onRetry: _load);
    }

    return RefreshIndicator(
      onRefresh: () => _load(silent: true),
      child: ContentList(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          FilledButton.icon(
            onPressed: _isBusy ? null : _callNext,
            icon: const Icon(Icons.campaign_outlined),
            label: const Text('Appeler le suivant'),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                'Mise à jour impossible : $_error',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: AppColors.coral),
              ),
            ),
          const SizedBox(height: 20),
          if (_entries.isEmpty)
            const StateMessage(
              icon: Icons.groups_outlined,
              title: "Aucun patient dans la file aujourd'hui",
              subtitle: 'Les patients apparaissent ici après leur check-in.',
            )
          else
            for (final entry in _entries) ...[
              _buildEntry(entry),
              const SizedBox(height: 16),
            ],
        ],
      ),
    );
  }

  Widget _buildEntry(QueueEntry entry) {
    Widget? action;
    if (entry.status == 'called') {
      action = FilledButton(
        onPressed: _isBusy ? null : () => _start(entry),
        child: const Text('Démarrer'),
      );
    } else if (entry.status == 'in_consultation') {
      action = FilledButton(
        style: FilledButton.styleFrom(backgroundColor: AppColors.accent),
        onPressed: _isBusy ? null : () => _finish(entry),
        child: const Text('Terminer'),
      );
    }

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 68,
                padding: const EdgeInsets.fromLTRB(0, 20, 0, 12),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: archRadius(68),
                ),
                child: Text(
                  hhmm(entry.appointmentTime),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.patientName,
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
                      'Arrivé à ${_hm(entry.checkedInAt)}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.muted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    StatusPill(
                      status: entry.status,
                      label: _statusLabel(entry.status),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (action != null) ...[
            const SizedBox(height: 12),
            const StudDivider(),
            const SizedBox(height: 12),
            action,
          ],
        ],
      ),
    );
  }
}
