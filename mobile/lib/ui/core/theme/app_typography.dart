import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

/// Canonical typography scale from `movie_design_system.md`.
/// - Display & Headline: Red Hat Display
/// - Title, Body, Label: Instrument Sans
/// - Numeric / Label-sm: Spline Sans Mono (tabular figures)
abstract final class AppTypography {
  static TextStyle displayLg({Color color = AppColors.onSurface}) =>
      GoogleFonts.redHatDisplay(
        fontSize: 40,
        fontWeight: FontWeight.w700,
        height: 46 / 40,
        letterSpacing: -0.5,
        color: color,
      );

  static TextStyle displayLgMobile({Color color = AppColors.onSurface}) =>
      GoogleFonts.redHatDisplay(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        height: 34 / 28,
        letterSpacing: -0.3,
        color: color,
      );

  static TextStyle headlineLgMobile({Color color = AppColors.onSurface}) =>
      GoogleFonts.redHatDisplay(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        height: 30 / 24,
        letterSpacing: -0.2,
        color: color,
      );

  static TextStyle headlineMd({Color color = AppColors.onSurface}) =>
      GoogleFonts.redHatDisplay(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        height: 26 / 20,
        letterSpacing: -0.1,
        color: color,
      );

  static TextStyle titleLg({Color color = AppColors.onSurface}) =>
      GoogleFonts.redHatDisplay(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        height: 24 / 18,
        letterSpacing: 0,
        color: color,
      );

  static TextStyle titleMd({Color color = AppColors.onSurface}) =>
      GoogleFonts.instrumentSans(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 22 / 16,
        letterSpacing: 0,
        color: color,
      );

  static TextStyle bodyLg({Color color = AppColors.onSurface}) =>
      GoogleFonts.instrumentSans(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: 22 / 15,
        letterSpacing: 0,
        color: color,
      );

  static TextStyle bodyMd({Color color = AppColors.onSurface}) =>
      GoogleFonts.instrumentSans(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 20 / 14,
        letterSpacing: 0,
        color: color,
      );

  static TextStyle labelLg({Color color = AppColors.onSurface}) =>
      GoogleFonts.instrumentSans(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 18 / 14,
        letterSpacing: 0.1,
        color: color,
      );

  static TextStyle labelMd({
    Color color = AppColors.onSurface,
    bool tabular = false,
  }) =>
      GoogleFonts.instrumentSans(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 16 / 12,
        letterSpacing: 0.2,
        color: color,
        fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
      );

  static TextStyle labelSm({
    Color color = AppColors.onSurface,
    bool mono = false,
    bool tabular = false,
  }) {
    final base = mono
        ? GoogleFonts.splineSansMono(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            height: 14 / 11,
            letterSpacing: 0.3,
            color: color,
          )
        : GoogleFonts.instrumentSans(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            height: 14 / 11,
            letterSpacing: 0.3,
            color: color,
          );
    return tabular
        ? base.copyWith(fontFeatures: const [FontFeature.tabularFigures()])
        : base;
  }
}
