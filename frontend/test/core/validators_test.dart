import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/utils/validators.dart';

void main() {
  group('Validators.specialty', () {
    test('accepte 2 caractères', () {
      expect(Validators.specialty('ab'), isNull);
    });

    test('refuse vide, nul ou 1 caractère', () {
      expect(Validators.specialty(null), isNotNull);
      expect(Validators.specialty(''), isNotNull);
      expect(Validators.specialty('a'), isNotNull);
    });

    test('ignore les espaces autour', () {
      expect(Validators.specialty('   a   '), isNotNull);
    });

    test('accepte 100 caractères, refuse 101', () {
      expect(Validators.specialty('a' * 100), isNull);
      expect(Validators.specialty('a' * 101), isNotNull);
    });
  });

  group('Validators.durationMin', () {
    test('accepte les bornes 5 et 120', () {
      expect(Validators.durationMin('5'), isNull);
      expect(Validators.durationMin('120'), isNull);
    });

    test('refuse 4 et 121', () {
      expect(Validators.durationMin('4'), isNotNull);
      expect(Validators.durationMin('121'), isNotNull);
    });

    test('refuse ce qui n est pas un entier', () {
      expect(Validators.durationMin(null), isNotNull);
      expect(Validators.durationMin(''), isNotNull);
      expect(Validators.durationMin('abc'), isNotNull);
      expect(Validators.durationMin('12.5'), isNotNull);
    });

    test('ignore les espaces autour', () {
      expect(Validators.durationMin(' 30 '), isNull);
    });
  });
}