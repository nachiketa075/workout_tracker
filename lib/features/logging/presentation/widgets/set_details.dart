import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/selectable_chip.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../domain/models/drop_stage.dart';
import '../../domain/models/exercise_equipment.dart';
import '../../domain/models/workout_set.dart';
import 'rep_effort_breakdown_input.dart';

/// `20` or `22.5`.
String formatKg(double kg) =>
    kg % 1 == 0 ? kg.toInt().toString() : kg.toString();

/// `Thu, Nov 12`.
String formatShortDay(DateTime date) {
  const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  return '${weekdays[date.weekday - 1]}, ${months[date.month - 1]} ${date.day}';
}

/// Label for the weight field, depending on the equipment in use.
String weightFieldLabel(ExerciseEquipment? equipment) {
  switch (equipment) {
    case ExerciseEquipment.dumbbell:
      return 'DB Weight / Hand (kg)';
    case ExerciseEquipment.barbell:
      return 'Plates (kg)';
    case null:
      return 'Weight (kg)';
  }
}

/// How a set's weight was made up, e.g. "Barbell · Rod 10 kg + Plates 20 kg".
/// Null for sets without equipment.
String? equipmentNote(WorkoutSet set) {
  switch (set.equipment) {
    case ExerciseEquipment.dumbbell:
      return 'Dumbbell · ${formatKg(set.weightKg)} kg per hand';
    case ExerciseEquipment.barbell:
      final plates = set.plateWeightKg;
      return plates == null
          ? 'Barbell'
          : 'Barbell · Rod ${formatKg(set.rodWeightKg!)} kg + Plates '
              '${formatKg(plates)} kg';
    case null:
      return null;
  }
}

/// Marks a drop set wherever sets are listed.
class DropSetBadge extends StatelessWidget {
  const DropSetBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return StatusChip(
      label: 'DROP SET',
      icon: Icons.trending_down_rounded,
      fontSize: 10,
      letterSpacing: 0.4,
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      color: AppColors.warning,
      backgroundColor: AppColors.warningContainer,
    );
  }
}

/// [ Normal Set ] [ Drop Set ] choice for the set being logged or edited.
class SetTypeSelector extends StatelessWidget {
  const SetTypeSelector({
    super.key,
    required this.isDropSet,
    required this.onChanged,
  });

  final bool isDropSet;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        SelectableChip(
          key: const ValueKey('set_type_normal'),
          label: 'Normal Set',
          selected: !isDropSet,
          onTap: () => onChanged(false),
        ),
        SelectableChip(
          key: const ValueKey('set_type_drop'),
          label: 'Drop Set',
          icon: Icons.trending_down_rounded,
          selected: isDropSet,
          onTap: () => onChanged(true),
        ),
      ],
    );
  }
}

/// Text inputs for a drop set's drops (weight and reps per drop).
class DropStagesController extends ChangeNotifier {
  final List<(TextEditingController, TextEditingController)> _rows = [];

  int get length => _rows.length;
  TextEditingController weightAt(int i) => _rows[i].$1;
  TextEditingController repsAt(int i) => _rows[i].$2;

  void add({String weight = '', String reps = ''}) {
    _rows.add((
      TextEditingController(text: weight),
      TextEditingController(text: reps),
    ));
    notifyListeners();
  }

  void removeAt(int i) {
    final (weight, reps) = _rows.removeAt(i);
    weight.dispose();
    reps.dispose();
    notifyListeners();
  }

  void clear() {
    for (final (weight, reps) in _rows) {
      weight.dispose();
      reps.dispose();
    }
    _rows.clear();
    notifyListeners();
  }

  /// Fills the inputs from saved drops. With [barKg] (barbell sets) the
  /// weight inputs show plates, i.e. the drop weight minus the bar.
  void setFrom(List<DropStage> drops, {double? barKg}) {
    clear();
    for (final drop in drops) {
      add(
        weight: formatKg(barKg == null ? drop.weightKg : drop.weightKg - barKg),
        reps: '${drop.reps}',
      );
    }
  }

  /// The drops entered, with [barKg] added to each weight for barbell sets.
  /// Returns an error message instead when something is missing or invalid.
  (List<DropStage>, String?) read({double? barKg}) {
    final drops = <DropStage>[];
    for (var i = 0; i < _rows.length; i++) {
      final weight = parseKg(_rows[i].$1.text);
      final reps = int.tryParse(_rows[i].$2.text.trim());
      if (weight == null || weight < 0) {
        return (const [], 'Drop ${i + 1}: enter a weight (0 or greater).');
      }
      if (reps == null || reps <= 0) {
        return (const [], 'Drop ${i + 1}: reps must be greater than 0.');
      }
      drops.add(DropStage(weightKg: (barKg ?? 0) + weight, reps: reps));
    }
    return (drops, DropStage.validate(drops));
  }

  @override
  void dispose() {
    for (final (weight, reps) in _rows) {
      weight.dispose();
      reps.dispose();
    }
    super.dispose();
  }
}

