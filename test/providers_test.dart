import 'package:flutter_test/flutter_test.dart';
import 'package:katalog_lagu_3019/providers/favorites_provider.dart';
import 'package:katalog_lagu_3019/providers/song_provider.dart';

import 'fakes.dart';

void main() {
  group('SongProvider', () {
    test('memuat hasil pencarian dan menulis cache', () async {
      final db = FakeDatabaseService();
      final api = FakeItunesApi(
        songs: [makeSong(), makeSong(trackId: 2, title: 'Lagu Dua')],
      );
      final provider = SongProvider(api, db);

      await provider.search(term: 'pop indonesia', country: 'ID', pageSize: 20);

      expect(provider.status, SongLoadStatus.success);
      expect(provider.songs, hasLength(2));
      expect(provider.isFromCache, isFalse);
      expect(db.cacheWrites, 1);
    });

    test('memakai cache lokal saat API tidak dapat diakses', () async {
      final db = FakeDatabaseService();
      db.cache['pop indonesia|ID'] = [makeSong(title: 'Dari Cache')];
      final api = FakeItunesApi(failuresBeforeSuccess: 1);
      final provider = SongProvider(api, db);

      await provider.search(term: 'pop indonesia', country: 'ID', pageSize: 20);

      expect(provider.status, SongLoadStatus.success);
      expect(provider.isFromCache, isTrue);
      expect(provider.songs.single.title, 'Dari Cache');
      expect(provider.errorMessage, isNotNull);
    });

    test('menampilkan error saat API gagal dan cache kosong', () async {
      final db = FakeDatabaseService();
      final api = FakeItunesApi(failuresBeforeSuccess: 1);
      final provider = SongProvider(api, db);

      await provider.search(term: 'tidak ada', country: 'ID', pageSize: 20);

      expect(provider.status, SongLoadStatus.error);
      expect(provider.errorMessage, contains('Tidak ada koneksi internet'));
    });

    test('status kosong saat API tidak menemukan lagu', () async {
      final db = FakeDatabaseService();
      final api = FakeItunesApi(songs: const []);
      final provider = SongProvider(api, db);

      await provider.search(term: 'xyz', country: 'ID', pageSize: 20);

      expect(provider.status, SongLoadStatus.empty);
      expect(provider.songs, isEmpty);
    });

    test('loadMore meminta halaman berikutnya', () async {
      final db = FakeDatabaseService();
      final api = FakeItunesApi(
        songs: [
          makeSong(),
          makeSong(trackId: 2, title: 'Dua'),
          makeSong(trackId: 3, title: 'Tiga'),
        ],
      );
      final provider = SongProvider(api, db);

      await provider.search(term: 'pop', country: 'ID', pageSize: 2);
      expect(provider.hasMore, isTrue);

      await provider.loadMore();

      expect(api.calls, 2);
      expect(provider.status, SongLoadStatus.success);
      expect(provider.hasMore, isFalse);
    });
  });

  group('FavoritesProvider', () {
    test('toggle menambah lalu menghapus favorit dari penyimpanan', () async {
      final db = FakeDatabaseService();
      final provider = FavoritesProvider(db);
      await provider.load();
      final song = makeSong();

      await provider.toggle(song);
      expect(provider.isFavorite(song.trackId), isTrue);
      expect(provider.count, 1);
      expect(db.favorites, hasLength(1));

      await provider.toggle(song);
      expect(provider.isFavorite(song.trackId), isFalse);
      expect(provider.songs, isEmpty);
      expect(db.favorites, isEmpty);
    });
  });
}
