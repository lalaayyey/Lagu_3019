import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'pages/home_page.dart';
import 'providers/favorites_provider.dart';
import 'providers/settings_provider.dart';
import 'providers/song_provider.dart';
import 'services/database_service.dart';
import 'services/itunes_service.dart';
import 'services/settings_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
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
  });

  final DatabaseService database;
  final SettingsService settings;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<ItunesService>(create: (_) => ItunesService()),
        Provider<DatabaseService>.value(value: database),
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
      home: const HomePage(),
    );
  }
}
