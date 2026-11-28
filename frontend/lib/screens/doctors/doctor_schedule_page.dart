import 'package:flutter/material.dart';

import '../../core/network/api_exception.dart';
import '../../models/schedule_slot.dart';
import '../../services/doctor_service.dart';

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
      slots.add(ScheduleSlot(
        weekday: i,
        startTime: _format(d.start),
        endTime: _format(d.end),
      ));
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
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mes horaires')),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () {
                setState(() {});
                _load();
              },
              child: const Text('Réessayer'),
            ),
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (var i = 0; i < 7; i++) _buildDay(i),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Enregistrer'),
        ),
      ],
    );
  }

  Widget _buildDay(int i) {
    final d = _days[i];
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          children: [
            Switch(
              value: d.working,
              onChanged: (v) => setState(() => d.working = v),
            ),
            SizedBox(width: 90, child: Text(_dayNames[i])),
            const Spacer(),
            if (d.working) ...[
              TextButton(
                onPressed: () => _pick(d, true),
                child: Text(_format(d.start)),
              ),
              const Text('→'),
              TextButton(
                onPressed: () => _pick(d, false),
                child: Text(_format(d.end)),
              ),
            ] else
              const Padding(
                padding: EdgeInsets.only(right: 12),
                child: Text('Repos'),
              ),
          ],
        ),
      ),
    );
  }
}
