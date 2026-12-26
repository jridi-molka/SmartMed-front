import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/time_utils.dart';
import '../../models/time_slots.dart';
import '../../routes/app_routes.dart';
import '../../services/appointment_service.dart';
import '../../widgets/button_loader.dart';
import '../../widgets/app_card.dart';
import '../../widgets/day_chip.dart';
import '../../widgets/hero_header.dart';
import '../../widgets/slot_pill.dart';
import '../../widgets/state_message.dart';
import 'package:provider/provider.dart';
import '../../providers/appointment_provider.dart';
import '../../providers/queue_provider.dart';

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
  static const _monthsShort = [
    'janv.',
    'févr.',
    'mars',
    'avr.',
    'mai',
    'juin',
    'juil.',
    'août',
    'sept.',
    'oct.',
    'nov.',
    'déc.',
  ];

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
      final slots = await widget.service.getSlots(
        widget.doctorId,
        _selectedDay,
      );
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
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        icon: const Center(
          child: AvatarCircle(icon: Icons.event_available, size: 64),
        ),
        title: const Text(
          'Confirmer le rendez-vous ?',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
          ),
        ),
        content: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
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
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 44),
              padding: const EdgeInsets.symmetric(horizontal: 22),
            ),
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

      // On prévient les providers : un rendez-vous vient d'être créé.
      final appointments = context.read<AppointmentProvider>();
      final queue = context.read<QueueProvider>();
      await appointments.load();
      await queue.refresh();

      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Rendez-vous confirmé !')));
      context.go(AppRoutes.home);
     
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.statusCode == 409) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Ce créneau vient d'être pris")),
        );
        await _loadSlots();
      } else {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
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
      body: Column(
        children: [
          HeroHeader(
            title: 'Prendre rendez-vous',
            subtitle: widget.doctorName ?? 'Choisissez un jour puis une heure',
            illustration: const HeroIcon(icon: Icons.event_available),
          ),
          MaxWidth(child: _buildHeader()),
          MaxWidth(child: _buildDayStrip()),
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
          Icon(icon, size: 20, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    final d = _selectedDay;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 4),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'Choisissez un créneau',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
          ),
          Flexible(
            child: Text(
              '${_weekdaysLong[d.weekday - 1]} ${d.day} ${_months[d.month - 1]}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDayStrip() {
    return SizedBox(
      height: 112,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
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
      return StateMessage.error(_error!, onRetry: _loadSlots);
    }
    if (_slots.isEmpty) {
      return const StateMessage(
        icon: Icons.event_busy_outlined,
        title: 'Pas de consultation ce jour',
        subtitle: 'Essayez un autre jour dans la bande ci-dessus.',
      );
    }

    final free = _slots.where((s) => s.available).length;
    final morning = _slots
        .where((s) => parseTime(s.startTime).hour < 12)
        .toList();
    final afternoon = _slots
        .where((s) => parseTime(s.startTime).hour >= 12)
        .toList();

    return ContentList(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 12),
          child: Text(
            '$free créneau${free > 1 ? 'x' : ''} disponible${free > 1 ? 's' : ''}',
            style: const TextStyle(color: AppColors.muted),
          ),
        ),
        ..._buildSection('Matin', Icons.wb_sunny_outlined, morning),
        ..._buildSection('Après-midi', Icons.wb_twilight, afternoon),
      ],
    );
  }

  List<Widget> _buildSection(
    String title,
    IconData icon,
    List<TimeSlot> slots,
  ) {
    if (slots.isEmpty) return const [];
    return [
      AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                AvatarCircle(icon: icon, size: 36),
                const SizedBox(width: 10),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: slots.map(_buildSlotPill).toList(),
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
    ];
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

  Widget _buildBottomBar() {
    final slot = _selectedSlot;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: AppCard.shadow,
      ),
      child: SafeArea(
        top: false,
        child: MaxWidth(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
            child: FilledButton(
              onPressed: (slot == null || _isSaving)
                  ? null
                  : () => _onConfirmPressed(slot),
              child: _isSaving
                  ? const ButtonLoader()
                  : Text(
                      slot == null
                          ? 'Choisissez une heure'
                          : 'Continuer · ${hhmm(slot.startTime)}',
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
