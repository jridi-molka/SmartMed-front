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

/// Une plage de travail, par exemple 09:00-12:00.
class _Range {
  TimeOfDay start;
  TimeOfDay end;

  _Range(this.start, this.end);
}

class _Day {
  bool working = false;

  /// Gardées même si le jour est désactivé : elles reviennent si on le réactive.
  final List<_Range> ranges = [];
}

class DoctorSchedulePage extends StatefulWidget {
  final DoctorService? service; // un faux service dans les tests

  const DoctorSchedulePage({super.key, this.service});

  @override
  State<DoctorSchedulePage> createState() => _DoctorSchedulePageState();
}

class _DoctorSchedulePageState extends State<DoctorSchedulePage> {
  static const _maxRanges = 24; // limite du serveur, pour toute la semaine
  static const _newRangeMinutes = 60; // durée d'une plage ajoutée

  late final DoctorService _service = widget.service ?? DoctorService();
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
        d.ranges.clear();
      }
      for (final s in slots) {
        final day = _days[s.weekday];
        day.working = true;
        day.ranges.add(_Range(_parse(s.startTime), _parse(s.endTime)));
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

  String _label(_Range r) => '${_format(r.start)}-${_format(r.end)}';

  void _setWorking(_Day day, bool working) {
    setState(() {
      day.working = working;
      if (working && day.ranges.isEmpty) {
        day.ranges.add(
          _Range(
            const TimeOfDay(hour: 9, minute: 0),
            const TimeOfDay(hour: 17, minute: 0),
          ),
        );
      }
    });
  }

  /// Ajoute une plage d'une heure après la dernière, sans dépasser minuit.
  void _addRange(int i) {
    final ranges = _days[i].ranges;
    var start = 0;
    for (final r in ranges) {
      if (_minutes(r.end) > start) start = _minutes(r.end);
    }
    final end = start + _newRangeMinutes;
    if (end >= 24 * 60) {
      _snack(
        '${_dayNames[i]} : il ne reste pas assez de place après la dernière '
        'plage',
      );
      return;
    }
    setState(
      () => ranges.add(
        _Range(
          TimeOfDay(hour: start ~/ 60, minute: start % 60),
          TimeOfDay(hour: end ~/ 60, minute: end % 60),
        ),
      ),
    );
  }

  Future<void> _pick(_Range range, bool isStart) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isStart ? range.start : range.end,
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isStart) {
        range.start = picked;
      } else {
        range.end = picked;
      }
    });
  }

  /// Le premier problème trouvé dans la semaine, ou null si tout est bon.
  /// Les plages de chaque jour doivent déjà être triées.
  String? _findProblem() {
    var total = 0;
    for (var i = 0; i < 7; i++) {
      if (!_days[i].working) continue;
      final ranges = _days[i].ranges;
      total += ranges.length;
      for (final r in ranges) {
        if (_minutes(r.start) >= _minutes(r.end)) {
          return '${_dayNames[i]} : dans la plage ${_label(r)}, la fin doit '
              'être après le début';
        }
      }
      for (var j = 1; j < ranges.length; j++) {
        if (_minutes(ranges[j].start) < _minutes(ranges[j - 1].end)) {
          return '${_dayNames[i]} : les plages ${_label(ranges[j - 1])} et '
              '${_label(ranges[j])} se chevauchent';
        }
      }
    }
    if (total > _maxRanges) {
      return 'Vous avez $total plages : le maximum est de $_maxRanges par '
          'semaine';
    }
    return null;
  }

  Future<void> _save() async {
    setState(() {
      for (final d in _days) {
        d.ranges.sort((a, b) => _minutes(a.start) - _minutes(b.start));
      }
    });

    final problem = _findProblem();
    if (problem != null) {
      _snack(problem);
      return;
    }

    final slots = [
      for (var i = 0; i < 7; i++)
        if (_days[i].working)
          for (final r in _days[i].ranges)
            ScheduleSlot(
              weekday: i,
              startTime: _format(r.start),
              endTime: _format(r.end),
            ),
    ];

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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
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
                    if (!d.working) ...[
                      const SizedBox(height: 4),
                      const Text(
                        'Repos',
                        style: TextStyle(color: AppColors.muted),
                      ),
                    ],
                  ],
                ),
              ),
              Switch(value: d.working, onChanged: (v) => _setWorking(d, v)),
            ],
          ),
          if (d.working)
            // Les plages sont alignées sous le nom du jour
            Padding(
              padding: const EdgeInsets.only(left: 56),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final r in d.ranges) _buildRange(d, r),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                    ),
                    onPressed: () => _addRange(i),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Ajouter une plage'),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildRange(_Day day, _Range range) {
    return SizedBox(
      height: 44,
      child: Row(
        children: [
          _timeButton(_format(range.start), () => _pick(range, true)),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 6),
            child: Icon(Icons.arrow_forward, size: 16, color: AppColors.muted),
          ),
          _timeButton(_format(range.end), () => _pick(range, false)),
          const Spacer(),
          // Pour enlever la dernière plage, on désactive le jour
          if (day.ranges.length > 1)
            IconButton(
              tooltip: 'Supprimer cette plage',
              color: AppColors.coral,
              onPressed: () => setState(() => day.ranges.remove(range)),
              icon: const Icon(Icons.close, size: 20),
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
