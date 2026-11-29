import 'package:flutter/material.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/time_utils.dart';
import '../../models/agenda_item.dart';
import '../../services/agenda_service.dart';

class DoctorAgendaPage extends StatefulWidget {
  final AgendaService service;

  DoctorAgendaPage({super.key, AgendaService? service})
      : service = service ?? AgendaService();

  @override
  State<DoctorAgendaPage> createState() => _DoctorAgendaPageState();
}

class _DoctorAgendaPageState extends State<DoctorAgendaPage> {
  static const _weekdaysLong = [
    'Lundi', 'Mardi', 'Mercredi', 'Jeudi', 'Vendredi', 'Samedi', 'Dimanche'
  ];
  static const _months = [
    'janvier', 'février', 'mars', 'avril', 'mai', 'juin',
    'juillet', 'août', 'septembre', 'octobre', 'novembre', 'décembre'
  ];

  late DateTime _day;
  List<AgendaItem> _items = [];
  bool _isLoading = true;
  String? _error;
  int? _updatingId;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _day = DateTime(now.year, now.month, now.day);
    _loadAgenda();
  }

  Future<void> _loadAgenda() async {
    final requestId = ++_requestId;
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final items = await widget.service.getAgenda(_day);
      if (!mounted || requestId != _requestId) return;
      setState(() => _items = items);
    } on ApiException catch (e) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _error = e.statusCode == 404
            ? "Complétez d'abord votre profil professionnel."
            : e.message;
      });
    } catch (_) {
      if (!mounted || requestId != _requestId) return;
      setState(() => _error = 'Impossible de joindre le serveur');
    } finally {
      if (mounted && requestId == _requestId) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _setDay(DateTime day) {
    if (day == _day) return;
    setState(() => _day = day);
    _loadAgenda();
  }

  void _goDay(int delta) {
    _setDay(DateTime(_day.year, _day.month, _day.day + delta));
  }

  Future<void> _pickDay() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: today.subtract(const Duration(days: 90)),
      lastDate: today.add(const Duration(days: 90)),
    );
    if (picked == null || !mounted) return;
    _setDay(DateTime(picked.year, picked.month, picked.day));
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  Future<void> _changeStatus(AgendaItem item, String newStatus) async {
    if (_updatingId != null) return;
    setState(() => _updatingId = item.id);

    try {
      final updated = await widget.service.setStatus(item.id, newStatus);
      if (!mounted) return;
      setState(() {
        final i = _items.indexWhere((a) => a.id == updated.id);
        if (i != -1) _items[i] = updated;
      });
      _showMessage(
        newStatus == 'completed'
            ? 'Rendez-vous marqué comme terminé'
            : 'Patient marqué comme absent',
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.statusCode == 409) {
        _showMessage(
          'Ce rendez-vous ne peut plus être modifié '
          '(déjà terminé, absent ou annulé).',
        );
        await _loadAgenda();
      } else {
        _showMessage(e.message);
      }
    } catch (_) {
      if (!mounted) return;
      _showMessage('Impossible de joindre le serveur');
    } finally {
      if (mounted) setState(() => _updatingId = null);
    }
  }

  String _statusLabel(String status) => switch (status) {
        'booked' => 'À venir',
        'completed' => 'Terminé',
        'no_show' => 'Absent',
        'cancelled' => 'Annulé',
        _ => status,
      };

  Color _statusColor(String status) => switch (status) {
        'booked' => AppColors.teal,
        'completed' => Colors.green.shade600,
        'no_show' => Colors.orange.shade700,
        'cancelled' => Colors.red.shade400,
        _ => AppColors.muted,
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mon agenda')),
      body: Column(
        children: [
          _buildDayBar(),
          Expanded(child: _buildContent()),
        ],
      ),
    );
  }

  Widget _buildDayBar() {
    final d = _day;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Jour précédent',
            icon: const Icon(Icons.chevron_left),
            onPressed: () => _goDay(-1),
          ),
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: _pickDay,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  children: [
                    Text(
                      '${_weekdaysLong[d.weekday - 1]} ${d.day} ${_months[d.month - 1]}',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Toucher pour choisir une date',
                      style: TextStyle(fontSize: 12, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Jour suivant',
            icon: const Icon(Icons.chevron_right),
            onPressed: () => _goDay(1),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final error = _error;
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
                onPressed: _loadAgenda,
                child: const Text('Réessayer'),
              ),
            ],
          ),
        ),
      );
    }

    if (_items.isEmpty) {
      return const Center(
        child: Text(
          'Aucun rendez-vous ce jour',
          style: TextStyle(fontSize: 16),
        ),
      );
    }

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          itemCount: _items.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, i) => _buildItem(_items[i]),
        ),
      ),
    );
  }

  Widget _buildItem(AgendaItem item) {
    final color = _statusColor(item.status);
    final isUpdating = _updatingId == item.id;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Column(
            children: [
              Text(
                hhmm(item.startTime),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.tealDark,
                ),
              ),
              Text(
                hhmm(item.endTime),
                style: const TextStyle(color: AppColors.muted),
              ),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.patientName,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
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
                    _statusLabel(item.status),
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
          if (isUpdating)
            const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else if (item.status == 'booked')
            PopupMenuButton<String>(
              tooltip: 'Actions',
              enabled: _updatingId == null,
              onSelected: (status) => _changeStatus(item, status),
              itemBuilder: (_) => const <PopupMenuEntry<String>>[
                PopupMenuItem(
                  value: 'completed',
                  child: Row(
                    children: [
                      Icon(Icons.check_circle_outline, size: 20),
                      SizedBox(width: 12),
                      Text('Terminé'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'no_show',
                  child: Row(
                    children: [
                      Icon(Icons.person_off_outlined, size: 20),
                      SizedBox(width: 12),
                      Text('Absent'),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}