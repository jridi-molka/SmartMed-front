import 'package:flutter/material.dart';

import '../models/doctor.dart';

class DoctorCard extends StatelessWidget {
  final Doctor doctor;
  final VoidCallback? onTap;

  const DoctorCard({super.key, required this.doctor, this.onTap});

  @override
  Widget build(BuildContext context) {
    final subtitle = [
      doctor.specialty,
      if (doctor.city != null && doctor.city!.isNotEmpty) doctor.city!,
    ].join(' • ');

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: ListTile(
        onTap: onTap,
        leading: const CircleAvatar(child: Icon(Icons.person)),
        title: Text(doctor.name),
        subtitle: Text(subtitle),
        trailing: Text('${doctor.consultationDurationMin} min'),
      ),
    );
  }
}