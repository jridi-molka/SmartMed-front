import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/models/doctor.dart';
import 'package:frontend/widgets/doctor_card.dart';

void main() {
  for (final rating in <double?>[null, 4.5]) {
    testWidgets('DoctorCard affiche la note ou Nouveau (note $rating)', (
      tester,
    ) async {
      final doctor = Doctor(
        id: 1,
        userId: 1,
        name: 'Test',
        specialty: 'Cardiologie',
        consultationDurationMin: 15,
        avgRating: rating,
        reviewsCount: rating == null ? 0 : 18,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: DoctorCard(doctor: doctor)),
        ),
      );
      expect(
        find.text('Nouveau'),
        rating == null ? findsOneWidget : findsNothing,
      );
      expect(
        find.text('4.5 (18)'),
        rating == null ? findsNothing : findsOneWidget,
      );
    });
  }
}
