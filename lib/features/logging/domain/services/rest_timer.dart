import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/persistence/app_data_changes.dart';

/// App-wide rest countdown between sets.
///
/// Stores the moment the rest ends rather than counting ticks, so the time
/// stays correct while the screen is closed or the app is in the background.
/// Uses `clock.now()` so tests can control time.
class RestTimer extends ChangeNotifier {
  RestTimer._();
  static final RestTimer instance = RestTimer._();

  /// Rest lengths offered as quick choices, in seconds.
  static const List<int> presets = [60, 90, 120, 180];

  int _presetSeconds = 90;
  DateTime? _endsAt;
  Duration? _pausedLeft;
  bool _finished = false;

  /// Whether adding a set starts the timer automatically.
  bool autoStart = true;

  /// Selected rest length in seconds.
  int get presetSeconds => _presetSeconds;

  /// Total length of the current (or next) rest.
  Duration get total => Duration(seconds: _presetSeconds);

  bool get isRunning => _endsAt != null;
  bool get isPaused => _pausedLeft != null;
  bool get isActive => isRunning || isPaused;

  /// True after a rest has run out, until the next start or reset.
  bool get isFinished => _finished;

  /// Time left: counts down while running, frozen while paused, and the full
  /// preset when idle.
  Duration get remaining {
    final endsAt = _endsAt;
    if (endsAt != null) {
      final left = endsAt.difference(clock.now());
      return left.isNegative ? Duration.zero : left;
    }
    if (_finished) return Duration.zero;
    return _pausedLeft ?? total;
  }

  /// Fraction of the rest still left (1 → 0).
  double get fractionLeft {
    final totalMs = total.inMilliseconds;
    if (totalMs == 0) return 0;
    return (remaining.inMilliseconds / totalMs).clamp(0.0, 1.0);
  }

  /// Chooses a preset; restarts the countdown if one is running.
  void selectPreset(int seconds) {
    _presetSeconds = seconds;
    AppDataChanges.notify();
    if (isActive) {
      start();
    } else {
      notifyListeners();
    }
  }

  /// Starts (or restarts) a full rest of the selected length.
  void start() {
    _endsAt = clock.now().add(total);
    _pausedLeft = null;
    _finished = false;
    notifyListeners();
  }

  void pause() {
    if (!isRunning) return;
    _pausedLeft = remaining;
    _endsAt = null;
    notifyListeners();
  }

  void resume() {
    final left = _pausedLeft;
    if (left == null) return;
    _endsAt = clock.now().add(left);
    _pausedLeft = null;
    notifyListeners();
  }

  /// Adds time to the running or paused rest (e.g. +15 s).
  void addTime(Duration extra) {
    if (_endsAt != null) {
      _endsAt = _endsAt!.add(extra);
    } else if (_pausedLeft != null) {
      _pausedLeft = _pausedLeft! + extra;
    } else {
      return;
    }
    notifyListeners();
  }

  /// Stops the countdown and returns to idle.
  void reset() {
    _endsAt = null;
    _pausedLeft = null;
    _finished = false;
    notifyListeners();
  }

  /// Marks a running rest as finished once its time is up. Returns true the
  /// first time it finishes, so the caller can alert exactly once.
  bool checkFinished() {
    if (_endsAt == null || remaining > Duration.zero) return false;
    _endsAt = null;
    _finished = true;
    notifyListeners();
    return true;
  }

  /// Applies saved preferences without counting as a user change.
  void restorePreferences({required int seconds, required bool autoStart}) {
    if (seconds > 0) _presetSeconds = seconds;
    this.autoStart = autoStart;
    notifyListeners();
  }

  /// Restores defaults (tests only).
  @visibleForTesting
  void resetForTest() {
    _presetSeconds = 90;
    _endsAt = null;
    _pausedLeft = null;
    _finished = false;
    autoStart = true;
  }

  /// Formats a duration as `m:ss`, e.g. `1:30`.
  static String format(Duration d) {
    final seconds = d.inMilliseconds <= 0 ? 0 : (d.inMilliseconds / 1000).ceil();
    return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
  }

  /// Short label for a preset, e.g. `60s`, `2m`, `1m 30s`.
  static String presetLabel(int seconds) {
    if (seconds < 60) return '${seconds}s';
    final m = seconds ~/ 60;
    final s = seconds % 60;
    if (s == 0) return '${m}m';
    return seconds == 90 ? '90s' : '${m}m ${s}s';
  }
}
