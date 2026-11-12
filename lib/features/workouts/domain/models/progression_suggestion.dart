import 'package:flutter/foundation.dart';

/// Progressive overload direction/trend.
enum ProgressionTrend {
  increase('↑', 'Increase weight next session'),
  maintain('→', 'Maintain weight'),
  reduce('↓', 'Consider maintaining/reducing weight and focus on form'),
  none('', 'No previous data');

  const ProgressionTrend(this.arrow, this.defaultMessage);
  final String arrow;
  final String defaultMessage;
}

/// Immutable model representing an overload progression suggestion for an exercise.
@immutable
class ProgressionSuggestion {
  const ProgressionSuggestion({
    required this.trend,
    required this.message,
  });

  final ProgressionTrend trend;
  final String message;

  String get arrow => trend.arrow;

  /// Full formatted string with arrow icon prefix (e.g. '↑ Increase weight next session').
  String get formatted =>
      trend == ProgressionTrend.none ? message : '$arrow $message';

  static const noData = ProgressionSuggestion(
    trend: ProgressionTrend.none,
    message: 'No previous data',
  );

  static const maintain = ProgressionSuggestion(
    trend: ProgressionTrend.maintain,
    message: 'Maintain weight',
  );

  static const increase = ProgressionSuggestion(
    trend: ProgressionTrend.increase,
    message: 'Increase weight next session',
  );

  static const reduce = ProgressionSuggestion(
    trend: ProgressionTrend.reduce,
    message: 'Consider maintaining/reducing weight and focus on form',
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProgressionSuggestion &&
          runtimeType == other.runtimeType &&
          trend == other.trend &&
          message == other.message;

  @override
  int get hashCode => Object.hash(trend, message);

  @override
  String toString() => 'ProgressionSuggestion($formatted)';
}
