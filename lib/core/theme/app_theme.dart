import 'package:material_ui/material_ui.dart';

/// Soft, friendly palette for ImpulseStop.
///
/// The tone is deliberately calm (sage green + warm peach) rather than
/// alarm-red: the app interrupts a purchase to invite reflection, not to
/// scold. Avoid introducing "danger" colours for spending states.
abstract final class AppPalette {
  /// Primary seed: calm sage green.
  static const Color sage = Color(0xFF7BAE9E);

  /// Warm accent used for the Saving Pig and celebratory moments.
  static const Color peach = Color(0xFFF2B5A0);

  /// Gentle neutral used for the "decide later" outcome.
  static const Color lavender = Color(0xFFB8B2D9);
}

/// Shared corner radius tokens.
abstract final class AppRadii {
  static const double small = 12;
  static const double medium = 20;
  static const double large = 28;
}

/// Builds the light and dark [ThemeData] for the app.
///
/// Fonts are the platform defaults on purpose: packages like google_fonts
/// download fonts at runtime, which would break the "no network calls" rule.
abstract final class AppTheme {
  static ThemeData get light => _build(Brightness.light);

  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppPalette.sage,
      brightness: brightness,
      tertiary: AppPalette.peach,
    );

    final rounded = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadii.medium),
    );

    return ThemeData(
      colorScheme: scheme,
      brightness: brightness,
      visualDensity: VisualDensity.standard,
      scaffoldBackgroundColor: scheme.surface,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 1,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surfaceContainerLow,
        shape: rounded,
        margin: EdgeInsets.zero,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 48),
          shape: const StadiumBorder(),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 48),
          shape: const StadiumBorder(),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.small),
        ),
      ),
      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.large),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.small),
          borderSide: BorderSide.none,
        ),
      ),
      sliderTheme: const SliderThemeData(
        showValueIndicator: ShowValueIndicator.onDrag,
      ),
    );
  }
}
