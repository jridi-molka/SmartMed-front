import 'package:flutter/material.dart';

import '../../core/network/api_exception.dart';
import '../../models/schedule_slot.dart';
import '../../core/theme/app_colors.dart';
import '../../services/doctor_service.dart';
import '../../widgets/app_card.dart';
import '../../widgets/button_loader.dart';
import '../../widgets/hero_header.dart';
import '../../widgets/state_message.dart';

const _dayNames = [
  'Lundi',
  'Mardi',
  'Mercredi',
  'Jeudi',
  'Vendredi',
  'Samedi',
  'Dimanche',
];

class _Day {
  bool working = false;
  TimeOfDay start = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay end = const TimeOfDay(hour: 17, minute: 0);
}

class DoctorSchedulePage extends StatefulWidget {
  const DoctorSchedulePage({super.key});

  @override
  State<DoctorSchedulePage> createState() => _DoctorSchedulePageState();
}

class _DoctorSchedulePageState extends State<DoctorSchedulePage> {
  final DoctorService _service = DoctorService();
  final List<_Day> _days = List.generate(7, (_) => _Day());

  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    _loading = true;
    _error = null;
    try {
      final slots = await _service.getMySchedule();
      for (final d in _days) {
        d.working = false;
      }
      // Un seul créneau par jour dans cet écran : on garde le premier.
      for (final s in slots) {
        final day = _days[s.weekday];
        if (day.working) continue;
        day.working = true;
        day.start = _parse(s.startTime);
        day.end = _parse(s.endTime);
      }
    } on ApiException catch (e) {
      _error = e.message;
    } catch (_) {
      _error = 'Impossible de joindre le serveur';
    }
    if (!mounted) return;
    setState(() => _loading = false);
  }

  TimeOfDay _parse(String hhmm) {
    final p = hhmm.split(':');
    return TimeOfDay(hour: int.parse(p[0]), minute: int.parse(p[1]));
  }

  String _format(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  int _minutes(TimeOfDay t) => t.hour * 60 + t.minute;

  Future<void> _pick(_Day day, bool isStart) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isStart ? day.start : day.end,
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        day.start = picked;
      } else {
        day.end = picked;
      }
    });
  }

  Future<void> _save() async {
    final slots = <ScheduleSlot>[];
    for (var i = 0; i < 7; i++) {
      final d = _days[i];
      if (!d.working) continue;
      if (_minutes(d.start) >= _minutes(d.end)) {
        _snack('${_dayNames[i]} : l\'heure de début doit être avant la fin');
        return;
      }
      slots.add(
        ScheduleSlot(
          weekday: i,
          startTime: _format(d.start),
          endTime: _format(d.end),
        ),
      );
    }

    setState(() => _saving = true);
    String message;
    try {
      await _service.saveMySchedule(slots);
      message = 'Horaires enregistrés';
    } on ApiException catch (e) {
      message = e.message;
    } catch (_) {
      message = 'Impossible de joindre le serveur';
    }
    if (!mounted) return;
    setState(() => _saving = false);
    _snack(message);
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          const HeroHeader(
            title: 'Mes horaires',
            subtitle: 'Vos plages de consultation de la semaine',
            illustration: HeroIcon(icon: Icons.schedule),
          ),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return StateMessage.error(
        _error!,
        onRetry: () {
          setState(() {});
          _load();
        },
      );
    }

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          children: [
            const Text(
              'Activez vos jours de consultation et touchez une heure pour la '
              'modifier.',
              style: TextStyle(color: AppColors.muted),
            ),
            const SizedBox(height: 16),
            for (var i = 0; i < 7; i++) ...[
              _buildDay(i),
              const SizedBox(height: 12),
            ],
            const SizedBox(height: 14),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: _saving ? const ButtonLoader() : const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDay(int i) {
    final d = _days[i];
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
      child: Row(
        children: [
          AvatarCircle(
            icon: d.working
                ? Icons.event_available_outlined
                : Icons.bedtime_outlined,
            size: 44,
            color: d.working ? AppColors.primary : AppColors.muted,
            background: d.working
                ? AppColors.primarySoft
                : AppColors.background,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _dayNames[i],
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                if (d.working)
                  Row(
                    children: [
                      _timeButton(_format(d.start), () => _pick(d, true)),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 6),
                        child: Icon(
                          Icons.arrow_forward,
                          size: 16,
                          color: AppColors.muted,
                        ),
                      ),
                      _timeButton(_format(d.end), () => _pick(d, false)),
                    ],
                  )
                else
                  const Text('Repos', style: TextStyle(color: AppColors.muted)),
              ],
            ),
          ),
          Switch(
            value: d.working,
            onChanged: (v) => setState(() => d.working = v),
          ),
        ],
      ),
    );
  }

  Widget _timeButton(String label, VoidCallback onTap) {
    return Material(
      color: AppColors.mint,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.tealDark,
            ),
          ),
        ),
      ),
    );
  }
}
