import 'package:flutter/material.dart';

import '../../models/doctor.dart';
import '../../services/doctor_service.dart';

class DoctorDetailPage extends StatefulWidget {
  final int doctorId;

  const DoctorDetailPage({super.key, required this.doctorId});

  @override
  State<DoctorDetailPage> createState() => _DoctorDetailPageState();
}

class _DoctorDetailPageState extends State<DoctorDetailPage> {
  final DoctorService _service = DoctorService();
  late Future<Doctor> _future;

  @override
  void initState() {
    super.initState();
    _future = _service.getDoctor(widget.doctorId);
  }

  void _retry() {
    setState(() {
      _future = _service.getDoctor(widget.doctorId);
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
      ],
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