// AI-assisted: Google Antigravity (Gemini), see AI Log #2
import 'package:material_ui/material_ui.dart';

/// Manages OLED Dark (default) and Clean Light theme preference.
class ThemeProvider extends ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.dark;

  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;

  void toggleTheme(bool enableDark) {
    _themeMode = enableDark ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
  }
}
