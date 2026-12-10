import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeProvider extends ChangeNotifier {
  static const String _storageKey = 'comunisafe.theme';
  bool _isDark = false;
  bool _isReady = false;

  bool get isDark => _isDark;
  bool get isReady => _isReady;

  ThemeProvider() {
    _hydrateTheme();
  }

  Future<void> _hydrateTheme() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_storageKey);
      if (saved == 'dark') {
        _isDark = true;
      } else {
        _isDark = false;
      }
    } catch (_) {
      // Ignorar errores
    } finally {
      _isReady = true;
      notifyListeners();
    }
  }

  Future<void> toggleTheme() async {
    _isDark = !_isDark;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_storageKey, _isDark ? 'dark' : 'light');
    } catch (_) {}
  }
}
