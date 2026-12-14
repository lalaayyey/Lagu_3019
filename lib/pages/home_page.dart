import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_constants.dart';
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
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;
  bool _didStart = false;
  bool? _isGridOverride;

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
    super.dispose();
  }

  void _search(String term) {
    _debounce?.cancel();
    final settings = context.read<SettingsProvider>();
    final trimmed = term.trim();
    if (trimmed.isEmpty) {
      context.read<SongProvider>().loadRandom(
            country: settings.country,
            pageSize: settings.pageSize,
          );
      return;
    }
    context.read<SongProvider>().search(
          term: trimmed,
          country: settings.country,
          pageSize: settings.pageSize,
        );
  }

  void _loadRandom() {
    _debounce?.cancel();
    if (_searchController.text.isNotEmpty) {
      _searchController.clear();
    }
    final settings = context.read<SettingsProvider>();
    context.read<SongProvider>().loadRandom(
          country: settings.country,
          pageSize: settings.pageSize,
        );
  }

  void _selectTopic(String topic) {
    _searchController.text = topic;
    _searchController.selection = TextSelection.collapsed(offset: topic.length);
    _search(topic);
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(AppConstants.searchDebounceDuration, () {
      if (!mounted) return;
      _search(value);
    });
  }

  Future<void> _refresh() async {
    final term = _searchController.text.trim();
    final settings = context.read<SettingsProvider>();
    final songProvider = context.read<SongProvider>();
    if (term.isEmpty) {
      await songProvider.loadRandom(
        country: settings.country,
        pageSize: settings.pageSize,
      );
      return;
    }
    await songProvider.search(
      term: term,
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

  Future<void> _openSettings() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/pengaturan'),
        builder: (_) => const SettingsPage(),
      ),
    );
    if (!mounted) return;
    final settings = context.read<SettingsProvider>();
    final songProvider = context.read<SongProvider>();
    final query = _searchController.text.trim();
    if (settings.country != songProvider.country ||
        settings.pageSize != songProvider.pageSize) {
      if (query.isEmpty) {
        _loadRandom();
      } else {
        _search(query);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final songProvider = context.watch<SongProvider>();
    final favorites = context.watch<FavoritesProvider>();
    final theme = Theme.of(context);
    final isWide = MediaQuery.sizeOf(context).width >= 720;
    final isGrid = _isGridOverride ?? isWide;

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
              child: Text(
                'Katalog Lagu 3019',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: isGrid ? 'Tampilan daftar' : 'Tampilan grid',
            onPressed: () {
              setState(() {
                _isGridOverride = !isGrid;
              });
            },
            icon: Icon(
              isGrid ? Icons.view_list_rounded : Icons.grid_view_rounded,
            ),
          ),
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
                        _loadRandom();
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
          if (songProvider.status != SongLoadStatus.empty)
            _buildQuickFilterBar(songProvider, theme),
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

  Widget _buildQuickFilterBar(SongProvider provider, ThemeData theme) {
    final activeTerm = provider.currentTerm.toLowerCase();
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ActionChip(
              avatar: Icon(
                Icons.shuffle,
                size: 18,
                color: provider.isRandomMode
                    ? theme.colorScheme.onPrimaryContainer
                    : theme.colorScheme.primary,
              ),
              label: const Text('Acak'),
              backgroundColor: provider.isRandomMode
                  ? theme.colorScheme.primaryContainer
                  : null,
              labelStyle: provider.isRandomMode
                  ? TextStyle(
                      color: theme.colorScheme.onPrimaryContainer,
                      fontWeight: FontWeight.w600,
                    )
                  : null,
              onPressed: _loadRandom,
            ),
          ),
          for (final topic in AppConstants.randomTopics)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(topic),
                selected: !provider.isRandomMode && activeTerm == topic,
                onSelected: (_) => _selectTopic(topic),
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
          suggestions: AppConstants.searchSuggestions,
          onSuggestionSelected: _selectTopic,
        );
      case SongLoadStatus.success:
        return LayoutBuilder(
          key: const ValueKey('success'),
          builder: (context, constraints) {
            final useGrid = _isGridOverride ?? (constraints.maxWidth >= 720);
            return RefreshIndicator(
              onRefresh: _refresh,
              child: useGrid
                  ? _buildGrid(provider, favorites, constraints.maxWidth)
                  : _buildList(provider, favorites),
            );
          },
        );
    }
  }

  Widget _buildList(SongProvider provider, FavoritesProvider favorites) {
    final songs = provider.songs;
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: songs.length,
      itemBuilder: (context, index) {
        final song = songs[index];
        return SongTile(
          song: song,
          isFavorite: favorites.isFavorite(song.trackId),
          onTap: () => openSongDetail(context, song),
          onLongPress: () => showSongActions(context, song),
          onFavoritePressed: () =>
              context.read<FavoritesProvider>().toggle(song),
        );
      },
    );
  }

  Widget _buildGrid(
    SongProvider provider,
    FavoritesProvider favorites,
    double maxWidth,
  ) {
    final songs = provider.songs;
    final gridDelegate = maxWidth >= 720
        ? const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 240,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 0.76,
          )
        : const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 0.76,
          );
    return GridView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      gridDelegate: gridDelegate,
      itemCount: songs.length,
      itemBuilder: (context, index) {
        final Song song = songs[index];
        return SongCard(
          song: song,
          isFavorite: favorites.isFavorite(song.trackId),
          onTap: () => openSongDetail(context, song),
          onLongPress: () => showSongActions(context, song),
          onFavoritePressed: () =>
              context.read<FavoritesProvider>().toggle(song),
        );
      },
    );
  }
}
