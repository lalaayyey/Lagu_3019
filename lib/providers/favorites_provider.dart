import 'package:flutter/foundation.dart';

import '../models/song.dart';
import '../services/database_service.dart';

class FavoritesProvider extends ChangeNotifier {
  FavoritesProvider(this._db);

  final DatabaseService _db;

  List<Song> _songs = const [];
  Set<int> _ids = const {};
  bool _isLoading = true;

  List<Song> get songs => List.unmodifiable(_songs);
  bool get isLoading => _isLoading;
  int get count => _songs.length;

  bool isFavorite(int trackId) => _ids.contains(trackId);

  Future<void> load() async {
    final favorites = await _db.loadFavorites();
    _songs = favorites;
    _ids = favorites.map((song) => song.trackId).toSet();
    _isLoading = false;
    notifyListeners();
  }

  Future<void> toggle(Song song) async {
    if (isFavorite(song.trackId)) {
      await remove(song.trackId);
    } else {
      await add(song);
    }
  }

  Future<void> add(Song song) async {
    _ids = {..._ids, song.trackId};
    _songs = [song, ..._songs.where((item) => item.trackId != song.trackId)];
    notifyListeners();
    await _db.addFavorite(song);
  }

  Future<void> remove(int trackId) async {
    _ids = {..._ids}..remove(trackId);
    _songs = _songs.where((song) => song.trackId != trackId).toList();
    notifyListeners();
    await _db.removeFavorite(trackId);
  }
}
