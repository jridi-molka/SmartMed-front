import 'package:flutter/material.dart';

import '../../models/doctor.dart';
import '../../services/doctor_service.dart';
import '../../models/schedule_slot.dart';


const _jours = [
  'Lundi',
  'Mardi',
  'Mercredi',
  'Jeudi',
  'Vendredi',
  'Samedi',
  'Dimanche',
];



class DoctorDetailPage extends StatefulWidget {
  final int doctorId;

  const DoctorDetailPage({super.key, required this.doctorId});

  @override
  State<DoctorDetailPage> createState() => _DoctorDetailPageState();
}

class _DoctorDetailPageState extends State<DoctorDetailPage> {
  final DoctorService _service = DoctorService();
  late Future<Doctor> _future;
  late Future<List<ScheduleSlot>> _scheduleFuture;

  @override
  void initState() {
    super.initState();
    _future = _service.getDoctor(widget.doctorId);
    _scheduleFuture = _service.getDoctorSchedule(widget.doctorId);
  }

  void _retry() {
    setState(() {
      _future = _service.getDoctor(widget.doctorId);
      _scheduleFuture = _service.getDoctorSchedule(widget.doctorId);
    });
  } 

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Fiche du médecin')),
      body: FutureBuilder<Doctor>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('${snapshot.error}'),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _retry,
                    child: const Text('Réessayer'),
                  ),
                ],
              ),
            );
          }
          return _buildDetail(context, snapshot.data!);
        },
      ),
    );
  }

  Widget _buildDetail(BuildContext context, Doctor d) {
    final textTheme = Theme.of(context).textTheme;
    final hasBio = d.bio != null && d.bio!.isNotEmpty;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Center(
          child: CircleAvatar(radius: 44, child: Icon(Icons.person, size: 44)),
        ),
        const SizedBox(height: 16),
        Text(d.name, style: textTheme.headlineSmall, textAlign: TextAlign.center),
        const SizedBox(height: 4),
        Text(d.specialty, style: textTheme.titleMedium, textAlign: TextAlign.center),
        const SizedBox(height: 24),
        _infoRow(Icons.location_city, 'Ville', d.city),
        _infoRow(Icons.place, 'Adresse', d.address),
        _infoRow(Icons.timer, 'Durée d\'une consultation',
            '${d.consultationDurationMin} min'),
        const SizedBox(height: 16),
        Text('À propos', style: textTheme.titleMedium),
        const SizedBox(height: 8),
        Text(hasBio ? d.bio! : 'Aucune présentation pour le moment.'),
        const SizedBox(height: 24),
        Text('Horaires', style: textTheme.titleMedium),
        const SizedBox(height: 8),
        _buildSchedule(),
                const SizedBox(height: 24),
        // TODO Sprint 3 : activer ce bouton et ouvrir l'écran de réservation
        // (créneaux libres, BF10), en passant l'identifiant du médecin.
        FilledButton.icon(
          onPressed: null, // null = bouton grisé
          icon: const Icon(Icons.event_available),
          label: const Text('Prendre rendez-vous'),
        ),
        const SizedBox(height: 6),
        const Text(
          'Bientôt disponible',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.grey),
        ),
      ],
    );
  }

    Widget _buildSchedule() {
    return FutureBuilder<List<ScheduleSlot>>(
      future: _scheduleFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return const Text('Horaires indisponibles pour le moment.');
        }
        final slots = snapshot.data!;
        if (slots.isEmpty) {
          return const Text('Horaires non renseignés.');
        }
        return Column(
          children: [
            for (final s in slots)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    SizedBox(
                      width: 100,
                      child: Text(
                        _jours[s.weekday],
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    Text('${s.startTime} – ${s.endTime}'),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _infoRow(IconData icon, String label, String? value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: 12),
          Text('$label : ', style: const TextStyle(fontWeight: FontWeight.w600)),
          Expanded(
            child: Text(value == null || value.isEmpty ? 'Non renseignée' : value),
          ),
        ],
      ),
    );
  }
}