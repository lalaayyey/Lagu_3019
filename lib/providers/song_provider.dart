import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/song.dart';
import '../services/database_service.dart';
import '../services/itunes_service.dart';

enum SongLoadStatus { initial, loading, loadingMore, success, empty, error }

class SongProvider extends ChangeNotifier {
  SongProvider(this._api, this._db);

  static const String defaultTerm = 'pop indonesia';

  final ItunesApi _api;
  final DatabaseService _db;

  SongLoadStatus _status = SongLoadStatus.initial;
  List<Song> _songs = const [];
  String _term = defaultTerm;
  String _country = 'ID';
  int _pageSize = 20;
  int _offset = 0;
  bool _hasMore = false;
  bool _fromCache = false;
  String? _errorMessage;
  String? _loadMoreError;

  SongLoadStatus get status => _status;
  List<Song> get songs => List.unmodifiable(_songs);
  String get currentTerm => _term;
  String get country => _country;
  bool get hasMore => _hasMore;
  bool get isFromCache => _fromCache;
  String? get errorMessage => _errorMessage;
  String? get loadMoreError => _loadMoreError;

  Future<void> search({
    required String term,
    required String country,
    required int pageSize,
  }) async {
    _term = term.trim();
    _country = country;
    _pageSize = pageSize;
    _offset = 0;
    _songs = const [];
    _hasMore = false;
    _fromCache = false;
    _errorMessage = null;
    _loadMoreError = null;

    if (_term.isEmpty) {
      _status = SongLoadStatus.empty;
      notifyListeners();
      return;
    }

    _status = SongLoadStatus.loading;
    notifyListeners();
    await _fetchFirstPage();
  }

  Future<void> refresh() {
    return search(term: _term, country: _country, pageSize: _pageSize);
  }

  Future<void> loadMore() async {
    if (!_hasMore ||
        _status == SongLoadStatus.loading ||
        _status == SongLoadStatus.loadingMore) {
      return;
    }
    _status = SongLoadStatus.loadingMore;
    _loadMoreError = null;
    notifyListeners();

    final nextOffset = _offset + _pageSize;
    try {
      final result = await _api.searchSongs(
        term: _term,
        country: _country,
        limit: _pageSize,
        offset: nextOffset,
      );
      _offset = nextOffset;
      _songs = [..._songs, ...result.songs];
      _hasMore = result.songs.length >= _pageSize;
      _status = SongLoadStatus.success;
    } on ItunesApiException catch (error) {
      _status = SongLoadStatus.success;
      _loadMoreError = error.message;
    } finally {
      notifyListeners();
    }
  }

  void clearLoadMoreError() {
    _loadMoreError = null;
  }

  Future<void> _fetchFirstPage() async {
    try {
      final result = await _api.searchSongs(
        term: _term,
        country: _country,
        limit: _pageSize,
        offset: 0,
      );
      _songs = result.songs;
      _hasMore = result.songs.length >= _pageSize;
      _status =
          _songs.isEmpty ? SongLoadStatus.empty : SongLoadStatus.success;
      _fromCache = false;
      _errorMessage = null;
      if (_songs.isNotEmpty) {
        unawaited(_saveCacheSilently());
      }
    } on ItunesApiException catch (error) {
      final cached = await _loadCacheSilently();
      if (cached.isEmpty) {
        _status = SongLoadStatus.error;
        _errorMessage = error.message;
      } else {
        _songs = cached;
        _hasMore = false;
        _status = SongLoadStatus.success;
        _fromCache = true;
        _errorMessage = error.message;
      }
    } finally {
      notifyListeners();
    }
  }

  Future<void> _saveCacheSilently() async {
    try {
      await _db.saveCachedSongs(
        term: _term,
        country: _country,
        songs: _songs,
      );
    } catch (_) {
      // Cache bersifat opsional; kegagalan penyimpanan tidak boleh
      // mengganggu alur pencarian utama.
    }
  }

  Future<List<Song>> _loadCacheSilently() async {
    try {
      return await _db.loadCachedSongs(term: _term, country: _country);
    } catch (_) {
      return const [];
    }
  }
}
