class Country {
  const Country({
    required this.code,
    required this.name,
    this.capital,
    this.region,
    this.currency,
    this.population,
    this.area,
    this.density,
  });

  final String code;
  final String name;
  final String? capital;
  final String? region;
  final String? currency;
  final num? population;
  final num? area;
  final num? density;

  factory Country.fromJson(Map<String, dynamic> json) {
    final code = json['iso2'];
    final name = json['name'];
    if (code is! String || code.isEmpty || name is! String || name.isEmpty) {
      throw const FormatException('Country name or ISO code is missing');
    }
    final currency = json['currency'];
    return Country(
      code: code,
      name: name,
      capital: json['capital'] as String?,
      region: json['region'] as String?,
      currency: currency is Map ? currency['code'] as String? : null,
      population: json['population'] as num?,
      area: json['surface_area'] as num?,
      density: json['pop_density'] as num?,
    );
  }

  Map<String, dynamic> toJson() => {
    'iso2': code,
    'name': name,
    'capital': capital,
    'region': region,
    'currency': {'code': currency},
    'population': population,
    'surface_area': area,
    'pop_density': density,
  };

  String get populationLabel =>
      _formatNumber(population == null ? null : population! * 1000, ' чел.');
  String get areaLabel => _formatNumber(area, ' км²');
  String get densityLabel =>
      _formatNumber(density, ' чел./км²', fraction: true);

  static String _formatNumber(
    num? value,
    String unit, {
    bool fraction = false,
  }) {
    if (value == null) return '—';
    final parts =
        (fraction ? value.toStringAsFixed(1) : value.round().toString()).split(
          '.',
        );
    final grouped = parts.first.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '\u202F',
    );
    final decimal = parts.length == 2 && parts.last != '0'
        ? ',${parts.last}'
        : '';
    return '$grouped$decimal$unit';
  }
}

const demoCountries = [
  Country(
    code: 'JP',
    name: 'Japan',
    capital: 'Tokyo',
    region: 'Eastern Asia',
    currency: 'JPY',
    population: 125836,
    area: 377930,
    density: 333,
  ),
  Country(
    code: 'CA',
    name: 'Canada',
    capital: 'Ottawa',
    region: 'Northern America',
    currency: 'CAD',
    population: 38929,
    area: 9984670,
    density: 3.9,
  ),
  Country(
    code: 'BR',
    name: 'Brazil',
    capital: 'Brasília',
    region: 'South America',
    currency: 'BRL',
    population: 203063,
    area: 8515767,
    density: 23.8,
  ),
  Country(
    code: 'FR',
    name: 'France',
    capital: 'Paris',
    region: 'Western Europe',
    currency: 'EUR',
    population: 68042,
    area: 551695,
    density: 123.3,
  ),
  Country(
    code: 'NZ',
    name: 'New Zealand',
    capital: 'Wellington',
    region: 'Oceania',
    currency: 'NZD',
    population: 5124,
    area: 268021,
    density: 19.1,
  ),
  Country(
    code: 'ZA',
    name: 'South Africa',
    capital: 'Pretoria',
    region: 'Southern Africa',
    currency: 'ZAR',
    population: 62028,
    area: 1221037,
    density: 50.8,
  ),
];
