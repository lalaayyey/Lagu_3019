import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:katalog_lagu_3019/services/itunes_service.dart';

const String _successBody = '''
{
  "resultCount": 1,
  "results": [
    {
      "wrapperType": "track",
      "kind": "song",
      "trackId": 1440833098,
      "trackName": "Melukis Senja",
      "artistName": "Budi Doremi",
      "collectionName": "Melukis Senja - Single",
      "artworkUrl100": "https://is1-ssl.mzstatic.com/image/thumb/cover.jpg/100x100bb.jpg",
      "previewUrl": "https://audio-ssl.itunes.apple.com/preview.m4a",
      "primaryGenreName": "Pop",
      "releaseDate": "2020-07-10T07:00:00Z",
      "trackTimeMillis": 215000
    }
  ]
}
''';

void main() {
  group('ItunesService', () {
    test('mengirim parameter pencarian dan mengurai lagu', () async {
      late Uri capturedUri;
      final client = MockClient((request) async {
        capturedUri = request.url;
        return http.Response(
          _successBody,
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });
      final service = ItunesService(client: client);

      final result = await service.searchSongs(
        term: '  melukis  ',
        country: 'ID',
        limit: 20,
        offset: 0,
      );

      expect(capturedUri.host, 'itunes.apple.com');
      expect(capturedUri.queryParameters['term'], 'melukis');
      expect(capturedUri.queryParameters['country'], 'ID');
      expect(capturedUri.queryParameters['entity'], 'song');
      expect(capturedUri.queryParameters['limit'], '20');
      expect(capturedUri.queryParameters['offset'], '0');
      expect(result.term, 'melukis');
      expect(result.songs, hasLength(1));
      expect(result.songs.single.title, 'Melukis Senja');
      expect(result.songs.single.artworkUrl, contains('600x600bb'));
    });

    test('menolak kata kunci kosong tanpa memanggil jaringan', () {
      final client = MockClient((request) async {
        fail('jaringan tidak boleh dipanggil untuk kata kunci kosong');
      });
      final service = ItunesService(client: client);

      expect(
        () => service.searchSongs(
          term: '   ',
          country: 'ID',
          limit: 20,
          offset: 0,
        ),
        throwsA(
          isA<ItunesApiException>().having(
            (error) => error.message,
            'message',
            contains('tidak boleh kosong'),
          ),
        ),
      );
    });

    test('melempar pesan ramah saat status server bukan 200', () {
      final client = MockClient(
        (request) async => http.Response('oops', 500),
      );
      final service = ItunesService(client: client);

      expect(
        () => service.searchSongs(
          term: 'pop',
          country: 'ID',
          limit: 20,
          offset: 0,
        ),
        throwsA(
          isA<ItunesApiException>().having(
            (error) => error.message,
            'message',
            contains('status 500'),
          ),
        ),
      );
    });

    test('melempar pesan saat respons bukan JSON valid', () {
      final client = MockClient(
        (request) async => http.Response('bukan json', 200),
      );
      final service = ItunesService(client: client);

      expect(
        () => service.searchSongs(
          term: 'pop',
          country: 'ID',
          limit: 20,
          offset: 0,
        ),
        throwsA(isA<ItunesApiException>()),
      );
    });

    test('melempar pesan saat koneksi gagal', () {
      final client = MockClient((request) async {
        throw http.ClientException('offline');
      });
      final service = ItunesService(client: client);

      expect(
        () => service.searchSongs(
          term: 'pop',
          country: 'ID',
          limit: 20,
          offset: 0,
        ),
        throwsA(
          isA<ItunesApiException>().having(
            (error) => error.message,
            'message',
            contains('gagal'),
          ),
        ),
      );
    });

    test('mengembalikan daftar kosong saat results kosong', () async {
      final client = MockClient(
        (request) async => http.Response(
          jsonEncode({'resultCount': 0, 'results': []}),
          200,
        ),
      );
      final service = ItunesService(client: client);
      final result = await service.searchSongs(
        term: 'tidakadalagu',
        country: 'ID',
        limit: 20,
        offset: 0,
      );
      expect(result.songs, isEmpty);
    });
  });
}
