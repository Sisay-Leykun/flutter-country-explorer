/// Represents a country returned by the RestCountries API.
class Country {
  final String commonName;
  final String officialName;
  final String flagEmoji;
  final String flagPng;
  final String region;
  final String subregion;
  final String capital;
  final int population;
  final double area;
  final List<String> timezones;
  final List<String> currencies;
  final List<String> languages;
  final String alpha3Code;

  const Country({
    required this.commonName,
    required this.officialName,
    required this.flagEmoji,
    required this.flagPng,
    required this.region,
    required this.subregion,
    required this.capital,
    required this.population,
    required this.area,
    required this.timezones,
    required this.currencies,
    required this.languages,
    required this.alpha3Code,
  });

  factory Country.fromJson(Map<String, dynamic> json) {
    // Parse name
    final nameMap = json['name'] as Map<String, dynamic>? ?? {};
    final commonName = nameMap['common'] as String? ?? 'Unknown';
    final officialName = nameMap['official'] as String? ?? 'Unknown';

    // Parse flags
    final flagsMap = json['flags'] as Map<String, dynamic>? ?? {};
    final flagPng = flagsMap['png'] as String? ?? '';
    final flagEmoji = json['flag'] as String? ?? '';

    // Parse capital (array)
    final capitalList = json['capital'] as List<dynamic>? ?? [];
    final capital = capitalList.isNotEmpty
        ? capitalList.first as String
        : 'N/A';

    // Parse currencies
    final currenciesMap = json['currencies'] as Map<String, dynamic>? ?? {};
    final currencies = currenciesMap.values
        .map((c) => (c as Map<String, dynamic>)['name'] as String? ?? '')
        .where((s) => s.isNotEmpty)
        .toList();

    // Parse languages
    final languagesMap = json['languages'] as Map<String, dynamic>? ?? {};
    final languages = languagesMap.values
        .map((l) => l as String)
        .toList();

    // Parse timezones
    final timezonesList = json['timezones'] as List<dynamic>? ?? [];
    final timezones = timezonesList.map((t) => t as String).toList();

    // Parse cca3 (ISO alpha-3)
    final alpha3Code = json['cca3'] as String? ?? '';

    return Country(
      commonName: commonName,
      officialName: officialName,
      flagEmoji: flagEmoji,
      flagPng: flagPng,
      region: json['region'] as String? ?? 'N/A',
      subregion: json['subregion'] as String? ?? 'N/A',
      capital: capital,
      population: (json['population'] as num?)?.toInt() ?? 0,
      area: (json['area'] as num?)?.toDouble() ?? 0.0,
      timezones: timezones,
      currencies: currencies,
      languages: languages,
      alpha3Code: alpha3Code,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': {
        'common': commonName,
        'official': officialName,
      },
      'flag': flagEmoji,
      'flags': {'png': flagPng},
      'region': region,
      'subregion': subregion,
      'capital': [capital],
      'population': population,
      'area': area,
      'timezones': timezones,
      'currencies': {
        for (final c in currencies) c: {'name': c}
      },
      'languages': {
        for (int i = 0; i < languages.length; i++) '$i': languages[i]
      },
      'cca3': alpha3Code,
    };
  }

  Country copyWith({
    String? commonName,
    String? officialName,
    String? flagEmoji,
    String? flagPng,
    String? region,
    String? subregion,
    String? capital,
    int? population,
    double? area,
    List<String>? timezones,
    List<String>? currencies,
    List<String>? languages,
    String? alpha3Code,
  }) {
    return Country(
      commonName: commonName ?? this.commonName,
      officialName: officialName ?? this.officialName,
      flagEmoji: flagEmoji ?? this.flagEmoji,
      flagPng: flagPng ?? this.flagPng,
      region: region ?? this.region,
      subregion: subregion ?? this.subregion,
      capital: capital ?? this.capital,
      population: population ?? this.population,
      area: area ?? this.area,
      timezones: timezones ?? this.timezones,
      currencies: currencies ?? this.currencies,
      languages: languages ?? this.languages,
      alpha3Code: alpha3Code ?? this.alpha3Code,
    );
  }
}
