import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_constants.dart';

class SettingsService {
  SettingsService._(this._prefs);

  static const String countryKey = 'search_country';
  static const String pageSizeKey = 'search_page_size';
  static const String themeModeKey = 'theme_mode';

  final SharedPreferences _prefs;

  static Future<SettingsService> load() async {
    return SettingsService._(await SharedPreferences.getInstance());
  }

  String get country =>
      _prefs.getString(countryKey) ?? AppConstants.defaultCountry;

  Future<void> setCountry(String value) => _prefs.setString(countryKey, value);

  int get pageSize =>
      _prefs.getInt(pageSizeKey) ?? AppConstants.defaultPageSize;

  Future<void> setPageSize(int value) => _prefs.setInt(pageSizeKey, value);

  ThemeMode get themeMode {
    switch (_prefs.getString(themeModeKey)) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  Future<void> setThemeMode(ThemeMode mode) {
    return _prefs.setString(themeModeKey, mode.name);
  }
}
