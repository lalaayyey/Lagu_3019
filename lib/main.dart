import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'pages/home_page.dart';
import 'pages/login_page.dart';
import 'providers/auth_provider.dart';
import 'providers/favorites_provider.dart';
import 'providers/settings_provider.dart';
import 'providers/song_provider.dart';
import 'services/auth_service.dart';
import 'services/database_service.dart';
import 'services/itunes_service.dart';
import 'services/settings_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  final database = DatabaseService();
  await database.init();
  final settings = await SettingsService.load();

  runApp(KatalogLaguApp(database: database, settings: settings));
}

class KatalogLaguApp extends StatelessWidget {
  const KatalogLaguApp({
    super.key,
    required this.database,
    required this.settings,
    this.authApi,
  });

  final DatabaseService database;
  final SettingsService settings;
  final AuthApi? authApi;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AuthApi>(create: (_) => authApi ?? FirebaseAuthService()),
        Provider<ItunesService>(create: (_) => ItunesService()),
        Provider<DatabaseService>.value(value: database),
        ChangeNotifierProvider(
          create: (context) => AuthProvider(context.read<AuthApi>()),
        ),
        ChangeNotifierProvider(create: (_) => SettingsProvider(settings)),
        ChangeNotifierProvider(
          create: (context) =>
              SongProvider(context.read<ItunesService>(), database),
        ),
        ChangeNotifierProvider(
          create: (_) => FavoritesProvider(database)..load(),
        ),
      ],
      child: const _AppShell(),
    );
  }
}

class _AppShell extends StatelessWidget {
  const _AppShell();

  @override
  Widget build(BuildContext context) {
    final themeMode = context.select<SettingsProvider, ThemeMode>(
      (settings) => settings.themeMode,
    );
    return MaterialApp(
      title: 'Katalog Lagu 3019',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(Brightness.light),
      darkTheme: buildAppTheme(Brightness.dark),
      themeMode: themeMode,
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final status = context.select<AuthProvider, AuthStatus>(
      (auth) => auth.status,
    );
    switch (status) {
      case AuthStatus.unknown:
        return const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        );
      case AuthStatus.unauthenticated:
        return const LoginPage();
      case AuthStatus.authenticated:
        return const HomePage();
    }
  }
}
