import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/song.dart';
import '../providers/favorites_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/song_provider.dart';
import '../utils/song_actions.dart';
import '../widgets/song_card.dart';
import '../widgets/song_tile.dart';
import '../widgets/state_views.dart';
import 'favorites_page.dart';
import 'settings_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const List<String> _suggestions = [
    'dangdut',
    'rock indonesia',
    'lagu galau',
    'akustik',
    'sheila on 7',
  ];

  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  Timer? _debounce;
  bool _didStart = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didStart) return;
    _didStart = true;
    _searchController.text = SongProvider.defaultTerm;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _search(SongProvider.defaultTerm);
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 240) {
      _loadMore();
    }
  }

  Future<void> _loadMore() async {
    final provider = context.read<SongProvider>();
    if (!provider.hasMore || provider.status != SongLoadStatus.success) return;
    final messenger = ScaffoldMessenger.of(context);
    await provider.loadMore();
    if (!mounted) return;
    final error = provider.loadMoreError;
    if (error != null) {
      provider.clearLoadMoreError();
      messenger.showSnackBar(SnackBar(content: Text(error)));
    }
  }

  void _search(String term) {
    _debounce?.cancel();
    final settings = context.read<SettingsProvider>();
    context.read<SongProvider>().search(
          term: term,
          country: settings.country,
          pageSize: settings.pageSize,
        );
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () {
      if (!mounted) return;
      _search(value);
    });
  }

  Future<void> _refresh() async {
    final term = _searchController.text.trim();
    final settings = context.read<SettingsProvider>();
    await context.read<SongProvider>().search(
          term: term.isEmpty ? SongProvider.defaultTerm : term,
          country: settings.country,
          pageSize: settings.pageSize,
        );
  }

  void _openFavorites() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/favorit'),
        builder: (_) => const FavoritesPage(),
      ),
    );
  }

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/pengaturan'),
        builder: (_) => const SettingsPage(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final songProvider = context.watch<SongProvider>();
    final favorites = context.watch<FavoritesProvider>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(9),
              child: Image.asset(
                'assets/logo.png',
                width: 34,
                height: 34,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Katalog Lagu 3019',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'iTunes Search API',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Favorit',
            onPressed: _openFavorites,
            icon: Badge.count(
              count: favorites.count,
              isLabelVisible: favorites.count > 0,
              child: const Icon(Icons.favorite_outline),
            ),
          ),
          IconButton(
            tooltip: 'Pengaturan',
            onPressed: _openSettings,
            icon: const Icon(Icons.settings_outlined),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: TextField(
              controller: _searchController,
              onChanged: _onQueryChanged,
              onSubmitted: _search,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Cari lagu, artis, atau album...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _searchController,
                  builder: (context, value, child) {
                    if (value.text.isEmpty) return const SizedBox.shrink();
                    return IconButton(
                      tooltip: 'Bersihkan',
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        _searchController.clear();
                        _search('');
                      },
                    );
                  },
                ),
                filled: true,
                fillColor: theme.colorScheme.surfaceContainerLow,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          if (songProvider.isFromCache)
            CacheBanner(message: songProvider.errorMessage ?? ''),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: _buildContent(songProvider, favorites),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(SongProvider provider, FavoritesProvider favorites) {
    switch (provider.status) {
      case SongLoadStatus.initial:
      case SongLoadStatus.loading:
        return const LoadingView(key: ValueKey('loading'));
      case SongLoadStatus.error:
        return ErrorView(
          key: const ValueKey('error'),
          message: provider.errorMessage ?? 'Terjadi kesalahan tak terduga.',
          onRetry: () => _search(_searchController.text),
        );
      case SongLoadStatus.empty:
        return EmptyView(
          key: const ValueKey('empty'),
          term: provider.currentTerm,
          suggestions: _suggestions,
          onSuggestionSelected: (term) {
            _searchController.text = term;
            _search(term);
          },
        );
      case SongLoadStatus.loadingMore:
      case SongLoadStatus.success:
        return LayoutBuilder(
          key: const ValueKey('success'),
          builder: (context, constraints) {
            final useGrid = constraints.maxWidth >= 720;
            return RefreshIndicator(
              onRefresh: _refresh,
              child: useGrid
                  ? _buildGrid(provider, favorites)
                  : _buildList(provider, favorites),
            );
          },
        );
    }
  }

  Widget _buildList(SongProvider provider, FavoritesProvider favorites) {
    final songs = provider.songs;
    final showLoader = provider.hasMore;
    return ListView.builder(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: songs.length + (showLoader ? 1 : 0),
      itemBuilder: (context, index) {
        if (index >= songs.length) {
          return const Padding(
            padding: EdgeInsets.all(20),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final song = songs[index];
        return SongTile(
          song: song,
          isFavorite: favorites.isFavorite(song.trackId),
          onTap: () => openSongDetail(context, song),
          onLongPress: () => showSongActions(context, song),
          onFavoritePressed: () => favorites.toggle(song),
        );
      },
    );
  }

  Widget _buildGrid(SongProvider provider, FavoritesProvider favorites) {
    final songs = provider.songs;
    final showLoader = provider.hasMore;
    return GridView.builder(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 240,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.72,
      ),
      itemCount: songs.length + (showLoader ? 1 : 0),
      itemBuilder: (context, index) {
        if (index >= songs.length) {
          return const Center(child: CircularProgressIndicator());
        }
        final Song song = songs[index];
        return SongCard(
          song: song,
          isFavorite: favorites.isFavorite(song.trackId),
          onTap: () => openSongDetail(context, song),
          onLongPress: () => showSongActions(context, song),
          onFavoritePressed: () => favorites.toggle(song),
        );
      },
    );
  }
}
