import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/settings_provider.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  static const Map<String, String> _countries = {
    'ID': 'Indonesia',
    'US': 'Amerika Serikat',
    'GB': 'Inggris',
    'JP': 'Jepang',
    'MY': 'Malaysia',
  };

  static const List<int> _pageSizes = [15, 20, 30, 50, 100];

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan & Profil')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SectionTitle(label: 'Pencarian'),
          Card(
            elevation: 0,
            color: theme.colorScheme.surfaceContainerLow,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.public),
                  title: const Text('Negara toko iTunes'),
                  subtitle: Text(
                    _countries[settings.country] ?? settings.country,
                  ),
                  trailing: DropdownButton<String>(
                    value: settings.country,
                    underline: const SizedBox.shrink(),
                    items: [
                      for (final entry in _countries.entries)
                        DropdownMenuItem(
                          value: entry.key,
                          child: Text(entry.key),
                        ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        context.read<SettingsProvider>().setCountry(value);
                      }
                    },
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.tune),
                  title: const Text('Lagu per halaman'),
                  subtitle: Text(
                    '${settings.pageSize} lagu per pencarian',
                  ),
                  trailing: DropdownButton<int>(
                    value: settings.pageSize,
                    underline: const SizedBox.shrink(),
                    items: [
                      for (final size in _pageSizes)
                        DropdownMenuItem(value: size, child: Text('$size')),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        context.read<SettingsProvider>().setPageSize(value);
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _SectionTitle(label: 'Tampilan'),
          Card(
            elevation: 0,
            color: theme.colorScheme.surfaceContainerLow,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Tema aplikasi', style: theme.textTheme.titleSmall),
                  const SizedBox(height: 12),
                  SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(
                        value: ThemeMode.system,
                        label: Text('Sistem'),
                        icon: Icon(Icons.brightness_auto_outlined),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        label: Text('Terang'),
                        icon: Icon(Icons.light_mode_outlined),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        label: Text('Gelap'),
                        icon: Icon(Icons.dark_mode_outlined),
                      ),
                    ],
                    selected: {settings.themeMode},
                    onSelectionChanged: (selection) {
                      context
                          .read<SettingsProvider>()
                          .setThemeMode(selection.first);
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          _SectionTitle(label: 'Tentang aplikasi'),
          Card(
            elevation: 0,
            color: theme.colorScheme.surfaceContainerLow,
            child: Column(
              children: [
                const ListTile(
                  leading: CircleAvatar(
                    backgroundImage: AssetImage('assets/logo.png'),
                  ),
                  title: Text('Katalog Lagu 3019'),
                  subtitle: Text('Tema: Katalog Lagu'),
                ),
                const Divider(height: 1),
                const ListTile(
                  leading: Icon(Icons.badge_outlined),
                  title: Text('NIM'),
                  subtitle: Text('2411533019'),
                ),
                const Divider(height: 1),
                const ListTile(
                  leading: Icon(Icons.cloud_outlined),
                  title: Text('Sumber data'),
                  subtitle: Text('iTunes Search API — itunes.apple.com'),
                ),
                const Divider(height: 1),
                const ListTile(
                  leading: Icon(Icons.info_outline),
                  title: Text('Versi'),
                  subtitle: Text('1.0.0'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Pengaturan disimpan di perangkat menggunakan SharedPreferences.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.outline,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
      child: Text(
        label.toUpperCase(),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              letterSpacing: 1.1,
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.bold,
            ),
      ),
    );
  }
}
