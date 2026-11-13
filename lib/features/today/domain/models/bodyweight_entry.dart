import 'package:flutter/foundation.dart';

/// Immutable model representing the user's recorded daily bodyweight check-in.
///
/// Kept strictly separated from [WorkoutSet.weightKg] (the exercise weight load).
@immutable
class BodyweightEntry {
  const BodyweightEntry({
    required this.date,
    required this.weightKg,
  });

  /// The date of the bodyweight check-in.
  final DateTime date;

  /// The user's body weight in kilograms (e.g. 61.5 kg).
  final double weightKg;

  /// Serializes this entry for local storage.
  Map<String, dynamic> toJson() => {
        'date': date.toIso8601String(),
        'weightKg': weightKg,
      };

  /// Restores an entry previously stored with [toJson].
  factory BodyweightEntry.fromJson(Map<String, dynamic> json) =>
      BodyweightEntry(
        date: DateTime.parse(json['date'] as String),
        weightKg: (json['weightKg'] as num).toDouble(),
      );

  BodyweightEntry copyWith({
    DateTime? date,
    double? weightKg,
  }) {
    return BodyweightEntry(
      date: date ?? this.date,
      weightKg: weightKg ?? this.weightKg,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BodyweightEntry &&
          runtimeType == other.runtimeType &&
          date.year == other.date.year &&
          date.month == other.date.month &&
          date.day == other.date.day &&
          weightKg == other.weightKg;

  @override
  int get hashCode => Object.hash(date.year, date.month, date.day, weightKg);

  @override
  String toString() => 'BodyweightEntry(date: $date, weightKg: $weightKg kg)';
}
