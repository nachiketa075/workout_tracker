import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/premium_button.dart';
import '../../domain/models/workout_set.dart';
import 'rep_effort_breakdown_input.dart';

/// Modal bottom sheet allowing editing of a logged set's weight, total reps,
/// and per-rep Easy/Medium/Hard effort breakdown.
class EditSetBottomSheet extends StatefulWidget {
  const EditSetBottomSheet({
    super.key,
    required this.setIndex,
    required this.workoutSet,
  });

  final int setIndex;
  final WorkoutSet workoutSet;

  @override
  State<EditSetBottomSheet> createState() => _EditSetBottomSheetState();
}

class _EditSetBottomSheetState extends State<EditSetBottomSheet> {
  late final TextEditingController _weightController;
  late final TextEditingController _repsController;
  late final TextEditingController _easyController;
  late final TextEditingController _mediumController;
  late final TextEditingController _hardController;
  String? _validationError;

  @override
  void initState() {
    super.initState();
    final weight = widget.workoutSet.weightKg;
    _weightController = TextEditingController(
      text: weight % 1 == 0 ? weight.toInt().toString() : weight.toString(),
    );
    _repsController = TextEditingController(
      text: widget.workoutSet.reps.toString(),
    );
    _easyController = TextEditingController(
      text: widget.workoutSet.easyReps.toString(),
    );
    _mediumController = TextEditingController(
      text: widget.workoutSet.mediumReps.toString(),
    );
    _hardController = TextEditingController(
      text: widget.workoutSet.hardReps.toString(),
    );
  }

  @override
  void dispose() {
    _weightController.dispose();
    _repsController.dispose();
    _easyController.dispose();
    _mediumController.dispose();
    _hardController.dispose();
    super.dispose();
  }

  void _onFieldChanged() {
    setState(() {
      _validationError = null;
    });
  }

  void _onSave() {
    final weightText = _weightController.text.replaceAll(',', '.').trim();
    final weight = double.tryParse(weightText);
    final reps = int.tryParse(_repsController.text.trim()) ?? 0;
    final easy = int.tryParse(_easyController.text.trim()) ?? 0;
    final medium = int.tryParse(_mediumController.text.trim()) ?? 0;
    final hard = int.tryParse(_hardController.text.trim()) ?? 0;

    if (weight == null || weight < 0) {
      setState(() {
        _validationError = 'Please enter a valid weight (0 or greater).';
      });
      return;
    }

    final error = WorkoutSet.validateEffortBreakdown(
      totalReps: reps,
      easyReps: easy,
      mediumReps: medium,
      hardReps: hard,
    );
    if (error != null) {
      setState(() {
        _validationError = error;
      });
      return;
    }

    final updated = widget.workoutSet.copyWith(
      weightKg: weight,
      reps: reps,
      easyReps: easy,
      mediumReps: medium,
      hardReps: hard,
    );

    Navigator.of(context).pop(updated);
  }

  @override
  Widget build(BuildContext context) {
    final totalReps = int.tryParse(_repsController.text.trim()) ?? 0;

    return Container(
      padding: EdgeInsets.only(
        left: AppTokens.horizontalPadding,
        right: AppTokens.horizontalPadding,
        top: AppTokens.spaceMd,
        bottom: MediaQuery.of(context).viewInsets.bottom + AppTokens.space2xl,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppTokens.radiusXl),
        ),
        border: Border(
          top: BorderSide(color: AppColors.border),
        ),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(AppTokens.radiusPill),
                ),
              ),
            ),
            const SizedBox(height: AppTokens.spaceMd),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Edit Set ${widget.setIndex}',
                  style: AppTypography.headlineMedium,
                ),
                IconButton(
                  icon: Icon(
                    Icons.close_rounded,
                    size: 20,
                    color: AppColors.textMuted,
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                  constraints: const BoxConstraints(
                    minWidth: 38,
                    minHeight: 38,
                  ),
                  padding: EdgeInsets.zero,
                ),
              ],
            ),
            const SizedBox(height: AppTokens.spaceLg),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Weight (kg)',
                        style: AppTypography.labelSmall.copyWith(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        key: const ValueKey('edit_weight_input'),
                        controller: _weightController,
                        onChanged: (_) => _onFieldChanged(),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                          signed: false,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            RegExp(r'^\d*[\.,]?\d{0,2}'),
                          ),
                        ],
                        textAlign: TextAlign.center,
                        style: AppTypography.metricValue,
                        decoration: buildLoggingNumericDecoration(suffix: 'kg'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppTokens.spaceMd),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total Reps',
                        style: AppTypography.labelSmall.copyWith(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        key: const ValueKey('edit_total_reps_input'),
                        controller: _repsController,
                        onChanged: (_) => _onFieldChanged(),
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        textAlign: TextAlign.center,
                        style: AppTypography.metricValue,
                        decoration:
                            buildLoggingNumericDecoration(suffix: 'reps'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.spaceMd + 2),
            RepEffortBreakdownInput(
              easyController: _easyController,
              mediumController: _mediumController,
              hardController: _hardController,
              totalReps: totalReps,
              onChanged: _onFieldChanged,
              validationError: _validationError,
              easyFieldKey: const ValueKey('edit_easy_reps_input'),
              mediumFieldKey: const ValueKey('edit_medium_reps_input'),
              hardFieldKey: const ValueKey('edit_hard_reps_input'),
            ),
            const SizedBox(height: AppTokens.spaceXl),
            PremiumButton(
              label: 'Save Changes',
              onPressed: _onSave,
            ),
          ],
        ),
      ),
    );
  }
}
