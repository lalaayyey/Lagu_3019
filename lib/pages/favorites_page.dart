import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/song.dart';
import '../providers/favorites_provider.dart';
import '../utils/song_actions.dart';
import '../widgets/song_tile.dart';
import '../widgets/state_views.dart';

class FavoritesPage extends StatelessWidget {
  const FavoritesPage({super.key});

  void _removeWithUndo(BuildContext context, Song song) {
    final favorites = context.read<FavoritesProvider>();
    final messenger = ScaffoldMessenger.of(context);
    favorites.remove(song.trackId);
    messenger.showSnackBar(
      SnackBar(
        content: Text('"${song.title}" dihapus dari favorit.'),
        action: SnackBarAction(
          label: 'Batalkan',
          onPressed: () => favorites.add(song),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final favorites = context.watch<FavoritesProvider>();
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Favorit Saya')),
      body: favorites.isLoading
          ? const LoadingView(message: 'Memuat favorit...')
          : favorites.songs.isEmpty
              ? EmptyView(
                  term: '',
                  suggestions: const [],
                  onSuggestionSelected: (_) {},
                  isFavorites: true,
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: favorites.songs.length,
                  itemBuilder: (context, index) {
                    final song = favorites.songs[index];
                    return Dismissible(
                      key: ValueKey('favorite-${song.trackId}'),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        color: scheme.errorContainer,
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 24),
                        child: Icon(
                          Icons.delete_outline,
                          color: scheme.onErrorContainer,
                        ),
                      ),
                      onDismissed: (_) => _removeWithUndo(context, song),
                      child: SongTile(
                        song: song,
                        isFavorite: true,
                        onTap: () => openSongDetail(context, song),
                        onLongPress: () => showSongActions(context, song),
                        onFavoritePressed: () => _removeWithUndo(context, song),
                      ),
                    );
                  },
                ),
    );
  }
}
