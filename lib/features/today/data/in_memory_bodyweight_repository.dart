import '../../../core/persistence/app_data_changes.dart';
import '../domain/models/bodyweight_entry.dart';

/// In-memory repository for storing and managing daily bodyweight check-ins.
///
/// Distinct from [InMemoryLogRepository], which tracks exercise sets and exercise weights.
/// If no bodyweight has been entered for a date, returns null (never defaults to 0.0 kg).
class InMemoryBodyweightRepository {
  InMemoryBodyweightRepository._();
  static final InMemoryBodyweightRepository instance = InMemoryBodyweightRepository._();

  final Map<String, BodyweightEntry> _store = {};

  String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  /// Retrieves the recorded [BodyweightEntry] for the given [date], or null if unrecorded.
  BodyweightEntry? getEntryForDate(DateTime date) {
    return _store[_dateKey(date)];
  }

  /// Retrieves the recorded bodyweight in kg for [date], or null if none recorded.
  /// Never defaults to 0.0 kg when unrecorded.
  double? getWeightForDate(DateTime date) {
    return _store[_dateKey(date)]?.weightKg;
  }

  /// All recorded bodyweight entries, oldest first.
  List<BodyweightEntry> getAllEntries() {
    final entries = _store.values.toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    return List.unmodifiable(entries);
  }

  /// Records or updates the bodyweight for [date].
  /// If [weightKg] is null or <= 0, any entry for [date] is cleared.
  void setBodyweight(DateTime date, double? weightKg) {
    final key = _dateKey(date);
    if (weightKg == null || weightKg <= 0) {
      _store.remove(key);
    } else {
      _store[key] = BodyweightEntry(
        date: DateTime(date.year, date.month, date.day),
        weightKg: weightKg,
      );
    }
    AppDataChanges.notify();
  }

  /// Clears all in-memory bodyweight entries (used in tests or fresh resets).
  void clear() {
    _store.clear();
    AppDataChanges.notify();
  }
}
