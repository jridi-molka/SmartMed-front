import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/time_utils.dart';
import '../../models/queue_entry.dart';
import '../../services/queue_service.dart';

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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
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

  Color _statusColor(String status) => switch (status) {
        'waiting' => AppColors.muted,
        'called' => Colors.orange.shade700,
        'in_consultation' => AppColors.teal,
        'done' => Colors.green.shade600,
        _ => Colors.red.shade400,
      };

  String _hm(DateTime t) {
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Ma file d'attente")),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading && _entries.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null && _entries.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _load,
                child: const Text('Réessayer'),
              ),
            ],
          ),
        ),
      );
    }

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
              child: FilledButton.icon(
                onPressed: _isBusy ? null : _callNext,
                icon: const Icon(Icons.campaign_outlined),
                label: const Text('Appeler le suivant'),
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'Mise à jour impossible : $_error',
                  style: TextStyle(fontSize: 12, color: Colors.red.shade400),
                ),
              ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => _load(silent: true),
                child: _entries.isEmpty ? _buildEmpty() : _buildList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: const [
        SizedBox(height: 80),
        Center(
          child: Text(
            "Aucun patient dans la file aujourd'hui",
            style: TextStyle(fontSize: 16, color: AppColors.muted),
          ),
        ),
      ],
    );
  }

  Widget _buildList() {
    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      itemCount: _entries.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, i) => _buildEntry(_entries[i]),
    );
  }

  Widget _buildEntry(QueueEntry entry) {
    final color = _statusColor(entry.status);

    Widget? action;
    if (entry.status == 'called') {
      action = FilledButton(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 40),
          padding: const EdgeInsets.symmetric(horizontal: 16),
        ),
        onPressed: _isBusy ? null : () => _start(entry),
        child: const Text('Démarrer'),
      );
    } else if (entry.status == 'in_consultation') {
      action = FilledButton(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 40),
          padding: const EdgeInsets.symmetric(horizontal: 16),
        ),
        onPressed: _isBusy ? null : () => _finish(entry),
        child: const Text('Terminer'),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Text(
            hhmm(entry.appointmentTime),
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.tealDark,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.patientName,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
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
                const SizedBox(height: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: color.withAlpha(30),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _statusLabel(entry.status),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (action != null) ...[
            const SizedBox(width: 8),
            action,
          ],
        ],
      ),
    );
  }
}