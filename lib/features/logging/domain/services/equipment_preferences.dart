import 'package:flutter/foundation.dart';

import '../../../../core/persistence/app_data_changes.dart';
import '../models/exercise_equipment.dart';

/// What an exercise was last logged with, and its own bar (if any).
@immutable
class EquipmentChoice {
  const EquipmentChoice({
    this.equipment,
    this.useCustomBar = false,
    this.customBarWeightKg,
  });

  /// Selected equipment; null means "Total weight".
  final ExerciseEquipment? equipment;

  /// Whether this exercise uses its own bar instead of the default bar.
  final bool useCustomBar;

  /// This exercise's own bar weight (kept even while the default is used).
  final double? customBarWeightKg;

  EquipmentChoice copyWith({
    ExerciseEquipment? Function()? equipment,
    bool? useCustomBar,
    double? Function()? customBarWeightKg,
  }) =>
      EquipmentChoice(
        equipment: equipment != null ? equipment() : this.equipment,
        useCustomBar: useCustomBar ?? this.useCustomBar,
        customBarWeightKg: customBarWeightKg != null
            ? customBarWeightKg()
            : this.customBarWeightKg,
      );

  Map<String, Object> toJson() => {
        'equipment': equipment?.name ?? 'total',
        if (useCustomBar) 'useCustomBar': true,
        'customBarWeightKg': ?customBarWeightKg,
      };

  static EquipmentChoice? fromJson(Object? json) {
    if (json is! Map) return null;
    final rawEquipment = json['equipment'];
    final equipment = ExerciseEquipment.tryParse(rawEquipment);
    if (equipment == null && rawEquipment != 'total') return null;
    double? kg(Object? v) => v is num && v >= 0 ? v.toDouble() : null;
    // Earlier versions remembered one rod weight per exercise.
    final legacyRod = kg(json['rodWeightKg']);
    return EquipmentChoice(
      equipment: equipment,
      useCustomBar: json['useCustomBar'] as bool? ?? legacyRod != null,
      customBarWeightKg: kg(json['customBarWeightKg']) ?? legacyRod,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is EquipmentChoice &&
      equipment == other.equipment &&
      useCustomBar == other.useCustomBar &&
      customBarWeightKg == other.customBarWeightKg;

  @override
  int get hashCode => Object.hash(equipment, useCustomBar, customBarWeightKg);
}

/// Bar weights and per-exercise equipment, saved with the app's settings:
/// a default barbell/rod weight used by every barbell exercise, plus each
/// exercise's last equipment and optional custom bar.
class EquipmentPreferences extends ChangeNotifier {
  EquipmentPreferences._();
  static final EquipmentPreferences instance = EquipmentPreferences._();

  double? _defaultBarWeightKg;
  final Map<String, EquipmentChoice> _choices = {};

  /// Default barbell / rod weight, used by every barbell exercise unless
  /// the exercise has its own bar. Null until the user sets it.
  double? get defaultBarWeightKg => _defaultBarWeightKg;

  Map<String, EquipmentChoice> get all => Map.unmodifiable(_choices);

  EquipmentChoice? choiceFor(String exerciseName) => _choices[exerciseName];

  void setDefaultBarWeight(double? kg) {
    final value = kg != null && kg >= 0 ? kg : null;
    if (value == _defaultBarWeightKg) return;
    _defaultBarWeightKg = value;
    _changed();
  }

  /// Equipment currently selected for [exerciseName] (null = total weight,
  /// or no equipment choice): the remembered choice, else Dumbbell for
  /// dumbbell-or-rod exercises, else Barbell / Rod for barbell exercises
  /// once a default bar weight exists.
  ExerciseEquipment? selectedFor(String exerciseName) {
    final options = ExerciseEquipment.optionsFor(exerciseName);
    if (options.isEmpty) return null;
    final choice = _choices[exerciseName];
    if (choice != null && options.contains(choice.equipment)) {
      return choice.equipment;
    }
    if (options.contains(ExerciseEquipment.dumbbell)) {
      return ExerciseEquipment.dumbbell;
    }
    return _defaultBarWeightKg != null ? ExerciseEquipment.barbell : null;
  }

  /// Whether [exerciseName] uses its own bar instead of the default.
  bool usesCustomBar(String exerciseName) =>
      _choices[exerciseName]?.useCustomBar ?? false;

  /// Bar weight that applies to [exerciseName]: its custom bar when chosen,
  /// otherwise the default bar weight.
  double? barWeightFor(String exerciseName) {
    final choice = _choices[exerciseName];
    return choice != null && choice.useCustomBar
        ? choice.customBarWeightKg
        : _defaultBarWeightKg;
  }

  void setEquipment(String exerciseName, ExerciseEquipment? equipment) =>
      _update(exerciseName, (c) => c.copyWith(equipment: () => equipment));

  /// Turns this exercise's own bar on or off, optionally with its weight.
  /// Never changes the default bar weight.
  void setCustomBar(
    String exerciseName, {
    required bool useCustom,
    double? weightKg,
  }) =>
      _update(
        exerciseName,
        (c) => c.copyWith(
          useCustomBar: useCustom,
          customBarWeightKg: weightKg == null ? null : () => weightKg,
        ),
      );

  /// History name for [exerciseName] with its selected equipment.
  String historyNameFor(String exerciseName) => ExerciseEquipment.historyName(
        exerciseName,
        selectedFor(exerciseName),
      );

  void _update(
    String exerciseName,
    EquipmentChoice Function(EquipmentChoice current) change,
  ) {
    final current = _choices[exerciseName] ??
        EquipmentChoice(equipment: selectedFor(exerciseName));
    final next = change(current);
    if (next == _choices[exerciseName]) return;
    _choices[exerciseName] = next;
    _changed();
  }

  void _changed() {
    notifyListeners();
    AppDataChanges.notify();
  }

  /// Replaces everything with saved values (not a user change).
  void restore({
    required double? defaultBarWeightKg,
    required Map<String, EquipmentChoice> choices,
  }) {
    _defaultBarWeightKg = defaultBarWeightKg;
    _choices
      ..clear()
      ..addAll(choices);
    notifyListeners();
  }

  @visibleForTesting
  void resetForTest() {
    _defaultBarWeightKg = null;
    _choices.clear();
    notifyListeners();
  }
}
