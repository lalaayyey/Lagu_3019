import 'dart:async';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:katalog_lagu_3019/config/app_constants.dart';
import 'package:katalog_lagu_3019/models/song.dart';
import 'package:katalog_lagu_3019/providers/favorites_provider.dart';
import 'package:katalog_lagu_3019/providers/song_provider.dart';
import 'package:katalog_lagu_3019/services/itunes_service.dart';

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

    test('meneruskan jumlah lagu per halaman ke API', () async {
      final db = FakeDatabaseService();
      final api = FakeItunesApi(
        songs: [
          makeSong(),
          makeSong(trackId: 2, title: 'Dua'),
          makeSong(trackId: 3, title: 'Tiga'),
        ],
      );
      final provider = SongProvider(api, db);

      await provider.search(term: 'pop', country: 'ID', pageSize: 50);

      expect(api.calls, 1);
      expect(api.lastLimit, 50);
      expect(provider.songs, hasLength(3));
      expect(provider.status, SongLoadStatus.success);
    });

    test('mengabaikan respons pencarian lama saat pencarian baru lebih cepat',
        () async {
      final db = FakeDatabaseService();
      final slowCompleter = Completer<SearchResult>();
      final fastCompleter = Completer<SearchResult>();
      final api = _QueuedItunesApi([slowCompleter.future, fastCompleter.future]);
      final provider = SongProvider(api, db);

      final firstSearch =
          provider.search(term: 'lama', country: 'ID', pageSize: 20);
      final secondSearch =
          provider.search(term: 'baru', country: 'ID', pageSize: 20);

      fastCompleter.complete(
        SearchResult(
          term: 'baru',
          songs: [makeSong(trackId: 2, title: 'Hasil Baru')],
        ),
      );
      await secondSearch;

      slowCompleter.complete(
        SearchResult(
          term: 'lama',
          songs: [makeSong(trackId: 1, title: 'Hasil Lama')],
        ),
      );
      await firstSearch;

      expect(provider.currentTerm, 'baru');
      expect(provider.songs.single.title, 'Hasil Baru');
    });

    test('loadRandom memilih topik acak dan mengacak urutan lagu', () async {
      final db = FakeDatabaseService();
      final api = FakeItunesApi(
        songs: [
          makeSong(trackId: 1, title: 'Satu'),
          makeSong(trackId: 2, title: 'Dua'),
          makeSong(trackId: 3, title: 'Tiga'),
          makeSong(trackId: 4, title: 'Empat'),
        ],
      );
      final provider = SongProvider(api, db, random: Random(42));

      await provider.loadRandom(country: 'ID', pageSize: 50);

      expect(provider.isRandomMode, isTrue);
      expect(AppConstants.randomTopics, contains(provider.currentTerm));
      expect(provider.status, SongLoadStatus.success);
      expect(provider.songs, hasLength(4));
      expect(
        provider.songs.map((s) => s.trackId).toSet(),
        equals({1, 2, 3, 4}),
      );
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

    test('add tidak menggandakan lagu yang sama dan menaruh terbaru di atas',
        () async {
      final db = FakeDatabaseService();
      final provider = FavoritesProvider(db);
      await provider.load();
      final first = makeSong(trackId: 1, title: 'Pertama');
      final second = makeSong(trackId: 2, title: 'Kedua');

      await provider.add(first);
      await provider.add(second);
      expect(provider.songs.map((s) => s.trackId), [2, 1]);

      await provider.add(first);
      expect(provider.count, 2);
      expect(provider.songs.map((s) => s.trackId), [1, 2]);
      expect(db.favorites.map((s) => s.trackId), [1, 2]);
    });

    test('remove lalu add ulang (undo) mengembalikan favorit ke daftar dan DB',
        () async {
      final db = FakeDatabaseService();
      final provider = FavoritesProvider(db);
      final song = makeSong(trackId: 10, title: 'Lagu Undo');
      await provider.load();
      await provider.add(song);

      await provider.remove(song.trackId);
      expect(provider.isFavorite(song.trackId), isFalse);
      expect(provider.count, 0);
      expect(db.favorites, isEmpty);

      await provider.add(song);
      expect(provider.isFavorite(song.trackId), isTrue);
      expect(provider.count, 1);
      expect(provider.songs.single.title, 'Lagu Undo');
      expect(db.favorites, hasLength(1));
    });

    test('load membaca favorit awal dari database dan menandai selesai loading',
        () async {
      final db = FakeDatabaseService();
      db.favorites.addAll([
        makeSong(trackId: 20, title: 'Tersimpan 1'),
        makeSong(trackId: 21, title: 'Tersimpan 2'),
      ]);
      final provider = FavoritesProvider(db);
      expect(provider.isLoading, isTrue);

      await provider.load();

      expect(provider.isLoading, isFalse);
      expect(provider.count, 2);
      expect(provider.isFavorite(20), isTrue);
      expect(provider.isFavorite(21), isTrue);
    });

    test('remove dengan trackId yang tidak ada tidak memengaruhi favorit lain',
        () async {
      final db = FakeDatabaseService();
      final provider = FavoritesProvider(db);
      final song = makeSong(trackId: 30, title: 'Tetap Ada');
      await provider.load();
      await provider.add(song);

      await provider.remove(9999);

      expect(provider.count, 1);
      expect(provider.isFavorite(30), isTrue);
    });
  });
}

class _QueuedItunesApi implements ItunesApi {
  _QueuedItunesApi(this._responses);

  final List<Future<SearchResult>> _responses;
  int _index = 0;

  @override
  Future<SearchResult> searchSongs({
    required String term,
    required String country,
    required int limit,
  }) {
    return _responses[_index++];
  }
}
