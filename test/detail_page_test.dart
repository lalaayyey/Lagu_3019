import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:katalog_lagu_3019/models/song.dart';
import 'package:katalog_lagu_3019/pages/detail_page.dart';
import 'package:katalog_lagu_3019/providers/favorites_provider.dart';
import 'package:katalog_lagu_3019/theme/app_theme.dart';
import 'package:provider/provider.dart';

import 'fakes.dart';

Widget _buildDetailApp({
  required Song song,
  required FavoritesProvider favorites,
}) {
  return ChangeNotifierProvider<FavoritesProvider>.value(
    value: favorites,
    child: MaterialApp(
      theme: buildAppTheme(Brightness.light),
      home: DetailPage(song: song),
    ),
  );
}

void main() {
  testWidgets('menampilkan informasi lagu lengkap dan Hero tag yang sesuai',
      (tester) async {
    final db = FakeDatabaseService();
    final favorites = FavoritesProvider(db);
    await favorites.load();
    final song = makeSong(
      trackId: 777,
      title: 'Kangen',
      artist: 'Dewa 19',
      album: 'Dewa 19',
      genre: 'Rock',
      releaseDate: DateTime.utc(1992, 10, 1),
      durationMs: 312000,
    );

    await tester.pumpWidget(_buildDetailApp(song: song, favorites: favorites));
    await tester.pumpAndSettle();

    expect(find.text('Detail Lagu'), findsOneWidget);
    expect(find.text('Kangen'), findsOneWidget);
    expect(find.text('Dewa 19'), findsWidgets);
    expect(find.text('Rock'), findsOneWidget);
    expect(find.text('777'), findsOneWidget);
    expect(find.text('Simpan ke Favorit'), findsOneWidget);

    final hero = tester.widget<Hero>(find.byType(Hero));
    expect(hero.tag, 'artwork-777');
  });

  testWidgets('tombol favorit di DetailPage menyimpan lalu menghapus lagu',
      (tester) async {
    final db = FakeDatabaseService();
    final favorites = FavoritesProvider(db);
    await favorites.load();
    final song = makeSong(trackId: 888, title: 'Dan');

    await tester.pumpWidget(_buildDetailApp(song: song, favorites: favorites));
    await tester.pumpAndSettle();

    final saveButton = find.text('Simpan ke Favorit');
    await tester.ensureVisible(saveButton);
    await tester.pumpAndSettle();
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    expect(find.text('Hapus dari Favorit'), findsOneWidget);
    expect(favorites.isFavorite(888), isTrue);
    expect(db.favorites, hasLength(1));

    final removeButton = find.text('Hapus dari Favorit');
    await tester.ensureVisible(removeButton);
    await tester.pumpAndSettle();
    await tester.tap(removeButton);
    await tester.pumpAndSettle();

    expect(find.text('Simpan ke Favorit'), findsOneWidget);
    expect(favorites.isFavorite(888), isFalse);
    expect(db.favorites, isEmpty);
  });
}
