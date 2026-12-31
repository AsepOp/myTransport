import 'package:material_ui/material_ui.dart';

/// Sleek OLED Dark (Uber / Apple Maps Dark inspired) & Clean Light Material 3 theme.
/// Defaults to OLED Dark with zero heavy card borders, crisp high-contrast white
/// primary actions, and semantic route/occupancy accents.
class AppTheme {
  AppTheme._();

  // Core OLED Dark tokens
  static const Color obsidian = Color(0xFF090B0E);
  static const Color sheetSurface = Color(0xFF12161C);
  static const Color elevatedSurface = Color(0xFF1A2029);
  static const Color hairline = Color(0xFF232A36);
  static const Color inkPrimary = Color(0xFFF8FAFC);
  static const Color inkSecondary = Color(0xFF8E9BAE);

  // Semantic transit accents
  static const Color liveEmerald = Color(0xFF10B981);
  static const Color warnAmber = Color(0xFFF59E0B);
  static const Color alertRed = Color(0xFFEF4444);
  static const Color routeCobalt = Color(0xFF38BDF8);

  /// Distinct, consistent line color for each UMT / Kuala Terengganu bus route.
  static Color colorForRoute(String routeNumber) {
    switch (routeNumber.toUpperCase()) {
      case 'T01':
        return liveEmerald;
      case 'T02':
        return warnAmber;
      case 'T03':
        return routeCobalt;
      case 'T04':
        return alertRed;
      default:
        return const Color(0xFFA78BFA);
    }
  }

  /// Dark OLED Google Maps style JSON (Apple Maps Dark / Uber inspired).
  static const String darkMapStyleJson = '''
[
  {"elementType":"geometry","stylers":[{"color":"#11161d"}]},
  {"elementType":"labels.text.stroke","stylers":[{"color":"#090b0e"}]},
  {"elementType":"labels.text.fill","stylers":[{"color":"#8e9bae"}]},
  {"featureType":"road","elementType":"geometry","stylers":[{"color":"#1f2733"}]},
  {"featureType":"road.highway","elementType":"geometry","stylers":[{"color":"#2b3647"}]},
  {"featureType":"road.highway","elementType":"labels.text.fill","stylers":[{"color":"#cbd5e1"}]},
  {"featureType":"water","elementType":"geometry","stylers":[{"color":"#071019"}]},
  {"featureType":"poi.park","elementType":"geometry","stylers":[{"color":"#0e1f1a"}]},
  {"featureType":"poi","elementType":"labels","stylers":[{"visibility":"off"}]},
  {"featureType":"transit","elementType":"geometry","stylers":[{"color":"#1b2430"}]}
]
''';

  static ThemeData dark() {
    const colorScheme = ColorScheme.dark(
      primary: liveEmerald,
      onPrimary: Color(0xFF042218),
      primaryContainer: Color(0xFF0D2E24),
      onPrimaryContainer: Color(0xFF6EE7B7),
      secondary: warnAmber,
      onSecondary: Color(0xFF1F1300),
      secondaryContainer: Color(0xFF2D210B),
      onSecondaryContainer: Color(0xFFFDE68A),
      error: alertRed,
      onError: Color(0xFF2A0707),
      errorContainer: Color(0xFF2C1215),
      onErrorContainer: Color(0xFFFCA5A5),
      surface: obsidian,
      onSurface: inkPrimary,
      onSurfaceVariant: inkSecondary,
      surfaceContainerLowest: obsidian,
      surfaceContainerLow: sheetSurface,
      surfaceContainer: sheetSurface,
      surfaceContainerHigh: elevatedSurface,
      surfaceContainerHighest: Color(0xFF222A36),
      outline: Color(0xFF333D4D),
      outlineVariant: hairline,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: obsidian,
      dividerColor: hairline,
      appBarTheme: const AppBarTheme(
        centerTitle: false,
        backgroundColor: obsidian,
        foregroundColor: inkPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        color: sheetSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: elevatedSurface,
        hintStyle: const TextStyle(color: inkSecondary),
        labelStyle: const TextStyle(color: inkSecondary),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: hairline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: inkPrimary, width: 1.4),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: inkPrimary,
          foregroundColor: obsidian,
          minimumSize: const Size.fromHeight(50),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: inkPrimary,
          side: const BorderSide(color: Color(0xFF2F3847)),
          minimumSize: const Size.fromHeight(50),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: const Color(0xFF0D1015),
        surfaceTintColor: Colors.transparent,
        indicatorColor: elevatedSurface,
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? inkPrimary : inkSecondary,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? inkPrimary : inkSecondary,
            size: 23,
          );
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: elevatedSurface,
        contentTextStyle: const TextStyle(color: inkPrimary),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: sheetSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      drawerTheme: const DrawerThemeData(
        backgroundColor: sheetSurface,
        surfaceTintColor: Colors.transparent,
      ),
    );
  }

  static ThemeData light() {
    const lightGround = Color(0xFFF6F7F9);
    const lightSurface = Color(0xFFFFFFFF);
    const lightInk = Color(0xFF0B0F17);
    const lightMuted = Color(0xFF5B6575);
    const lightLine = Color(0xFFE5E8EE);

    const colorScheme = ColorScheme.light(
      primary: Color(0xFF059669),
      onPrimary: Colors.white,
      primaryContainer: Color(0xFFD1FAE5),
      onPrimaryContainer: Color(0xFF064E3B),
      secondary: Color(0xFFD97706),
      onSecondary: Colors.white,
      secondaryContainer: Color(0xFFFEF3C7),
      onSecondaryContainer: Color(0xFF78350F),
      error: Color(0xFFDC2626),
      onError: Colors.white,
      errorContainer: Color(0xFFFEE2E2),
      onErrorContainer: Color(0xFF7F1D1D),
      surface: lightSurface,
      onSurface: lightInk,
      onSurfaceVariant: lightMuted,
      surfaceContainerLowest: lightGround,
      surfaceContainerLow: lightSurface,
      surfaceContainer: lightSurface,
      surfaceContainerHigh: Color(0xFFEEF1F5),
      surfaceContainerHighest: Color(0xFFE3E7EE),
      outline: Color(0xFFCBD2DD),
      outlineVariant: lightLine,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: lightGround,
      dividerColor: lightLine,
      appBarTheme: const AppBarTheme(
        centerTitle: false,
        backgroundColor: lightGround,
        foregroundColor: lightInk,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        color: lightSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFEEF1F5),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: lightInk, width: 1.4),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: lightInk,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(50),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: lightInk,
          side: const BorderSide(color: Color(0xFFD0D6E0)),
          minimumSize: const Size.fromHeight(50),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: lightSurface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: const Color(0xFFEEF1F5),
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? lightInk : lightMuted,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? lightInk : lightMuted,
            size: 23,
          );
        }),
      ),
    );
  }
}
