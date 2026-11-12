import 'package:flutter_test/flutter_test.dart';
import 'package:workout_tracker/features/today/data/in_memory_bodyweight_repository.dart';
import 'package:workout_tracker/features/today/domain/models/bodyweight_entry.dart';

void main() {
  group('InMemoryBodyweightRepository Tests', () {
    final repo = InMemoryBodyweightRepository.instance;

    setUp(() {
      repo.clear();
    });

    test('empty bodyweight is not treated as 0 kg (returns null)', () {
      final date = DateTime(2026, 11, 11);
      final weight = repo.getWeightForDate(date);
      final entry = repo.getEntryForDate(date);

      expect(weight, isNull);
      expect(entry, isNull);
      expect(weight == 0.0, isFalse);
    });

    test('stores and retrieves decimal bodyweight in kg', () {
      final date = DateTime(2026, 11, 11);
      repo.setBodyweight(date, 61.5);

      expect(repo.getWeightForDate(date), equals(61.5));
      expect(
        repo.getEntryForDate(date),
        equals(
          BodyweightEntry(
            date: DateTime(2026, 11, 11),
            weightKg: 61.5,
          ),
        ),
      );
    });

    test('clearing bodyweight removes entry and does not default to 0 kg', () {
      final date = DateTime(2026, 11, 11);
      repo.setBodyweight(date, 61.5);
      expect(repo.getWeightForDate(date), equals(61.5));

      // Clear by passing null or <= 0
      repo.setBodyweight(date, null);
      expect(repo.getWeightForDate(date), isNull);
      expect(repo.getWeightForDate(date) == 0.0, isFalse);
    });

    test('setting non-positive bodyweight clears entry instead of storing 0 kg', () {
      final date = DateTime(2026, 11, 11);
      repo.setBodyweight(date, 0.0);
      expect(repo.getWeightForDate(date), isNull);

      repo.setBodyweight(date, -5.0);
      expect(repo.getWeightForDate(date), isNull);
    });
  });
}
