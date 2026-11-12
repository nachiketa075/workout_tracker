import 'package:flutter/material.dart';
import 'theme_notifier.dart';

/// App color palette designed for a clean, premium light mobile fitness experience.
///
/// Supports two modes:
/// - **Default Light Theme** (`isBlackAndWhite == false`): Clean off-white background,
///   pure white cards, royal blue accent, dark navy/charcoal typography.
/// - **Black & White Theme** (`isBlackAndWhite == true`): Pure monochrome grayscale
///   with zero blue or color accents.
abstract final class AppColors {
  static bool get _bw => ThemeNotifier.instance.isBlackAndWhite;

  // ---------------------------------------------------------------------------
  // Backgrounds & Surfaces
  // ---------------------------------------------------------------------------
  static Color get background =>
      _bw ? const Color(0xFF0A0A0A) : const Color(0xFFF6F8FC);
  static Color get surface =>
      _bw ? const Color(0xFF141414) : const Color(0xFFFFFFFF);
  static Color get surfaceElevated =>
      _bw ? const Color(0xFF1F1F1F) : const Color(0xFFF1F5F9);
  static Color get surfaceHighlight =>
      _bw ? const Color(0xFF2A2A2A) : const Color(0xFFE2E8F0);

  // ---------------------------------------------------------------------------
  // Borders, Dividers & Shadows
  // ---------------------------------------------------------------------------
  static Color get border =>
      _bw ? const Color(0xFF2E2E2E) : const Color(0xFFE2E8F0);
  static Color get borderSubtle =>
      _bw ? const Color(0xFF242424) : const Color(0xFFEAEFF7);
  static Color get shadowColor =>
      _bw ? const Color(0x66000000) : const Color(0x140F172A);

  // ---------------------------------------------------------------------------
  // Brand / Accents (Blue when Light, Grayscale when B&W)
  // ---------------------------------------------------------------------------
  static Color get primary =>
      _bw ? const Color(0xFFF5F5F5) : const Color(0xFF1D63EB);
  static Color get onPrimary =>
      _bw ? const Color(0xFF0A0A0A) : const Color(0xFFFFFFFF);
  static Color get primaryLight =>
      _bw ? const Color(0xFFFFFFFF) : const Color(0xFF2563EB);
  static Color get primaryDark =>
      _bw ? const Color(0xFFD4D4D4) : const Color(0xFF1E40AF);
  static Color get secondary =>
      _bw ? const Color(0xFFB3B3B3) : const Color(0xFF0284C7);
  static Color get secondaryDark =>
      _bw ? const Color(0xFF808080) : const Color(0xFF0369A1);

  // ---------------------------------------------------------------------------
  // Soft Accent Containers
  // ---------------------------------------------------------------------------
  static Color get primaryContainer =>
      _bw ? const Color(0xFF242424) : const Color(0xFFEFF6FF);
  static Color get secondaryContainer =>
      _bw ? const Color(0xFF1E1E1E) : const Color(0xFFF0F9FF);

  // ---------------------------------------------------------------------------
  // Typography
  // ---------------------------------------------------------------------------
  static Color get textPrimary =>
      _bw ? const Color(0xFFFAFAFA) : const Color(0xFF0F172A);
  static Color get textSecondary =>
      _bw ? const Color(0xFFA3A3A3) : const Color(0xFF475569);
  static Color get textMuted =>
      _bw ? const Color(0xFF737373) : const Color(0xFF64748B);

  // ---------------------------------------------------------------------------
  // Status / Functional (Restrained semantic tones in Light, grayscale in B&W)
  // ---------------------------------------------------------------------------
  static Color get success =>
      _bw ? const Color(0xFFE5E5E5) : const Color(0xFF059669);
  static Color get successContainer =>
      _bw ? const Color(0xFF242424) : const Color(0xFFECFDF5);
  static Color get warning =>
      _bw ? const Color(0xFFBDBDBD) : const Color(0xFFD97706);
  static Color get warningContainer =>
      _bw ? const Color(0xFF202020) : const Color(0xFFFFFBEB);
  static Color get error =>
      _bw ? const Color(0xFFD4D4D4) : const Color(0xFFDC2626);
  static Color get errorContainer =>
      _bw ? const Color(0xFF242424) : const Color(0xFFFEF2F2);
}