/// Compact editable rows for a drop set's drops, with "+ Add Drop".
class DropStagesEditor extends StatelessWidget {
  const DropStagesEditor({
    super.key,
    required this.controller,
    required this.weightSuffix,
    required this.onChanged,
    this.keyPrefix = '',
  });

  final DropStagesController controller;

  /// Unit hint for drop weights (e.g. `kg`, `kg / hand`, `plates kg`).
  final String weightSuffix;
  final VoidCallback onChanged;

  /// Distinguishes the edit sheet's fields from the logging screen's.
  final String keyPrefix;

  InputDecoration _decoration(String suffix) =>
      buildLoggingNumericDecoration(suffix: suffix).copyWith(
        hintStyle: AppTypography.titleMedium.copyWith(
          color: AppColors.textMuted,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < controller.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  SizedBox(
                    width: 62,
                    child: Row(
                      children: [
                        Icon(
                          Icons.subdirectory_arrow_right_rounded,
                          size: 16,
                          color: AppColors.warning,
                        ),
                        const SizedBox(width: 3),
                        // Shrinks rather than overflows with large text.
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'Drop ${i + 1}',
                              maxLines: 1,
                              style: AppTypography.labelSmall.copyWith(
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    flex: 5,
                    child: TextField(
                      key: ValueKey('${keyPrefix}drop_weight_$i'),
                      controller: controller.weightAt(i),
                      onChanged: (_) => onChanged(),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'^\d*[\.,]?\d{0,2}'),
                        ),
                      ],
                      textAlign: TextAlign.center,
                      style: AppTypography.titleMedium,
                      decoration: _decoration(weightSuffix),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 4,
                    child: TextField(
                      key: ValueKey('${keyPrefix}drop_reps_$i'),
                      controller: controller.repsAt(i),
                      onChanged: (_) => onChanged(),
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      textAlign: TextAlign.center,
                      style: AppTypography.titleMedium,
                      decoration: _decoration('reps'),
                    ),
                  ),
                  IconButton(
                    key: ValueKey('${keyPrefix}drop_remove_$i'),
                    tooltip: 'Remove drop ${i + 1}',
                    icon: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: AppColors.textMuted,
                    ),
                    onPressed: () {
                      controller.removeAt(i);
                      onChanged();
                    },
                  ),
                ],
              ),
            ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: ValueKey('${keyPrefix}add_drop'),
              onPressed: () {
                controller.add();
                onChanged();
              },
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add Drop'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Read-only "↳ Drop 1 · 25 kg × 8" lines for a drop set's drops.
class DropStagesSummary extends StatelessWidget {
  const DropStagesSummary({super.key, required this.set});

  final WorkoutSet set;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < set.drops.length; i++)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(
              children: [
                Icon(
                  Icons.subdirectory_arrow_right_rounded,
                  size: 16,
                  color: AppColors.warning,
                ),
                const SizedBox(width: 4),
                Text(
                  'Drop ${i + 1}',
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${formatKg(set.drops[i].weightKg)} kg × ${set.drops[i].reps}',
                  style: AppTypography.labelMedium.copyWith(
                    color: AppColors.textPrimary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Labelled kg input styled like the existing weight field.
class KgField extends StatelessWidget {
  const KgField({
    super.key,
    required this.label,
    required this.controller,
    required this.fieldKey,
    required this.onChanged,
    this.focusNode,
  });

  /// Shown above the field; omitted when empty.
  final String label;
  final TextEditingController controller;
  final Key fieldKey;
  final ValueChanged<String> onChanged;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label.isNotEmpty) ...[
          Text(
            label,
            style: AppTypography.labelSmall.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
        ],
        TextField(
          key: fieldKey,
          controller: controller,
          focusNode: focusNode,
          onChanged: onChanged,
          keyboardType: const TextInputType.numberWithOptions(
            decimal: true,
            signed: false,
          ),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'^\d*[\.,]?\d{0,2}')),
          ],
          textAlign: TextAlign.center,
          style: AppTypography.metricValue,
          decoration: buildLoggingNumericDecoration(suffix: 'kg'),
        ),
      ],
    );
  }
}

/// Live "Rod 10 kg + Plates 20 kg = 30 kg total" line for barbell sets.
class BarbellTotalLine extends StatelessWidget {
  const BarbellTotalLine({super.key, required this.rodKg, required this.plateKg});

  final double? rodKg;
  final double? plateKg;

  @override
  Widget build(BuildContext context) {
    final rod = rodKg;
    final plates = plateKg ?? 0;
    final text = rod == null
        ? 'Enter the rod weight to see the total.'
        : 'Rod ${formatKg(rod)} kg + Plates ${formatKg(plates)} kg = '
            '${formatKg(rod + plates)} kg total';
    return Text(
      text,
      key: const ValueKey('barbell_total_line'),
      style: AppTypography.labelMedium.copyWith(
        color: rod == null ? AppColors.textMuted : AppColors.textSecondary,
      ),
    );
  }
}

/// Parses a kg input (`,` or `.` decimal). Empty → [emptyValue].
double? parseKg(String text, {double? emptyValue}) {
  final normalized = text.replaceAll(',', '.').trim();
  if (normalized.isEmpty) return emptyValue;
  return double.tryParse(normalized);
}
