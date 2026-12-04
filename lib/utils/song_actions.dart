import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/song.dart';
import '../pages/detail_page.dart';
import '../providers/favorites_provider.dart';

Future<void> openSongDetail(BuildContext context, Song song) {
  return Navigator.of(context).push(
    PageRouteBuilder<void>(
      settings: RouteSettings(name: '/detail/${song.trackId}'),
      transitionDuration: const Duration(milliseconds: 320),
      pageBuilder: (context, animation, secondaryAnimation) =>
          DetailPage(song: song),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.06),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    ),
  );
}

Future<void> showSongActions(BuildContext context, Song song) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) {
      final favorites = context.read<FavoritesProvider>();
      final isFavorite = favorites.isFavorite(song.trackId);
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.music_note),
              title: Text(song.title, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text(song.artist, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
            const Divider(height: 1),
            ListTile(
              leading: Icon(isFavorite ? Icons.favorite : Icons.favorite_border),
              title: Text(
                isFavorite ? 'Hapus dari favorit' : 'Tambah ke favorit',
              ),
              onTap: () {
                Navigator.of(sheetContext).pop();
                favorites.toggle(song);
              },
            ),
            ListTile(
              leading: const Icon(Icons.open_in_new),
              title: const Text('Lihat detail lagu'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                openSongDetail(context, song);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      );
    },
  );
}
