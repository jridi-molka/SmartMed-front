import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/widgets/find_doctor_button.dart';

void main() {
  testWidgets('FindDoctorButton affiche le texte et réagit au tap', (tester) async {
    bool tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FindDoctorButton(onTap: () => tapped = true),
        ),
      ),
    );

    expect(find.text('Trouver un médecin'), findsOneWidget);
    await tester.tap(find.byType(FindDoctorButton));
    expect(tapped, isTrue);
  });
}