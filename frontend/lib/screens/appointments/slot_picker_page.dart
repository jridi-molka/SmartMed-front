import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api_exception.dart';
import '../../core/utils/time_utils.dart';
import '../../models/time_slots.dart';
import '../../routes/app_routes.dart';
import '../../services/appointment_service.dart';
import '../../widgets/day_chip.dart';
import '../../widgets/slot_pill.dart';

class SlotPickerPage extends StatefulWidget {
  final int doctorId;
  final String? doctorName;
  final AppointmentService service;

  SlotPickerPage({
    super.key,
    required this.doctorId,
    this.doctorName,
    AppointmentService? service,
  }) : service = service ?? AppointmentService();

  @override
  State<SlotPickerPage> createState() => _SlotPickerPageState();
}

class _SlotPickerPageState extends State<SlotPickerPage> {
  static const _weekdays = ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'];
  static const _weekdaysLong = [
    'Lundi', 'Mardi', 'Mercredi', 'Jeudi', 'Vendredi', 'Samedi', 'Dimanche'
  ];
  static const _months = [
    'janvier', 'février', 'mars', 'avril', 'mai', 'juin',
    'juillet', 'août', 'septembre', 'octobre', 'novembre', 'décembre'
  ];
  static const _monthsShort = [
    'janv.', 'févr.', 'mars', 'avr.', 'mai', 'juin',
    'juil.', 'août', 'sept.', 'oct.', 'nov.', 'déc.'
  ];
  static const _grey = Color(0xFF5B6B70);

  late final List<DateTime> _days;
  late DateTime _selectedDay;
  List<TimeSlot> _slots = [];
  TimeSlot? _selectedSlot;
  bool _isLoading = true;
  bool _isSaving = false;
  String? _error;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _days = List.generate(
      14,
      (i) => DateTime(now.year, now.month, now.day + i),
    );
    _selectedDay = _days.first;
    _loadSlots();
  }

  Future<void> _loadSlots() async {
    final requestId = ++_requestId;
    setState(() {
      _isLoading = true;
      _error = null;
      _selectedSlot = null;
    });
    try {
      final slots = await widget.service.getSlots(widget.doctorId, _selectedDay);
      if (!mounted || requestId != _requestId) return;
      setState(() => _slots = slots);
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

  void _onDaySelected(DateTime day) {
    if (day == _selectedDay) return;
    setState(() => _selectedDay = day);
    _loadSlots();
  }

  Future<void> _onConfirmPressed(TimeSlot slot) async {
    if (_isSaving) return;
    final d = _selectedDay;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirmer le rendez-vous ?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.doctorName != null)
              _dialogLine(Icons.person_outline, widget.doctorName!),
            _dialogLine(
              Icons.event_outlined,
              '${_weekdaysLong[d.weekday - 1]} ${d.day} ${_months[d.month - 1]}',
            ),
            _dialogLine(
              Icons.schedule,
              '${hhmm(slot.startTime)} - ${hhmm(slot.endTime)}',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Confirmer'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    await _book(slot);
  }

  Future<void> _book(TimeSlot slot) async {
    setState(() => _isSaving = true);

    try {
      await widget.service.book(
        doctorId: widget.doctorId,
        day: _selectedDay,
        startTime: slot.startTime,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Rendez-vous confirmé !')),
      );
      // T3 : cette destination deviendra « Mes rendez-vous ».
      context.go(AppRoutes.home);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.statusCode == 409) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Ce créneau vient d'être pris")),
        );
        await _loadSlots();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible de joindre le serveur')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Prendre rendez-vous')),
      body: Column(
        children: [
          _buildHeader(),
          _buildDayStrip(),
          Expanded(child: _buildContent()),
        ],
      ),
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  Widget _dialogLine(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 20, color: _grey),
          const SizedBox(width: 12),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    final d = _selectedDay;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Choisissez un créneau',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              '${_weekdaysLong[d.weekday - 1]} ${d.day} ${_months[d.month - 1]}',
              style: const TextStyle(color: _grey),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDayStrip() {
    return SizedBox(
      height: 104,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        itemCount: _days.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, i) {
          final day = _days[i];
          return DayChip(
            weekday: _weekdays[day.weekday - 1],
            day: day.day,
            month: _monthsShort[day.month - 1],
            selected: day == _selectedDay,
            onTap: () => _onDaySelected(day),
          );
        },
      ),
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return _buildMessage(
        icon: Icons.cloud_off_outlined,
        title: _error!,
        action: FilledButton(
          onPressed: _loadSlots,
          child: const Text('Réessayer'),
        ),
      );
    }
    if (_slots.isEmpty) {
      return _buildMessage(
        icon: Icons.event_busy_outlined,
        title: 'Pas de consultation ce jour',
        subtitle: 'Essayez un autre jour dans la bande ci-dessus.',
      );
    }

    final free = _slots.where((s) => s.available).length;
    final morning =
        _slots.where((s) => parseTime(s.startTime).hour < 12).toList();
    final afternoon =
        _slots.where((s) => parseTime(s.startTime).hour >= 12).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      children: [
        Text(
          '$free créneau${free > 1 ? 'x' : ''} disponible${free > 1 ? 's' : ''}',
          style: const TextStyle(color: _grey),
        ),
        const SizedBox(height: 16),
        _buildSection('Matin', Icons.wb_sunny_outlined, morning),
        _buildSection('Après-midi', Icons.wb_twilight, afternoon),
      ],
    );
  }

  Widget _buildSection(String title, IconData icon, List<TimeSlot> slots) {
    if (slots.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 18, color: _grey),
            const SizedBox(width: 8),
            Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: slots.map(_buildSlotPill).toList(),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildSlotPill(TimeSlot slot) {
    final label = hhmm(slot.startTime);
    return SlotPill(
      key: Key('slot-$label'),
      label: label,
      available: slot.available,
      selected: _selectedSlot?.startTime == slot.startTime,
      onTap: () => setState(() => _selectedSlot = slot),
    );
  }

  Widget _buildMessage({
    required IconData icon,
    required String title,
    String? subtitle,
    Widget? action,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: _grey.withAlpha(150)),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 6),
              Text(subtitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: _grey)),
            ],
            if (action != null) ...[
              const SizedBox(height: 20),
              action,
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildBottomBar() {
    final slot = _selectedSlot;
    return Material(
      color: Colors.white,
      elevation: 8,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: FilledButton(
            onPressed:
                (slot == null || _isSaving) ? null : () => _onConfirmPressed(slot),
            child: _isSaving
                ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    slot == null
                        ? 'Choisissez une heure'
                        : 'Continuer · ${hhmm(slot.startTime)}',
                  ),
          ),
        ),
      ),
    );
  }
}