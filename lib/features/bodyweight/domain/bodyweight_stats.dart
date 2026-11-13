import 'package:flutter/foundation.dart';

import '../../today/domain/models/bodyweight_entry.dart';

/// Time windows offered on the bodyweight history screen.
enum BodyweightRange {
  week('7D', 7),
  month('30D', 30),
  quarter('90D', 90),
  all('All', null);

  const BodyweightRange(this.label, this.days);
  final String label;

  /// Window length in days ending today; `null` for all entries.
  final int? days;
}

/// Summary of bodyweight entries inside one [BodyweightRange].
@immutable
class BodyweightStats {
  const BodyweightStats._(this.entries);

  /// Builds stats for [range] from [allEntries] (any order), relative to
  /// [today] (defaults to now).
  factory BodyweightStats.forRange(
    List<BodyweightEntry> allEntries,
    BodyweightRange range, {
    DateTime? today,
  }) {
    final now = today ?? DateTime.now();
    final days = range.days;
    final from = days == null
        ? null
        : DateTime(now.year, now.month, now.day - (days - 1));
    final entries =
        allEntries.where((e) => from == null || !e.date.isBefore(from)).toList()
          ..sort((a, b) => a.date.compareTo(b.date));
    return BodyweightStats._(List.unmodifiable(entries));
  }

  /// Entries in the range, oldest first.
  final List<BodyweightEntry> entries;

  bool get isEmpty => entries.isEmpty;

  BodyweightEntry? get latest => entries.isEmpty ? null : entries.last;
  BodyweightEntry? get first => entries.isEmpty ? null : entries.first;

  /// Latest minus first weight in the range; `null` with fewer than 2.
  double? get change => entries.length < 2
      ? null
      : _round(entries.last.weightKg - entries.first.weightKg);

  double? get lowest => entries.isEmpty
      ? null
      : entries.map((e) => e.weightKg).reduce((a, b) => a < b ? a : b);

  double? get highest => entries.isEmpty
      ? null
      : entries.map((e) => e.weightKg).reduce((a, b) => a > b ? a : b);

  double? get average => entries.isEmpty
      ? null
      : _round(
          entries.fold<double>(0, (sum, e) => sum + e.weightKg) /
              entries.length,
        );

  /// Change versus the entry before [index] (in [entries] order).
  double? changeAt(int index) => index <= 0
      ? null
      : _round(entries[index].weightKg - entries[index - 1].weightKg);

  static double _round(double v) => (v * 10).roundToDouble() / 10;

  /// Signed kg text, e.g. `+0.4 kg`, `-1.2 kg`, `0.0 kg`.
  static String formatChange(double? kg) {
    if (kg == null) return '—';
    if (kg.abs() < 0.05) return '0.0 kg';
    final sign = kg > 0 ? '+' : '−';
    return '$sign${kg.abs().toStringAsFixed(1)} kg';
  }

  /// Weight with one decimal so lists line up, e.g. `71.6 kg`, `72.0 kg`.
  static String formatKg(double kg) => '${kg.toStringAsFixed(1)} kg';
}
