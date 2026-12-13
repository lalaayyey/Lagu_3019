import 'dart:async';

import 'package:flutter/foundation.dart';

import '../config/app_constants.dart';
import '../models/song.dart';
import '../services/database_service.dart';
import '../services/itunes_service.dart';

enum SongLoadStatus { initial, loading, success, empty, error }

class SongProvider extends ChangeNotifier {
  SongProvider(this._api, this._db);

  static const String defaultTerm = AppConstants.defaultSearchTerm;

  final ItunesApi _api;
  final DatabaseService _db;

  SongLoadStatus _status = SongLoadStatus.initial;
  List<Song> _songs = const [];
  String _term = defaultTerm;
  String _country = AppConstants.defaultCountry;
  int _pageSize = AppConstants.defaultPageSize;
  bool _fromCache = false;
  String? _errorMessage;
  int _activeRequestId = 0;

  SongLoadStatus get status => _status;
  List<Song> get songs => List.unmodifiable(_songs);
  String get currentTerm => _term;
  String get country => _country;
  int get pageSize => _pageSize;
  bool get isFromCache => _fromCache;
  String? get errorMessage => _errorMessage;

  Future<void> search({
    required String term,
    required String country,
    required int pageSize,
  }) async {
    final requestId = ++_activeRequestId;
    _term = term.trim();
    _country = country;
    _pageSize = pageSize;
    _songs = const [];
    _fromCache = false;
    _errorMessage = null;

    if (_term.isEmpty) {
      _status = SongLoadStatus.empty;
      notifyListeners();
      return;
    }

    _status = SongLoadStatus.loading;
    notifyListeners();
    await _fetchSongs(requestId);
  }

  Future<void> refresh() {
    return search(term: _term, country: _country, pageSize: _pageSize);
  }

  Future<void> _fetchSongs(int requestId) async {
    try {
      final result = await _api.searchSongs(
        term: _term,
        country: _country,
        limit: _pageSize,
      );
      if (requestId != _activeRequestId) return;
      _songs = result.songs;
      _status =
          _songs.isEmpty ? SongLoadStatus.empty : SongLoadStatus.success;
      _fromCache = false;
      _errorMessage = null;
      if (_songs.isNotEmpty) {
        unawaited(_saveCacheSilently());
      }
      notifyListeners();
    } on ItunesApiException catch (error) {
      if (requestId != _activeRequestId) return;
      final cached = await _loadCacheSilently();
      if (requestId != _activeRequestId) return;
      if (cached.isEmpty) {
        _status = SongLoadStatus.error;
        _errorMessage = error.message;
      } else {
        _songs = cached;
        _status = SongLoadStatus.success;
        _fromCache = true;
        _errorMessage = error.message;
      }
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
