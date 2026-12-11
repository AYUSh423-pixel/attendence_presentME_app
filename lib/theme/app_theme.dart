import 'package:material_ui/material_ui.dart';

class AppTheme {
  const AppTheme._();

  // Superlist-inspired Obsidian & Electric Lime palette (dashboard + auth)
  static const Color obsidian = Color(0xFF0E0F0D);
  static const Color cardDark = Color(0xFF1A1B18);
  static const Color inputDark = Color(0xFF252622);
  static const Color borderDark = Color(0xFF2F312B);
  static const Color lime = Color(0xFFE2F14C);
  static const Color muted = Color(0xFF8C9088);

  // Editorial landing page constants
  static const Color brand = Color(0xFF2563C9);
  static const Color brandDeep = Color(0xFF0F2F63);
  static const Color brandLight = Color(0xFF5790E6);
  static const Color accentTeal = Color(0xFF0B6E97);
  static const Color surfaceOffWhite = Color(0xFFF4F4F4);
  static const Color ink = Color(0xFF0A0A0A);
  static const Color inkSoft = Color(0xFF717784);
  static const Color ghost = Color(0xFFD7DAE1);
  static const Color hairline = Color(0xFFE6E8EC);

  static ThemeData light() => dark();

  static ThemeData dark() {
    const scheme = ColorScheme.dark(
      primary: lime,
      onPrimary: obsidian,
      primaryContainer: Color(0xFF2A2E14),
      onPrimaryContainer: lime,
      secondary: lime,
      onSecondary: obsidian,
      secondaryContainer: cardDark,
      onSecondaryContainer: Colors.white,
      tertiary: Color(0xFFA7B82B),
      onTertiary: obsidian,
      surface: obsidian,
      onSurface: Colors.white,
      surfaceContainerLowest: obsidian,
      surfaceContainerLow: cardDark,
      surfaceContainer: cardDark,
      surfaceContainerHigh: inputDark,
      surfaceContainerHighest: inputDark,
      onSurfaceVariant: muted,
      outline: borderDark,
      outlineVariant: borderDark,
      error: Color(0xFFFF6B6B),
      onError: obsidian,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: obsidian,
      appBarTheme: const AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: obsidian,
        foregroundColor: Colors.white,
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: cardDark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: borderDark),
        ),
        margin: const EdgeInsets.symmetric(vertical: 6),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: inputDark,
        labelStyle: const TextStyle(color: muted),
        hintStyle: const TextStyle(color: muted),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: borderDark),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: lime, width: 1.4),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: borderDark),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          backgroundColor: lime,
          foregroundColor: obsidian,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          foregroundColor: Colors.white,
          side: const BorderSide(color: borderDark),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: cardDark,
        indicatorColor: lime.withValues(alpha: 0.18),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: lime);
          }
          return const IconThemeData(color: muted);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(
              color: lime,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            );
          }
          return const TextStyle(color: muted, fontSize: 12);
        }),
      ),
    );
  }
}
