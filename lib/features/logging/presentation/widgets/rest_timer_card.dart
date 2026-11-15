import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/premium_card.dart';
import '../../../../core/widgets/selectable_chip.dart';
import '../../domain/services/rest_timer.dart';

/// Rest countdown between sets: preset lengths, start/pause/+15 s/reset, and
/// a vibration when the rest is over.
class RestTimerCard extends StatefulWidget {
  const RestTimerCard({super.key});

  @override
  State<RestTimerCard> createState() => _RestTimerCardState();
}

class _RestTimerCardState extends State<RestTimerCard> {
  final RestTimer _timer = RestTimer.instance;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _timer.addListener(_onTimerChanged);
    _syncTicker();
    // A rest may have ended while this screen was closed.
    WidgetsBinding.instance.addPostFrameCallback((_) => _tick());
  }

  @override
  void dispose() {
    _timer.removeListener(_onTimerChanged);
    _ticker?.cancel();
    super.dispose();
  }

  void _onTimerChanged() {
    _syncTicker();
    if (mounted) setState(() {});
  }

  /// Refreshes once a second only while a rest is counting down, so the
  /// screen is otherwise idle.
  void _syncTicker() {
    if (_timer.isRunning) {
      _ticker ??= Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    } else {
      _ticker?.cancel();
      _ticker = null;
    }
  }

  void _tick() {
    if (!mounted) return;
    if (_timer.checkFinished()) {
      HapticFeedback.heavyImpact();
      SystemSound.play(SystemSoundType.alert);
      return; // checkFinished notified listeners.
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final running = _timer.isRunning;
    final paused = _timer.isPaused;
    final finished = _timer.isFinished;
    final accent = finished ? AppColors.success : AppColors.primary;

    final String status;
    if (finished) {
      status = 'Rest over — next set!';
    } else if (running) {
      status = 'Resting…';
    } else if (paused) {
      status = 'Paused';
    } else {
      status = _timer.autoStart ? 'Starts when you add a set' : 'Ready';
    }

    return PremiumCard(
      hasShadow: true,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              SizedBox(
                width: 64,
                height: 64,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox.expand(
                      child: CircularProgressIndicator(
                        value: finished ? 1 : _timer.fractionLeft,
                        strokeWidth: 5,
                        strokeCap: StrokeCap.round,
                        backgroundColor: AppColors.surfaceHighlight,
                        color: accent,
                      ),
                    ),
                    Icon(
                      finished ? Icons.check_rounded : Icons.timer_outlined,
                      color: accent,
                      size: 22,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppTokens.spaceLg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'REST TIMER',
                      style: AppTypography.sectionLabel.copyWith(
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      RestTimer.format(_timer.remaining),
                      key: const ValueKey('rest-timer-remaining'),
                      style: AppTypography.metricValue.copyWith(
                        fontSize: 28,
                        color: finished ? AppColors.success : null,
                      ),
                    ),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: Text(
                        status,
                        key: ValueKey(status),
                        style: AppTypography.bodySmall.copyWith(
                          color: finished
                              ? AppColors.success
                              : AppColors.textMuted,
                          fontWeight: finished ? FontWeight.w700 : null,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.spaceMd),
          Wrap(
            spacing: AppTokens.spaceSm,
            runSpacing: AppTokens.spaceSm,
            children: [
              for (final seconds in RestTimer.presets)
                SelectableChip(
                  label: RestTimer.presetLabel(seconds),
                  selected: seconds == _timer.presetSeconds,
                  onTap: () => _timer.selectPreset(seconds),
                ),
            ],
          ),
          const SizedBox(height: AppTokens.spaceMd),
          Row(
            children: [
              Expanded(
                child: _TimerButton(
                  label: running
                      ? 'Pause'
                      : paused
                          ? 'Resume'
                          : 'Start',
                  icon: running
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                  filled: true,
                  onTap: running
                      ? _timer.pause
                      : paused
                          ? _timer.resume
                          : _timer.start,
                ),
              ),
              const SizedBox(width: AppTokens.spaceSm),
              _TimerButton(
                label: '+15s',
                onTap: _timer.isActive
                    ? () => _timer.addTime(const Duration(seconds: 15))
                    : null,
              ),
              const SizedBox(width: AppTokens.spaceSm),
              _TimerButton(
                tooltip: 'Reset',
                icon: Icons.restart_alt_rounded,
                onTap: _timer.isActive || finished ? _timer.reset : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TimerButton extends StatelessWidget {
  const _TimerButton({
    required this.onTap,
    this.label,
    this.icon,
    this.tooltip,
    this.filled = false,
  });

  /// Text on the button; icon-only when null (then [tooltip] names it).
  final String? label;
  final String? tooltip;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final fg = filled ? AppColors.onPrimary : AppColors.textPrimary;
    final button = Opacity(
      opacity: enabled ? 1 : 0.4,
      child: Material(
        color: filled ? AppColors.primary : AppColors.surface,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppTokens.radiusMd),
              border: filled ? null : Border.all(color: AppColors.border),
            ),
            // Scales the content down rather than overflowing on very
            // narrow phones.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) Icon(icon, size: 18, color: fg),
                  if (icon != null && label != null) const SizedBox(width: 4),
                  if (label != null)
                    Text(
                      label!,
                      style: AppTypography.labelLarge.copyWith(
                        color: fg,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    final t = tooltip;
    return t == null ? button : Tooltip(message: t, child: button);
  }
}
