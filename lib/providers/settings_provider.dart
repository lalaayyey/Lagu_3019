import 'package:flutter/material.dart';

import '../services/settings_service.dart';

class SettingsProvider extends ChangeNotifier {
  SettingsProvider(this._service)
      : _country = _service.country,
        _pageSize = _service.pageSize,
        _themeMode = _service.themeMode;

  final SettingsService _service;

  String _country;
  int _pageSize;
  ThemeMode _themeMode;

  String get country => _country;
  int get pageSize => _pageSize;
  ThemeMode get themeMode => _themeMode;

  Future<void> setCountry(String value) async {
    if (_country == value) return;
    _country = value;
    notifyListeners();
    await _service.setCountry(value);
  }

  Future<void> setPageSize(int value) async {
    if (_pageSize == value) return;
    _pageSize = value;
    notifyListeners();
    await _service.setPageSize(value);
  }

  Future<void> setThemeMode(ThemeMode value) async {
    if (_themeMode == value) return;
    _themeMode = value;
    notifyListeners();
    await _service.setThemeMode(value);
  }
}
