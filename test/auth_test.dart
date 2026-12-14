import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:katalog_lagu_3019/main.dart';
import 'package:katalog_lagu_3019/pages/login_page.dart';
import 'package:katalog_lagu_3019/pages/register_page.dart';
import 'package:katalog_lagu_3019/providers/auth_provider.dart';
import 'package:katalog_lagu_3019/providers/favorites_provider.dart';
import 'package:katalog_lagu_3019/providers/settings_provider.dart';
import 'package:katalog_lagu_3019/providers/song_provider.dart';
import 'package:katalog_lagu_3019/services/auth_service.dart';
import 'package:katalog_lagu_3019/services/settings_service.dart';
import 'package:katalog_lagu_3019/theme/app_theme.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

void main() {
  group('FirebaseAuthService error mapping', () {
    test('memetakan kode error Firebase ke pesan Bahasa Indonesia', () {
      expect(
        FirebaseAuthService.mapFirebaseAuthError('invalid-credential'),
        contains('Email atau password tidak sesuai'),
      );
      expect(
        FirebaseAuthService.mapFirebaseAuthError('email-already-in-use'),
        contains('sudah terdaftar'),
      );
      expect(
        FirebaseAuthService.mapFirebaseAuthError('weak-password'),
        contains('minimal 6 karakter'),
      );
      expect(
        FirebaseAuthService.mapFirebaseAuthError('network-request-failed'),
        contains('Tidak ada koneksi internet'),
      );
    });
  });

  group('AuthProvider', () {
    test('signIn, register, dan signOut memperbarui status autentikasi',
        () async {
      final api = FakeAuthApi();
      final auth = AuthProvider(api);
      addTearDown(() async {
        auth.dispose();
        await api.dispose();
      });

      final loginOk = await auth.signIn(
        email: 'adila@unand.ac.id',
        password: 'password123',
      );
      expect(loginOk, isTrue);
      expect(auth.status, AuthStatus.authenticated);
      expect(auth.user?.email, 'adila@unand.ac.id');

      await auth.signOut();
      expect(auth.status, AuthStatus.unauthenticated);
      expect(auth.user, isNull);

      final regOk = await auth.register(
        email: 'baru@unand.ac.id',
        password: 'password123',
        displayName: 'Bintang',
      );
      expect(regOk, isTrue);
      expect(auth.status, AuthStatus.authenticated);
      expect(auth.user?.displayName, 'Bintang');
    });

    test('menyimpan errorMessage ketika login gagal', () async {
      final api = FakeAuthApi(
        nextError: const AuthApiException('Email atau password tidak sesuai.'),
      );
      final auth = AuthProvider(api);
      addTearDown(() async {
        auth.dispose();
        await api.dispose();
      });

      final ok = await auth.signIn(email: 'salah@test.com', password: 'wrong');
      expect(ok, isFalse);
      expect(auth.errorMessage, 'Email atau password tidak sesuai.');
    });
  });

  group('LoginPage & RegisterPage', () {
    testWidgets('memvalidasi form kosong dan meneruskan email ke RegisterPage',
        (tester) async {
      final api = FakeAuthApi();
      final auth = AuthProvider(api);
      addTearDown(() async {
        auth.dispose();
        await api.dispose();
      });

      await tester.pumpWidget(
        ChangeNotifierProvider<AuthProvider>.value(
          value: auth,
          child: MaterialApp(
            theme: buildAppTheme(Brightness.light),
            home: const LoginPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Masuk'));
      await tester.pumpAndSettle();
      expect(find.text('Email wajib diisi.'), findsOneWidget);
      expect(find.text('Password wajib diisi.'), findsOneWidget);

      await tester.enterText(
        find.byType(TextFormField).first,
        'adila@unand.ac.id',
      );
      await tester.tap(find.text('Belum punya akun? Daftar sekarang'));
      await tester.pumpAndSettle();

      expect(find.byType(RegisterPage), findsOneWidget);
      expect(find.text('adila@unand.ac.id'), findsOneWidget);
    });

    testWidgets('AuthGate membuka HomePage setelah login berhasil',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final settings = SettingsProvider(await SettingsService.load());
      final api = FakeAuthApi();
      final auth = AuthProvider(api);
      final itunes = FakeItunesApi(songs: [makeSong(title: 'Lagu Terautentikasi')]);
      final db = FakeDatabaseService();
      addTearDown(() async {
        auth.dispose();
        await api.dispose();
      });

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: auth),
            ChangeNotifierProvider<SettingsProvider>.value(value: settings),
            ChangeNotifierProvider(create: (_) => SongProvider(itunes, db)),
            ChangeNotifierProvider(create: (_) => FavoritesProvider(db)..load()),
          ],
          child: MaterialApp(
            theme: buildAppTheme(Brightness.light),
            home: const AuthGate(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(LoginPage), findsOneWidget);

      await tester.enterText(
        find.byType(TextFormField).at(0),
        'adila@unand.ac.id',
      );
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'rahasia123',
      );
      await tester.tap(find.text('Masuk'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Lagu Terautentikasi'), findsOneWidget);
      expect(api.signInCalls, 1);
    });
  });
}
