import 'package:flutter/material.dart';

import 'country.dart';

const atlasGreen = Color(0xFF176957);
const _ink = Color(0xFF102E27);

class AtlasBody extends StatelessWidget {
  const AtlasBody({super.key, required this.pageKey, required this.children});

  final String pageKey;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 720),
      child: ListView(
        key: PageStorageKey(pageKey),
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
        children: children,
      ),
    ),
  );
}

class AtlasHero extends StatelessWidget {
  const AtlasHero({super.key});

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(26),
      gradient: const LinearGradient(
        colors: [Color(0xFF12352F), Color(0xFF176957)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: Stack(
        children: [
          const Positioned(
            right: -25,
            bottom: -34,
            child: ExcludeSemantics(
              child: Icon(Icons.public, size: 183, color: Color(0x38DBF4E4)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(21, 21, 22, 23),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Страны мира',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 7),
                const Text(
                  'Найдите страну, узнайте о ней больше и сравните показатели.',
                  style: TextStyle(color: Color(0xFFD8EEE2), height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class CountryTile extends StatelessWidget {
  const CountryTile({
    super.key,
    required this.country,
    required this.saved,
    required this.onSave,
    required this.onOpen,
    this.selection,
  });

  final Country country;
  final bool saved;
  final VoidCallback? onSave;
  final VoidCallback onOpen;
  final Widget? selection;

  @override
  Widget build(BuildContext context) => Card(
    elevation: 0,
    color: Colors.white,
    margin: const EdgeInsets.only(bottom: 8),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: const BorderSide(color: Color(0xFFE2E9E1)),
    ),
    child: ListTile(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      leading: _CountryCode(country.code),
      title: Text(
        country.name,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      subtitle: Text(country.capital ?? 'Столица не указана'),
      onTap: onOpen,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ?selection,
          IconButton(
            color: atlasGreen,
            tooltip: saved
                ? 'Убрать ${country.name} из избранного'
                : 'Сохранить ${country.name}',
            onPressed: onSave,
            icon: Icon(saved ? Icons.bookmark : Icons.bookmark_border),
          ),
        ],
      ),
    ),
  );
}

class _CountryCode extends StatelessWidget {
  const _CountryCode(this.code);

  final String code;

  @override
  Widget build(BuildContext context) => Container(
    width: 43,
    height: 43,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: const Color(0xFFE4F2E6),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(
      code,
      style: const TextStyle(
        color: _ink,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.6,
      ),
    ),
  );
}

class InfoCard extends StatelessWidget {
  const InfoCard({
    super.key,
    required this.icon,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Card(
    elevation: 0,
    color: Colors.white,
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: atlasGreen),
          const SizedBox(height: 8),
          Text(message),
          if (action != null) ...[const SizedBox(height: 8), action!],
        ],
      ),
    ),
  );
}

typedef _Metric = (String, String Function(Country));

final List<_Metric> _metrics = [
  ('Столица', (c) => c.capital ?? '—'),
  ('Регион', (c) => c.region ?? '—'),
  ('Валюта', (c) => c.currency ?? '—'),
  ('Население', (c) => c.populationLabel),
  ('Площадь', (c) => c.areaLabel),
  ('Плотность', (c) => c.densityLabel),
];

class CountryDetails extends StatelessWidget {
  const CountryDetails({super.key, required this.country});

  final Country country;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Карточка страны')),
    body: AtlasBody(
      pageKey: country.code,
      children: [
        _CountryHeading(country: country),
        const SizedBox(height: 14),
        for (final (label, value) in _metrics)
          _MetricCard(label: label, values: [value(country)]),
      ],
    ),
  );
}

class ComparisonPage extends StatelessWidget {
  const ComparisonPage({super.key, required this.first, required this.second});

  final Country first;
  final Country second;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Сравнение стран')),
    body: AtlasBody(
      pageKey: 'comparison',
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _CountryHeading(country: first)),
            const SizedBox(width: 8),
            Expanded(child: _CountryHeading(country: second)),
          ],
        ),
        const SizedBox(height: 14),
        for (final (label, value) in _metrics)
          _MetricCard(label: label, values: [value(first), value(second)]),
      ],
    ),
  );
}

class _CountryHeading extends StatelessWidget {
  const _CountryHeading({required this.country});

  final Country country;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: _ink,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _CountryCode(country.code),
        const SizedBox(height: 10),
        Text(
          country.name,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    ),
  );
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.label, required this.values});

  final String label;
  final List<String> values;

  @override
  Widget build(BuildContext context) => Card(
    elevation: 0,
    color: Colors.white,
    margin: const EdgeInsets.only(bottom: 8),
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: atlasGreen),
          ),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final value in values)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: Text(
                      value,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    ),
  );
}
