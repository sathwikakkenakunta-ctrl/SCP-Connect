import 'package:flutter/material.dart';

class AppSettingsController extends ChangeNotifier {
  static final AppSettingsController instance = AppSettingsController._();

  AppSettingsController._();

  bool _darkMode = false;
  String _fontFamily = AppFontOption.options.first.family;
  double _textScale = 1.0;

  bool get darkMode => _darkMode;
  ThemeMode get themeMode => _darkMode ? ThemeMode.dark : ThemeMode.light;
  String get fontFamily => _fontFamily;
  double get textScale => _textScale;

  void setDarkMode(bool value) {
    if (_darkMode == value) return;
    _darkMode = value;
    notifyListeners();
  }

  void setFontFamily(String value) {
    if (_fontFamily == value) return;
    _fontFamily = value;
    notifyListeners();
  }

  void setTextScale(double value) {
    final nextValue = value.clamp(0.85, 1.35).toDouble();
    if (_textScale == nextValue) return;
    _textScale = nextValue;
    notifyListeners();
  }
}

class AppFontOption {
  final String label;
  final String family;

  const AppFontOption(this.label, this.family);

  static const List<AppFontOption> options = [
    AppFontOption("Roboto", "Roboto"),
    AppFontOption("Arial", "Arial"),
    AppFontOption("Verdana", "Verdana"),
    AppFontOption("Tahoma", "Tahoma"),
    AppFontOption("Trebuchet", "Trebuchet MS"),
    AppFontOption("Georgia", "Georgia"),
    AppFontOption("Times", "Times New Roman"),
    AppFontOption("Courier", "Courier New"),
    AppFontOption("Consolas", "Consolas"),
    AppFontOption("Cambria", "Cambria"),
    AppFontOption("Calibri", "Calibri"),
    AppFontOption("Segoe UI", "Segoe UI"),
    AppFontOption("Serif", "serif"),
    AppFontOption("Sans Serif", "sans-serif"),
    AppFontOption("Monospace", "monospace"),
  ];
}
