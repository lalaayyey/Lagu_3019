import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:katalog_lagu_3019/config/app_constants.dart';
import 'package:katalog_lagu_3019/providers/settings_provider.dart';
import 'package:katalog_lagu_3019/services/settings_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('SettingsProvider', () {
    test('memakai nilai default saat SharedPreferences masih kosong', () async {
      SharedPreferences.setMockInitialValues({});
      final service = await SettingsService.load();
      final provider = SettingsProvider(service);

      expect(provider.country, AppConstants.defaultCountry);
      expect(provider.pageSize, AppConstants.defaultPageSize);
      expect(provider.themeMode, ThemeMode.system);
    });

    test('menyimpan perubahan negara, jumlah lagu, dan tema secara persisten',
        () async {
      SharedPreferences.setMockInitialValues({});
      final service = await SettingsService.load();
      final provider = SettingsProvider(service);

      var notifications = 0;
      provider.addListener(() => notifications++);

      await provider.setCountry('JP');
      await provider.setPageSize(100);
      await provider.setThemeMode(ThemeMode.dark);

      expect(provider.country, 'JP');
      expect(provider.pageSize, 100);
      expect(provider.themeMode, ThemeMode.dark);
      expect(notifications, 3);

      // Simulasi buka ulang aplikasi dengan membaca ulang dari SharedPreferences
      final reloadedService = await SettingsService.load();
      final reloadedProvider = SettingsProvider(reloadedService);

      expect(reloadedProvider.country, 'JP');
      expect(reloadedProvider.pageSize, 100);
      expect(reloadedProvider.themeMode, ThemeMode.dark);
    });

    test('tidak memanggil notifyListeners jika nilai yang disetel sama',
        () async {
      SharedPreferences.setMockInitialValues({
        SettingsService.countryKey: 'US',
        SettingsService.pageSizeKey: 30,
        SettingsService.themeModeKey: 'light',
      });
      final service = await SettingsService.load();
      final provider = SettingsProvider(service);

      var notifications = 0;
      provider.addListener(() => notifications++);

      await provider.setCountry('US');
      await provider.setPageSize(30);
      await provider.setThemeMode(ThemeMode.light);

      expect(notifications, 0);
    });

    test('nilai theme_mode tidak dikenal kembali ke ThemeMode.system',
        () async {
      SharedPreferences.setMockInitialValues({
        SettingsService.themeModeKey: 'unknown_mode',
      });
      final service = await SettingsService.load();
      final provider = SettingsProvider(service);

      expect(provider.themeMode, ThemeMode.system);
    });
  });
}
