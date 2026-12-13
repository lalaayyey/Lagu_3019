import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:katalog_lagu_3019/pages/favorites_page.dart';
import 'package:katalog_lagu_3019/providers/favorites_provider.dart';
import 'package:katalog_lagu_3019/theme/app_theme.dart';
import 'package:provider/provider.dart';

import 'fakes.dart';

Widget _buildFavoritesApp(FavoritesProvider provider) {
  return ChangeNotifierProvider<FavoritesProvider>.value(
    value: provider,
    child: MaterialApp(
      theme: buildAppTheme(Brightness.light),
      home: const FavoritesPage(),
    ),
  );
}

void main() {
  testWidgets('menampilkan state kosong saat belum ada lagu favorit',
      (tester) async {
    final db = FakeDatabaseService();
    final provider = FavoritesProvider(db);
    await provider.load();

    await tester.pumpWidget(_buildFavoritesApp(provider));
    await tester.pumpAndSettle();

    expect(find.text('Favorit Saya'), findsOneWidget);
    expect(find.text('Belum ada lagu favorit'), findsOneWidget);
  });

  testWidgets('swipe kiri menghapus favorit dan Batalkan mengembalikannya',
      (tester) async {
    final db = FakeDatabaseService();
    final song = makeSong(trackId: 101, title: 'Sephia');
    db.favorites.add(song);

    final provider = FavoritesProvider(db);
    await provider.load();

    await tester.pumpWidget(_buildFavoritesApp(provider));
    await tester.pumpAndSettle();

    expect(find.text('Sephia'), findsOneWidget);

    await tester.drag(find.byType(Dismissible), const Offset(-500, 0));
    await tester.pumpAndSettle();

    expect(find.text('Sephia'), findsNothing);
    expect(find.text('Belum ada lagu favorit'), findsOneWidget);
    expect(find.text('"Sephia" dihapus dari favorit.'), findsOneWidget);
    expect(find.text('Batalkan'), findsOneWidget);
    expect(db.favorites, isEmpty);

    await tester.tap(find.text('Batalkan'));
    await tester.pumpAndSettle();

    expect(find.text('Sephia'), findsOneWidget);
    expect(provider.isFavorite(song.trackId), isTrue);
    expect(db.favorites, hasLength(1));
  });

  testWidgets('mengetuk ikon hati menghapus lagu dari daftar favorit',
      (tester) async {
    final db = FakeDatabaseService();
    db.favorites.addAll([
      makeSong(trackId: 201, title: 'Lagu Pertama'),
      makeSong(trackId: 202, title: 'Lagu Kedua'),
    ]);

    final provider = FavoritesProvider(db);
    await provider.load();

    await tester.pumpWidget(_buildFavoritesApp(provider));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.favorite).first);
    await tester.pumpAndSettle();

    expect(find.text('Lagu Pertama'), findsNothing);
    expect(find.text('Lagu Kedua'), findsOneWidget);
    expect(db.favorites, hasLength(1));
  });
}
