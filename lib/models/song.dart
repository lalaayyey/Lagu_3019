class Song {
  const Song({
    required this.trackId,
    required this.title,
    required this.artist,
    required this.album,
    required this.artworkUrl,
    required this.previewUrl,
    required this.genre,
    required this.releaseDate,
    required this.durationMs,
  });

  final int trackId;
  final String title;
  final String artist;
  final String album;
  final String artworkUrl;
  final String? previewUrl;
  final String genre;
  final DateTime? releaseDate;
  final int durationMs;

  factory Song.fromJson(Map<String, dynamic> json) {
    final artwork = (json['artworkUrl600'] as String?) ??
        upgradeArtwork((json['artworkUrl100'] as String?) ?? '');
    return Song(
      trackId: (json['trackId'] as num?)?.toInt() ?? 0,
      title: (json['trackName'] as String?)?.trim().isNotEmpty == true
          ? (json['trackName'] as String).trim()
          : 'Tanpa judul',
      artist: (json['artistName'] as String?)?.trim().isNotEmpty == true
          ? (json['artistName'] as String).trim()
          : 'Artis tidak diketahui',
      album: (json['collectionName'] as String?) ?? '-',
      artworkUrl: artwork,
      previewUrl: json['previewUrl'] as String?,
      genre: (json['primaryGenreName'] as String?) ?? 'Musik',
      releaseDate: DateTime.tryParse(json['releaseDate'] as String? ?? ''),
      durationMs: (json['trackTimeMillis'] as num?)?.toInt() ?? 0,
    );
  }

  factory Song.fromDbMap(Map<String, Object?> map) {
    return Song(
      trackId: map['track_id'] as int,
      title: map['title'] as String,
      artist: map['artist'] as String,
      album: (map['album'] as String?) ?? '-',
      artworkUrl: (map['artwork_url'] as String?) ?? '',
      previewUrl: map['preview_url'] as String?,
      genre: (map['genre'] as String?) ?? 'Musik',
      releaseDate: DateTime.tryParse((map['release_date'] as String?) ?? ''),
      durationMs: (map['duration_ms'] as int?) ?? 0,
    );
  }

  Map<String, Object?> toDbMap() {
    return {
      'track_id': trackId,
      'title': title,
      'artist': artist,
      'album': album,
      'artwork_url': artworkUrl,
      'preview_url': previewUrl,
      'genre': genre,
      'release_date': releaseDate?.toIso8601String(),
      'duration_ms': durationMs,
    };
  }

  /// iTunes menyajikan sampul 100px; URL 600px dibentuk dari pola yang sama.
  static String upgradeArtwork(String url) {
    if (url.isEmpty) return url;
    return url.replaceAllMapped(
      RegExp(r'/\d+x\d+bb\.'),
      (_) => '/600x600bb.',
    );
  }

  String get durationLabel {
    if (durationMs <= 0) return '-';
    final totalSeconds = durationMs ~/ 1000;
    final minutes = totalSeconds ~/ 60;
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  String get releaseDateLabel {
    final date = releaseDate;
    if (date == null) return '-';
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String get releaseYear {
    final year = releaseDate?.year;
    return year == null ? '-' : '$year';
  }
}

class SearchResult {
  const SearchResult({
    required this.term,
    required this.songs,
    required this.offset,
  });

  final String term;
  final List<Song> songs;
  final int offset;
}
