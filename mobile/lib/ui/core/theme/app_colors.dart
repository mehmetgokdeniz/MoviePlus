import 'package:flutter/material.dart';

/// Luxury Cinematic Obsidian & Metallic Gold palette for Movie+.
abstract final class AppColors {
  static const Color primary = Color(0xFFDFB96E);
  static const Color onPrimary = Color(0xFF171207);
  static const Color primaryContainer = Color(0xFF2A2213);
  static const Color onPrimaryContainer = Color(0xFFF6E2B3);

  static const Color secondary = Color(0xFFC69B4F);
  static const Color onSecondary = Color(0xFF171207);

  static const Color goldLight = Color(0xFFF6DFAA);
  static const Color goldMid = Color(0xFFD9B166);
  static const Color goldDark = Color(0xFF9E7838);

  static const Color surface = Color(0xFF0B0D11);
  static const Color surfaceContainerLow = Color(0xFF101319);
  static const Color surfaceContainer = Color(0xFF161A22);
  static const Color surfaceContainerHigh = Color(0xFF1F242F);
  static const Color surfaceContainerHighest = Color(0xFF2B313F);

  static const Color onSurface = Color(0xFFF5F2EB);
  static const Color onSurfaceVariant = Color(0xFFA8A295);

  static const Color outline = Color(0xFF524B3E);
  static const Color outlineVariant = Color(0xFF2A2926);

  static const Color chipNeutral = Color(0xFFC9C1B2);
  static const Color onChipNeutral = Color(0xFF12110E);

  static const Color error = Color(0xFFFFB4AB);
  static const Color onError = Color(0xFF690005);

  static const Color scrim = Color(0xFF000000);

  static const LinearGradient goldGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [goldLight, goldMid, goldDark],
  );
}
