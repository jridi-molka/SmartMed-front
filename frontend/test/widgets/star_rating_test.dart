import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/widgets/star_rating.dart';

void main() {
  testWidgets('Chaque étoile sélectionne une note de 1 à 5', (tester) async {
    var note = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, update) => StarRating(
              value: note,
              onChanged: (value) => update(() => note = value),
            ),
          ),
        ),
      ),
    );
    for (final value in [1, 2, 3, 4, 5, 2]) {
      await tester.tap(find.byType(IconButton).at(value - 1));
      await tester.pumpAndSettle();
      expect(note, value);
      expect(find.byIcon(Icons.star_rounded), findsNWidgets(value));
      expect(find.byIcon(Icons.star_outline_rounded), findsNWidgets(5 - value));
    }
  });
}
