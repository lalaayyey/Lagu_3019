import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/song.dart';

class DatabaseService {
  static const String _dbName = 'katalog_lagu_3019.db';
  static const int _dbVersion = 1;

  Database? _database;

  Future<void> init() async {
    final dbPath = await getDatabasesPath();
    _database = await openDatabase(
      p.join(dbPath, _dbName),
      version: _dbVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE favorites (
            track_id INTEGER PRIMARY KEY,
            title TEXT NOT NULL,
            artist TEXT NOT NULL,
            album TEXT,
            artwork_url TEXT,
            preview_url TEXT,
            genre TEXT,
            release_date TEXT,
            duration_ms INTEGER,
            saved_at INTEGER NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE cached_songs (
            track_id INTEGER PRIMARY KEY,
            term TEXT NOT NULL,
            country TEXT NOT NULL,
            position INTEGER NOT NULL,
            title TEXT NOT NULL,
            artist TEXT NOT NULL,
            album TEXT,
            artwork_url TEXT,
            preview_url TEXT,
            genre TEXT,
            release_date TEXT,
            duration_ms INTEGER,
            cached_at INTEGER NOT NULL
          )
        ''');
        await db.execute(
          'CREATE INDEX idx_cached_term ON cached_songs (term, country)',
        );
      },
    );
  }

  Database get _db {
    final db = _database;
    if (db == null) {
      throw StateError('DatabaseService.init() harus dipanggil lebih dulu.');
    }
    return db;
  }

  Future<List<Song>> loadFavorites() async {
    final rows = await _db.query('favorites', orderBy: 'saved_at DESC');
    return rows.map(Song.fromDbMap).toList();
  }

  Future<void> addFavorite(Song song) async {
    await _db.insert(
      'favorites',
      {
        ...song.toDbMap(),
        'saved_at': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> removeFavorite(int trackId) async {
    await _db.delete('favorites', where: 'track_id = ?', whereArgs: [trackId]);
  }

  Future<void> saveCachedSongs({
    required String term,
    required String country,
    required List<Song> songs,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await _db.transaction((txn) async {
      await txn.delete('cached_songs');
      for (var i = 0; i < songs.length; i++) {
        await txn.insert('cached_songs', {
          ...songs[i].toDbMap(),
          'term': term,
          'country': country,
          'position': i,
          'cached_at': now,
        });
      }
    });
  }

  Future<List<Song>> loadCachedSongs({
    required String term,
    required String country,
  }) async {
    final rows = await _db.query(
      'cached_songs',
      where: 'term = ? AND country = ?',
      whereArgs: [term, country],
      orderBy: 'position ASC',
    );
    return rows.map(Song.fromDbMap).toList();
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }
}
