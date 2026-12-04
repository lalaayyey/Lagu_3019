import 'package:flutter_test/flutter_test.dart';
import 'package:katalog_lagu_3019/models/song.dart';

void main() {
  group('Song.fromJson', () {
    test('mengurai field utama dari respons iTunes', () {
      final song = Song.fromJson({
        'trackId': 1440833098,
        'trackName': 'Melukis Senja',
        'artistName': 'Budi Doremi',
        'collectionName': 'Melukis Senja - Single',
        'artworkUrl100':
            'https://is1-ssl.mzstatic.com/image/thumb/cover.jpg/100x100bb.jpg',
        'previewUrl': 'https://audio-ssl.itunes.apple.com/preview.m4a',
        'primaryGenreName': 'Pop',
        'releaseDate': '2020-07-10T07:00:00Z',
        'trackTimeMillis': 215000,
      });

      expect(song.trackId, 1440833098);
      expect(song.title, 'Melukis Senja');
      expect(song.artist, 'Budi Doremi');
      expect(song.album, 'Melukis Senja - Single');
      expect(song.genre, 'Pop');
      expect(song.durationMs, 215000);
      expect(song.releaseYear, '2020');
      expect(song.releaseDateLabel, '10 Jul 2020');
    });

    test('menaikkan resolusi sampul dari 100px ke 600px', () {
      expect(
        Song.upgradeArtwork(
          'https://is1-ssl.mzstatic.com/image/thumb/cover.jpg/100x100bb.jpg',
        ),
        'https://is1-ssl.mzstatic.com/image/thumb/cover.jpg/600x600bb.jpg',
      );
      expect(Song.upgradeArtwork(''), '');
    });

    test('memberi nilai aman saat field opsional tidak ada', () {
      final song = Song.fromJson({'trackId': 1});
      expect(song.title, 'Tanpa judul');
      expect(song.artist, 'Artis tidak diketahui');
      expect(song.album, '-');
      expect(song.durationLabel, '-');
      expect(song.releaseDateLabel, '-');
      expect(song.releaseYear, '-');
    });

    test('memformat durasi menjadi menit:detik', () {
      final song = Song.fromJson({'trackId': 2, 'trackTimeMillis': 754000});
      expect(song.durationLabel, '12:34');
    });

    test('mengembalikan objek yang sama saat melewati SQLite', () {
      final song = Song.fromJson({
        'trackId': 7,
        'trackName': 'Judul',
        'artistName': 'Artis',
        'trackTimeMillis': 61000,
      });
      final restored = Song.fromDbMap(song.toDbMap());
      expect(restored.trackId, song.trackId);
      expect(restored.title, song.title);
      expect(restored.artist, song.artist);
      expect(restored.durationLabel, '1:01');
    });
  });
}
