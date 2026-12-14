import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../config/app_constants.dart';
import '../models/song.dart';
import '../services/database_service.dart';
import '../services/itunes_service.dart';

enum SongLoadStatus { initial, loading, success, empty, error }

class SongProvider extends ChangeNotifier {
  SongProvider(this._api, this._db, {Random? random})
      : _random = random ?? Random();

  static const String defaultTerm = AppConstants.defaultSearchTerm;

  final ItunesApi _api;
  final DatabaseService _db;
  final Random _random;

  SongLoadStatus _status = SongLoadStatus.initial;
  List<Song> _songs = const [];
  String _term = defaultTerm;
  String _country = AppConstants.defaultCountry;
  int _pageSize = AppConstants.defaultPageSize;
  bool _fromCache = false;
  bool _isRandomMode = false;
  String? _errorMessage;
  int _activeRequestId = 0;

  SongLoadStatus get status => _status;
  List<Song> get songs => List.unmodifiable(_songs);
  String get currentTerm => _term;
  String get country => _country;
  int get pageSize => _pageSize;
  bool get isFromCache => _fromCache;
  bool get isRandomMode => _isRandomMode;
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
    _isRandomMode = false;
    _errorMessage = null;

    if (_term.isEmpty) {
      _status = SongLoadStatus.empty;
      notifyListeners();
      return;
    }

    _status = SongLoadStatus.loading;
    notifyListeners();
    await _fetchSongs(requestId, shuffleResults: false);
  }

  Future<void> loadRandom({
    required String country,
    required int pageSize,
  }) async {
    final requestId = ++_activeRequestId;
    final topic = _pickRandomTopic();
    _term = topic;
    _country = country;
    _pageSize = pageSize;
    _songs = const [];
    _fromCache = false;
    _isRandomMode = true;
    _errorMessage = null;
    _status = SongLoadStatus.loading;
    notifyListeners();
    await _fetchSongs(requestId, shuffleResults: true);
  }

  String _pickRandomTopic() {
    const topics = AppConstants.randomTopics;
    if (topics.length <= 1) return topics.first;
    final candidates = _isRandomMode
        ? topics.where((item) => item != _term).toList()
        : topics;
    return candidates[_random.nextInt(candidates.length)];
  }

  Future<void> refresh() {
    if (_isRandomMode) {
      return loadRandom(country: _country, pageSize: _pageSize);
    }
    return search(term: _term, country: _country, pageSize: _pageSize);
  }

  Future<void> _fetchSongs(
    int requestId, {
    required bool shuffleResults,
  }) async {
    try {
      final result = await _api.searchSongs(
        term: _term,
        country: _country,
        limit: _pageSize,
      );
      if (requestId != _activeRequestId) return;
      final list = List<Song>.of(result.songs);
      if (shuffleResults) {
        list.shuffle(_random);
      }
      _songs = list;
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
        final list = List<Song>.of(cached);
        if (shuffleResults) {
          list.shuffle(_random);
        }
        _songs = list;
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
