import 'package:flutter/foundation.dart';

/// Global in-memory theme setting notifier.
///
/// Manages the Black & White theme toggle. When [isBlackAndWhite] is true,
/// the app uses a pure grayscale palette. When false, the existing
/// purple/blue accent dark theme is used.
///
/// Persistence can be added later; for now this is purely in-memory.
class ThemeNotifier extends ChangeNotifier {
  ThemeNotifier._();
  static final ThemeNotifier instance = ThemeNotifier._();

  bool _isBlackAndWhite = false;

  /// Whether the Black & White grayscale theme is active.
  bool get isBlackAndWhite => _isBlackAndWhite;

  /// Toggle or set the Black & White theme mode.
  void setBlackAndWhite(bool value) {
    if (_isBlackAndWhite == value) return;
    _isBlackAndWhite = value;
    notifyListeners();
  }

  /// Convenience toggle.
  void toggle() => setBlackAndWhite(!_isBlackAndWhite);

  /// Reset to defaults (used in tests).
  void reset() {
    _isBlackAndWhite = false;
    notifyListeners();
  }
}
