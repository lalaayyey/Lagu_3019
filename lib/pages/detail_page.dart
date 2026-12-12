import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/song.dart';
import '../providers/favorites_provider.dart';
import '../widgets/song_artwork.dart';

class DetailPage extends StatelessWidget {
  const DetailPage({super.key, required this.song});

  final Song song;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final favorites = context.watch<FavoritesProvider>();
    final isFavorite = favorites.isFavorite(song.trackId);

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Lagu')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Hero(
                  tag: 'artwork-${song.trackId}',
                  child: SongArtwork(
                    url: song.artworkUrl,
                    width: 220,
                    height: 220,
                    radius: 24,
                    iconSize: 48,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                song.title,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                song.artist,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  Chip(label: Text(song.genre)),
                  Chip(label: Text(song.releaseYear)),
                  Chip(
                    avatar: const Icon(Icons.schedule, size: 16),
                    label: Text(song.durationLabel),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Card(
                elevation: 0,
                color: theme.colorScheme.surfaceContainerLow,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    children: [
                      _InfoRow(
                        icon: Icons.album_outlined,
                        label: 'Album',
                        value: song.album,
                      ),
                      _InfoRow(
                        icon: Icons.calendar_month_outlined,
                        label: 'Rilis',
                        value: song.releaseDateLabel,
                      ),
                      _InfoRow(
                        icon: Icons.timer_outlined,
                        label: 'Durasi',
                        value: song.durationLabel,
                      ),
                      _InfoRow(
                        icon: Icons.tag,
                        label: 'ID iTunes',
                        value: '${song.trackId}',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: () =>
                    context.read<FavoritesProvider>().toggle(song),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: isFavorite
                      ? theme.colorScheme.errorContainer
                      : theme.colorScheme.primary,
                  foregroundColor: isFavorite
                      ? theme.colorScheme.onErrorContainer
                      : theme.colorScheme.onPrimary,
                ),
                icon: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: Icon(
                    isFavorite ? Icons.favorite : Icons.favorite_border,
                    key: ValueKey(isFavorite),
                  ),
                ),
                label: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: Text(
                    isFavorite ? 'Hapus dari Favorit' : 'Simpan ke Favorit',
                    key: ValueKey(isFavorite),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Data lagu dan sampul bersumber dari iTunes Search API. '
                'Favorit disimpan di perangkat memakai SQLite.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.outline,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      dense: true,
      leading: Icon(icon, color: theme.colorScheme.primary),
      title: Text(label, style: theme.textTheme.bodySmall),
      subtitle: Text(value, style: theme.textTheme.bodyMedium),
    );
  }
}
