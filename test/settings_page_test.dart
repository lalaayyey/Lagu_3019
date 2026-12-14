import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:katalog_lagu_3019/pages/settings_page.dart';
import 'package:katalog_lagu_3019/providers/auth_provider.dart';
import 'package:katalog_lagu_3019/providers/settings_provider.dart';
import 'package:katalog_lagu_3019/services/auth_service.dart';
import 'package:katalog_lagu_3019/services/settings_service.dart';
import 'package:katalog_lagu_3019/theme/app_theme.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

Future<SettingsProvider> _createSettings([
  Map<String, Object> initial = const {},
]) async {
  SharedPreferences.setMockInitialValues(initial);
  return SettingsProvider(await SettingsService.load());
}

Widget _buildSettingsApp(
  SettingsProvider settings, {
  AuthProvider? auth,
}) {
  final authProvider = auth ??
      AuthProvider(
        FakeAuthApi(
          initialUser: const AppUser(
            uid: 'uid-1',
            email: 'adila@unand.ac.id',
            displayName: 'Adila',
          ),
        ),
      );
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<SettingsProvider>.value(value: settings),
      ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
    ],
    child: MaterialApp(
      theme: buildAppTheme(Brightness.light),
      home: const SettingsPage(),
    ),
  );
}

void main() {
  testWidgets('menampilkan pengaturan awal dan identitas aplikasi',
      (tester) async {
    final settings = await _createSettings();

    await tester.pumpWidget(_buildSettingsApp(settings));
    await tester.pumpAndSettle();

    expect(find.text('Pengaturan & Profil'), findsOneWidget);
    expect(find.text('Indonesia'), findsOneWidget);
    expect(find.text('50 lagu per pencarian'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('2411533019'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Katalog Lagu 3019'), findsOneWidget);
    expect(find.text('2411533019'), findsOneWidget);
  });

  testWidgets('mengubah tema lewat SegmentedButton memperbarui SettingsProvider',
      (tester) async {
    final settings = await _createSettings();

    await tester.pumpWidget(_buildSettingsApp(settings));
    await tester.pumpAndSettle();

    expect(settings.themeMode, ThemeMode.system);

    await tester.tap(find.text('Gelap'));
    await tester.pumpAndSettle();
    expect(settings.themeMode, ThemeMode.dark);

    await tester.tap(find.text('Terang'));
    await tester.pumpAndSettle();
    expect(settings.themeMode, ThemeMode.light);
  });

  testWidgets('mengubah negara dan jumlah lagu lewat dropdown', (tester) async {
    final settings = await _createSettings();

    await tester.pumpWidget(_buildSettingsApp(settings));
    await tester.pumpAndSettle();

    await tester.tap(find.text('ID'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('JP').last);
    await tester.pumpAndSettle();

    expect(settings.country, 'JP');
    expect(find.text('Jepang'), findsOneWidget);

    await tester.tap(find.text('50'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('100').last);
    await tester.pumpAndSettle();

    expect(settings.pageSize, 100);
    expect(find.text('100 lagu per pencarian'), findsOneWidget);
  });
}
