import 'package:katalog_lagu_3019/models/song.dart';
import 'package:katalog_lagu_3019/services/database_service.dart';
import 'package:katalog_lagu_3019/services/itunes_service.dart';

Song makeSong({
  int trackId = 1440833098,
  String title = 'Melukis Senja',
  String artist = 'Budi Doremi',
  String album = 'Melukis Senja - Single',
  String artworkUrl = '',
  String genre = 'Pop',
  DateTime? releaseDate,
  int durationMs = 215000,
}) {
  return Song(
    trackId: trackId,
    title: title,
    artist: artist,
    album: album,
    artworkUrl: artworkUrl,
    previewUrl: null,
    genre: genre,
    releaseDate: releaseDate ?? DateTime.utc(2020, 7, 10),
    durationMs: durationMs,
  );
}

class FakeItunesApi implements ItunesApi {
  FakeItunesApi({
    this.songs = const [],
    this.failuresBeforeSuccess = 0,
    this.error = const ItunesApiException('Tidak ada koneksi internet.'),
  });

  final List<Song> songs;
  int failuresBeforeSuccess;
  final ItunesApiException error;
  int calls = 0;

  @override
  Future<SearchResult> searchSongs({
    required String term,
    required String country,
    required int limit,
    required int offset,
  }) async {
    calls++;
    if (calls <= failuresBeforeSuccess) {
      throw error;
    }
    final page = offset == 0 ? songs : const <Song>[];
    return SearchResult(term: term, songs: page, offset: offset);
  }
}

class FakeDatabaseService extends DatabaseService {
  final List<Song> favorites = [];
  final Map<String, List<Song>> cache = {};
  int cacheWrites = 0;

  @override
  Future<List<Song>> loadFavorites() async => List.of(favorites);

  @override
  Future<void> addFavorite(Song song) async {
    favorites.removeWhere((item) => item.trackId == song.trackId);
    favorites.insert(0, song);
  }

  @override
  Future<void> removeFavorite(int trackId) async {
    favorites.removeWhere((item) => item.trackId == trackId);
  }

  @override
  Future<void> saveCachedSongs({
    required String term,
    required String country,
    required List<Song> songs,
  }) async {
    cacheWrites++;
    cache['$term|$country'] = List.of(songs);
  }

  @override
  Future<List<Song>> loadCachedSongs({
    required String term,
    required String country,
  }) async {
    return List.of(cache['$term|$country'] ?? const []);
  }
}
