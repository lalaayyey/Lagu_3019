import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:katalog_lagu_3019/pages/home_page.dart';
import 'package:katalog_lagu_3019/providers/favorites_provider.dart';
import 'package:katalog_lagu_3019/providers/settings_provider.dart';
import 'package:katalog_lagu_3019/providers/song_provider.dart';
import 'package:katalog_lagu_3019/services/settings_service.dart';
import 'package:katalog_lagu_3019/theme/app_theme.dart';
import 'package:katalog_lagu_3019/widgets/song_card.dart';
import 'package:katalog_lagu_3019/widgets/song_tile.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

Future<SettingsProvider> _settings() async {
  SharedPreferences.setMockInitialValues({
    'search_country': 'ID',
    'search_page_size': 20,
  });
  return SettingsProvider(await SettingsService.load());
}

Widget _buildApp({
  required FakeItunesApi api,
  required FakeDatabaseService db,
  required SettingsProvider settings,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<SettingsProvider>.value(value: settings),
      ChangeNotifierProvider(create: (_) => SongProvider(api, db)),
      ChangeNotifierProvider(create: (_) => FavoritesProvider(db)..load()),
    ],
    child: MaterialApp(
      theme: buildAppTheme(Brightness.light),
      home: const HomePage(),
    ),
  );
}

void main() {
  testWidgets('menampilkan hasil pencarian dan menandai favorit',
      (tester) async {
    final settings = await _settings();
    final api = FakeItunesApi(
      songs: [
        makeSong(title: 'Lagu Uji Satu'),
        makeSong(trackId: 2, title: 'Lagu Uji Dua'),
      ],
    );
    final db = FakeDatabaseService();

    await tester.pumpWidget(_buildApp(api: api, db: db, settings: settings));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Katalog Lagu 3019'), findsOneWidget);
    expect(find.text('Lagu Uji Satu'), findsOneWidget);
    expect(find.text('Lagu Uji Dua'), findsOneWidget);
    expect(api.calls, 1);

    await tester.tap(find.byIcon(Icons.favorite_border).first);
    await tester.pump();

    expect(db.favorites, hasLength(1));
  });

  testWidgets('menampilkan error lalu pulih setelah Coba Lagi',
      (tester) async {
    final settings = await _settings();
    final api = FakeItunesApi(
      songs: [makeSong(title: 'Pulih Setelah Retry')],
      failuresBeforeSuccess: 1,
    );
    final db = FakeDatabaseService();

    await tester.pumpWidget(_buildApp(api: api, db: db, settings: settings));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Gagal memuat data'), findsOneWidget);
    expect(find.text('Coba Lagi'), findsOneWidget);

    await tester.tap(find.text('Coba Lagi'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Pulih Setelah Retry'), findsOneWidget);
    expect(api.calls, 2);
  });

  testWidgets('menampilkan state kosong dengan saran kata kunci',
      (tester) async {
    final settings = await _settings();
    final api = FakeItunesApi(songs: const []);
    final db = FakeDatabaseService();

    await tester.pumpWidget(_buildApp(api: api, db: db, settings: settings));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Tidak ada lagu ditemukan'), findsOneWidget);
    expect(find.text('dangdut'), findsOneWidget);
  });

  testWidgets('menampilkan CacheBanner saat mode offline memakai cache SQLite',
      (tester) async {
    final settings = await _settings();
    final api = FakeItunesApi(failuresBeforeSuccess: 1);
    final db = FakeDatabaseService();
    db.cache['pop indonesia|ID'] = [
      makeSong(trackId: 50, title: 'Lagu Dari Cache'),
    ];

    await tester.pumpWidget(_buildApp(api: api, db: db, settings: settings));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Lagu Dari Cache'), findsOneWidget);
    expect(find.textContaining('Mode offline'), findsOneWidget);
  });

  testWidgets('menampilkan SongCard pada layar lebar dan SongTile pada layar sempit',
      (tester) async {
    final settings = await _settings();
    final api = FakeItunesApi(
      songs: [makeSong(trackId: 60, title: 'Lagu Responsif')],
    );
    final db = FakeDatabaseService();

    tester.view.physicalSize = const Size(900, 700);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_buildApp(api: api, db: db, settings: settings));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.byType(SongCard), findsOneWidget);
    expect(find.byType(SongTile), findsNothing);

    tester.view.physicalSize = const Size(400, 800);
    await tester.pumpAndSettle();

    expect(find.byType(SongTile), findsOneWidget);
    expect(find.byType(SongCard), findsNothing);
  });

  testWidgets('long-press pada lagu membuka bottom sheet aksi', (tester) async {
    final settings = await _settings();
    final api = FakeItunesApi(
      songs: [makeSong(trackId: 70, title: 'Lagu Aksi')],
    );
    final db = FakeDatabaseService();

    await tester.pumpWidget(_buildApp(api: api, db: db, settings: settings));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    await tester.longPress(find.text('Lagu Aksi'));
    await tester.pumpAndSettle();

    expect(find.text('Tambah ke favorit'), findsOneWidget);
    expect(find.text('Lihat detail lagu'), findsOneWidget);
  });

  testWidgets('tombol Acak dan bersihkan pencarian memuat lagu rekomendasi acak',
      (tester) async {
    final settings = await _settings();
    final api = FakeItunesApi(
      songs: [
        makeSong(trackId: 80, title: 'Lagu Acak 1'),
        makeSong(trackId: 81, title: 'Lagu Acak 2'),
      ],
    );
    final db = FakeDatabaseService();

    await tester.pumpWidget(_buildApp(api: api, db: db, settings: settings));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Acak'), findsOneWidget);
    expect(api.calls, 1);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(api.calls, 2);
    expect(find.text('Lagu Acak 1'), findsOneWidget);

    await tester.tap(find.text('Acak'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(api.calls, 3);
    expect(find.text('Lagu Acak 2'), findsOneWidget);
  });

  testWidgets('tombol toggle grid/list berganti tampilan dan subtitle API tidak tampil',
      (tester) async {
    final settings = await _settings();
    final api = FakeItunesApi(
      songs: [makeSong(trackId: 90, title: 'Lagu Grid')],
    );
    final db = FakeDatabaseService();

    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_buildApp(api: api, db: db, settings: settings));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('iTunes Search API'), findsNothing);
    expect(find.byType(SongTile), findsOneWidget);
    expect(find.byType(SongCard), findsNothing);

    await tester.tap(find.byTooltip('Tampilan grid'));
    await tester.pumpAndSettle();

    expect(find.byType(SongCard), findsOneWidget);
    expect(find.byType(SongTile), findsNothing);

    await tester.tap(find.byTooltip('Tampilan daftar'));
    await tester.pumpAndSettle();

    expect(find.byType(SongTile), findsOneWidget);
    expect(find.byType(SongCard), findsNothing);
  });
}
