import 'package:flutter/material.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/time_utils.dart';
import '../../models/agenda_item.dart';
import '../../services/agenda_service.dart';
import '../../widgets/app_card.dart';
import '../../widgets/hero_header.dart';
import '../../widgets/state_message.dart';
import '../../widgets/status_pill.dart';
import '../../widgets/tunisian_motifs.dart';

class DoctorAgendaPage extends StatefulWidget {
  final AgendaService service;

  DoctorAgendaPage({super.key, AgendaService? service})
    : service = service ?? AgendaService();

  @override
  State<DoctorAgendaPage> createState() => _DoctorAgendaPageState();
}

class _DoctorAgendaPageState extends State<DoctorAgendaPage> {
  static const _weekdaysLong = [
    'Lundi',
    'Mardi',
    'Mercredi',
    'Jeudi',
    'Vendredi',
    'Samedi',
    'Dimanche',
  ];
  static const _months = [
    'janvier',
    'février',
    'mars',
    'avril',
    'mai',
    'juin',
    'juillet',
    'août',
    'septembre',
    'octobre',
    'novembre',
    'décembre',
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
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          HeroHeader(
            title: 'Mon agenda',
            subtitle: 'Vos rendez-vous de la journée',
            illustration: const HeroIcon(icon: Icons.calendar_month),
            bottom: _buildDayBar(),
          ),
          Expanded(child: _buildContent()),
        ],
      ),
    );
  }

  Widget _buildDayBar() {
    final d = _day;
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(40),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          HeroRoundButton(
            icon: Icons.chevron_left,
            tooltip: 'Jour précédent',
            onPressed: () => _goDay(-1),
          ),
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: _pickDay,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  children: [
                    Text(
                      '${_weekdaysLong[d.weekday - 1]} ${d.day} ${_months[d.month - 1]}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Toucher pour choisir une date',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.heroSubtitle,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          HeroRoundButton(
            icon: Icons.chevron_right,
            tooltip: 'Jour suivant',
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
      return StateMessage.error(error, onRetry: _loadAgenda);
    }

    if (_items.isEmpty) {
      return const StateMessage(
        icon: Icons.event_busy_outlined,
        title: 'Aucun rendez-vous ce jour',
        subtitle: 'Changez de jour avec les flèches ou le calendrier.',
      );
    }

    return MaxWidth(
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        itemCount: _items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 16),
        itemBuilder: (context, i) => _buildItem(_items[i]),
      ),
    );
  }

  Widget _buildItem(AgendaItem item) {
    final isUpdating = _updatingId == item.id;

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 68,
            padding: const EdgeInsets.fromLTRB(0, 20, 0, 10),
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: archRadius(68),
            ),
            child: Column(
              children: [
                Text(
                  hhmm(item.startTime),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
                Text(
                  hhmm(item.endTime),
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.patientName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 8),
                StatusPill(
                  status: item.status,
                  label: _statusLabel(item.status),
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
              icon: const Icon(Icons.more_vert, color: AppColors.muted),
              onSelected: (status) => _changeStatus(item, status),
              itemBuilder: (_) => const <PopupMenuEntry<String>>[
                PopupMenuItem(
                  value: 'completed',
                  child: Row(
                    children: [
                      Icon(
                        Icons.check_circle_outline,
                        size: 20,
                        color: AppColors.accent,
                      ),
                      SizedBox(width: 12),
                      Text('Terminé'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'no_show',
                  child: Row(
                    children: [
                      Icon(
                        Icons.person_off_outlined,
                        size: 20,
                        color: AppColors.amber,
                      ),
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
