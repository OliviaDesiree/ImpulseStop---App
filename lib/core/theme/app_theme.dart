
import 'package:material_ui/material_ui.dart';

/// Shared colour palette for ImpulseStop.
abstract final class AppPalette {
  static const Color sage = Color(0xFF386849);
  static const Color peach = Color(0xFFC77B85);
  static const Color lavender = Color(0xFFB8B2D9);

  static const Color pinkBackground = Color(0xFFFBE9E9);
  static const Color dustyPink = Color(0xFFC77B85);
  static const Color buttonPink = Color(0xFFA65368);
  static const Color primaryGreen = Color(0xFF386849);
  static const Color cardWhite = Color(0xFFFFFFFF);
  static const Color darkText = Color(0xFF493E40);
  static const Color decorativePink = Color(0xFFEDC7C9);
}

/// Shared corner radius tokens.
abstract final class AppRadii {
  static const double small = 12;
  static const double medium = 20;
  static const double large = 28;
}

/// Builds the light and dark themes for ImpulseStop.
abstract final class AppTheme {
  static ThemeData get light => _build(Brightness.light);

  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isLight = brightness == Brightness.light;

    final scheme = ColorScheme.fromSeed(
      seedColor: AppPalette.buttonPink,
      brightness: brightness,
      tertiary: AppPalette.primaryGreen,
    ).copyWith(
      primary: isLight ? AppPalette.buttonPink : null,
      onPrimary: isLight ? Colors.white : null,
      secondary: isLight ? AppPalette.dustyPink : null,
      surface: isLight ? AppPalette.pinkBackground : null,
      onSurface: isLight ? AppPalette.darkText : null,
      surfaceContainerLow: isLight ? AppPalette.cardWhite : null,
    );

    final rounded = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadii.medium),
    );

    return ThemeData(
      colorScheme: scheme,
      brightness: brightness,
      visualDensity: VisualDensity.standard,

      // Light pink application background.
      scaffoldBackgroundColor: isLight
          ? AppPalette.pinkBackground
          : scheme.surface,

      // Top navigation bar.
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: isLight
            ? AppPalette.pinkBackground
            : scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
      ),

      // White cards with rounded corners.
      cardTheme: CardThemeData(
        elevation: 2,
        color: isLight
            ? AppPalette.cardWhite
            : scheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        shape: rounded,
        margin: EdgeInsets.zero,
      ),

      // Pink filled buttons.
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          minimumSize: const Size(64, 48),
          shape: const StadiumBorder(),
        ),
      ),

      // Pink elevated buttons.
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          minimumSize: const Size(64, 48),
          elevation: 2,
          shape: const StadiumBorder(),
        ),
      ),

      // Pink outlined buttons.
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.primary,
          minimumSize: const Size(64, 48),
          shape: const StadiumBorder(),
          side: BorderSide(
            color: scheme.primary,
            width: 1.5,
          ),
        ),
      ),

      // Pink text buttons.
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: scheme.primary,
        ),
      ),

      // Pink floating action buttons.
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
      ),

      // Pink progress indicators.
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: AppPalette.dustyPink,
        linearTrackColor: isLight
            ? AppPalette.decorativePink
            : scheme.surfaceContainerHighest,
      ),

      // Bottom navigation.
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: isLight
            ? AppPalette.cardWhite
            : scheme.surface,
        indicatorColor: isLight
            ? AppPalette.decorativePink
            : scheme.secondaryContainer,
        elevation: 0,
      ),

      // Chips.
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.small),
        ),
      ),

      // Dialogs.
      dialogTheme: DialogThemeData(
        backgroundColor: isLight
            ? AppPalette.cardWhite
            : scheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.large),
        ),
      ),

      // Input fields.
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isLight
            ? AppPalette.cardWhite
            : scheme.surfaceContainerHighest.withValues(alpha: 0.5),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.small),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.small),
          borderSide: BorderSide(
            color: scheme.primary,
            width: 1.5,
          ),
        ),
      ),

      // Pink sliders.
      sliderTheme: SliderThemeData(
        activeTrackColor: AppPalette.dustyPink,
        thumbColor: scheme.primary,
        showValueIndicator: ShowValueIndicator.onDrag,
      ),
    );
  }
}
