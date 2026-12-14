class AppConstants {
  const AppConstants._();

  static const String defaultSearchTerm = 'pop indonesia';
  static const String defaultCountry = 'ID';
  static const int defaultPageSize = 50;
  static const Duration searchDebounceDuration = Duration(milliseconds: 450);

  static const List<String> searchSuggestions = [
    'dangdut',
    'rock indonesia',
    'lagu galau',
    'akustik',
    'sheila on 7',
  ];

  static const List<String> randomTopics = [
    defaultSearchTerm,
    ...searchSuggestions,
  ];

  static const Map<String, String> supportedCountries = {
    'ID': 'Indonesia',
    'US': 'Amerika Serikat',
    'GB': 'Inggris',
    'JP': 'Jepang',
    'MY': 'Malaysia',
  };

  static const List<int> pageSizeOptions = [15, 20, 30, 50, 100];
}
