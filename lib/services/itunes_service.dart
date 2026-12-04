import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/song.dart';

abstract class ItunesApi {
  Future<SearchResult> searchSongs({
    required String term,
    required String country,
    required int limit,
    required int offset,
  });
}

class ItunesApiException implements Exception {
  const ItunesApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ItunesService implements ItunesApi {
  ItunesService({http.Client? client}) : _client = client ?? http.Client();

  static const String baseUrl = 'https://itunes.apple.com/search';
  static const Duration _timeout = Duration(seconds: 12);

  final http.Client _client;

  @override
  Future<SearchResult> searchSongs({
    required String term,
    required String country,
    required int limit,
    required int offset,
  }) async {
    final trimmed = term.trim();
    if (trimmed.isEmpty) {
      throw const ItunesApiException(
        'Kata kunci pencarian tidak boleh kosong.',
      );
    }

    final uri = Uri.parse(baseUrl).replace(
      queryParameters: {
        'term': trimmed,
        'country': country,
        'media': 'music',
        'entity': 'song',
        'limit': '$limit',
        'offset': '$offset',
      },
    );

    try {
      final response = await _client.get(uri).timeout(_timeout);
      if (response.statusCode != 200) {
        throw ItunesApiException(
          'Server iTunes membalas status ${response.statusCode}. '
          'Coba lagi beberapa saat.',
        );
      }
      return _parseResponse(trimmed, offset, response.body);
    } on ItunesApiException {
      rethrow;
    } on TimeoutException {
      throw const ItunesApiException(
        'Permintaan ke iTunes melewati batas waktu. Periksa koneksi lalu coba lagi.',
      );
    } on SocketException {
      throw const ItunesApiException(
        'Tidak ada koneksi internet. Sambungkan perangkat ke jaringan lalu coba lagi.',
      );
    } on http.ClientException {
      throw const ItunesApiException(
        'Koneksi ke server iTunes gagal. Coba lagi beberapa saat.',
      );
    } on FormatException {
      throw const ItunesApiException(
        'Respons dari iTunes tidak dapat dibaca.',
      );
    }
  }

  SearchResult _parseResponse(String term, int offset, String body) {
    final decoded = jsonDecode(body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Bentuk respons tidak dikenal');
    }
    final rawResults = decoded['results'];
    if (rawResults is! List) {
      throw const FormatException('Daftar hasil tidak ditemukan');
    }
    final songs = rawResults
        .whereType<Map<String, dynamic>>()
        .map(Song.fromJson)
        .where((song) => song.trackId != 0)
        .toList();
    return SearchResult(term: term, songs: songs, offset: offset);
  }
}
