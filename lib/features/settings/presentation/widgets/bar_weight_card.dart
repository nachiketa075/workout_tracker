import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/premium_card.dart';
import '../../../logging/domain/services/equipment_preferences.dart';
import '../../../logging/presentation/widgets/set_details.dart';

/// Default barbell / rod weight used by every barbell exercise (unless an
/// exercise uses its own custom bar).
class BarWeightCard extends StatefulWidget {
  const BarWeightCard({super.key});

  @override
  State<BarWeightCard> createState() => _BarWeightCardState();
}

class _BarWeightCardState extends State<BarWeightCard> {
  final _prefs = EquipmentPreferences.instance;
  final _focus = FocusNode();
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: _text(_prefs.defaultBarWeightKg));
    _prefs.addListener(_onPrefsChanged);
  }

  @override
  void dispose() {
    _prefs.removeListener(_onPrefsChanged);
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  static String _text(double? kg) => kg == null ? '' : formatKg(kg);

  /// Shows a default set elsewhere (e.g. on a logging screen).
  void _onPrefsChanged() {
    final text = _text(_prefs.defaultBarWeightKg);
    if (!_focus.hasFocus && _controller.text != text) {
      setState(() => _controller.text = text);
    }
  }

  void _onChanged(String text) {
    // Empty clears the default; otherwise only valid weights are saved.
    if (text.trim().isEmpty) {
      _prefs.setDefaultBarWeight(null);
      return;
    }
    final kg = parseKg(text);
    if (kg != null && kg >= 0) _prefs.setDefaultBarWeight(kg);
  }

  @override
  Widget build(BuildContext context) {
    return PremiumCard(
      hasShadow: true,
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Default Barbell / Rod Weight',
                  style: AppTypography.titleSmall.copyWith(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Used for every barbell exercise, so you only enter the '
                  'plates. An exercise can use its own custom bar instead.',
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppTokens.spaceMd),
          SizedBox(
            width: 110,
            child: KgField(
              label: '',
              controller: _controller,
              fieldKey: const ValueKey('default_bar_weight_setting'),
              onChanged: _onChanged,
              focusNode: _focus,
            ),
          ),
        ],
      ),
    );
  }
}
