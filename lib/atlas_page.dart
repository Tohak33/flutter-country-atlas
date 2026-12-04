import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import 'country.dart';
import 'country_widgets.dart';
import 'services.dart';

const _shortcuts = {
  'Japan': 'Япония',
  'Canada': 'Канада',
  'Brazil': 'Бразилия',
};

class AtlasPage extends StatefulWidget {
  const AtlasPage({
    super.key,
    required this.api,
    required this.credentials,
    required this.favorites,
  });

  final CountryApi api;
  final ApiCredentials credentials;
  final FavoritesStore favorites;

  @override
  State<AtlasPage> createState() => _AtlasPageState();
}

class _AtlasPageState extends State<AtlasPage> {
  final _query = TextEditingController();
  final _selected = <String>{};
  late final _favorites = widget.favorites.read();
  late List<Country> _results = widget.credentials.isDemo ? demoCountries : [];
  Timer? _searchDelay;
  CancelToken? _request;
  String? _lastQuery;
  String? _error;
  bool _saving = false;
  int _tab = 0;

  bool get _isDemo => widget.credentials.isDemo;

  @override
  void dispose() {
    _searchDelay?.cancel();
    _request?.cancel();
    _query.dispose();
    super.dispose();
  }

  void _onQueryChanged(String input) {
    final query = input.trim();
    if (query.isEmpty || _isDemo) {
      _search(query);
      return;
    }

    _searchDelay?.cancel();
    _request?.cancel();
    setState(() {
      _request = null;
      _error = null;
      _lastQuery = query;
      _results = [];
      _searchDelay = Timer(
        const Duration(milliseconds: 350),
        () => _search(query),
      );
    });
  }

  Future<void> _search(String input) async {
    _searchDelay?.cancel();
    _searchDelay = null;
    final query = input.trim();
    _request?.cancel();
    if (query.isEmpty || _isDemo) {
      final term = query.toLowerCase();
      setState(() {
        _request = null;
        _error = null;
        _lastQuery = query.isEmpty ? null : query;
        _results = _isDemo
            ? demoCountries
                  .where(
                    (country) =>
                        country.name.toLowerCase().contains(term) ||
                        country.code.toLowerCase() == term,
                  )
                  .toList()
            : [];
      });
      return;
    }

    final request = CancelToken();
    setState(() {
      _request = request;
      _error = null;
      _lastQuery = query;
      _results = [];
    });

    try {
      final countries = await widget.api.search(query, request);
      if (!mounted || request.isCancelled) return;
      setState(() => _results = countries);
    } on DioException catch (error) {
      if (!mounted || request.isCancelled) return;
      setState(() => _error = _describeNetworkError(error));
    } on FormatException {
      _showInvalidResponse(request);
    } on TypeError {
      _showInvalidResponse(request);
    } finally {
      if (mounted && identical(_request, request)) {
        setState(() => _request = null);
      }
    }
  }

  void _showInvalidResponse(CancelToken request) {
    if (!mounted || request.isCancelled) return;
    setState(() => _error = 'Сервис вернул данные в неожиданном формате.');
  }

  String _describeNetworkError(DioException error) {
    final data = error.response?.data;
    if (error.response?.statusCode == 400 &&
        data is Map &&
        data['error'] is String &&
        (data['error'] as String).toLowerCase().contains('api key')) {
      return 'Проверьте ключ и доступ к Country API в настройках.';
    }
    return switch (error.response?.statusCode) {
      400 => 'Проверьте название страны.',
      401 || 403 => 'Проверьте ключ и доступ к Country API в настройках.',
      429 => 'Лимит запросов исчерпан. Повторите поиск позже.',
      final int status => 'Сервис вернул ошибку HTTP $status.',
      null => switch (error.type) {
        DioExceptionType.connectionTimeout ||
        DioExceptionType.receiveTimeout ||
        DioExceptionType.sendTimeout =>
          'Сервис долго отвечает. Повторите поиск.',
        _ => 'Не удалось подключиться. Проверьте интернет и повторите поиск.',
      },
    };
  }

  Future<void> _configure() async {
    final key = await showDialog<String>(
      context: context,
      builder: (context) => const _KeyDialog(),
    );
    if (!mounted || key == null) return;
    setState(() => widget.credentials.key = key);
    await _search(_query.text);
  }

  Future<void> _toggleFavorite(Country country) async {
    if (_saving) return;
    final updated = Map.of(_favorites);
    final removing = updated.remove(country.code) != null;
    if (!removing) updated[country.code] = country;
    setState(() => _saving = true);
    try {
      await widget.favorites.save(updated.values);
      if (!mounted) return;
      setState(() {
        _favorites
          ..clear()
          ..addAll(updated);
        if (removing) _selected.remove(country.code);
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось сохранить изменения.')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _pick(Country country, bool value) {
    if (value && _selected.length == 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Снимите отметку с одной из выбранных стран.'),
        ),
      );
      return;
    }
    setState(() {
      if (value) {
        _selected.add(country.code);
      } else {
        _selected.remove(country.code);
      }
    });
  }

  void _openDetails(Country country) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => CountryDetails(country: country),
      ),
    );
  }

  void _compare() {
    final countries = _selected.map((code) => _favorites[code]!).toList();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) =>
            ComparisonPage(first: countries[0], second: countries[1]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isSearch = _tab == 0;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        leading: const Padding(
          padding: EdgeInsets.only(left: 14),
          child: Icon(Icons.public, color: atlasGreen),
        ),
        titleSpacing: 6,
        title: const Text(
          'Атлас стран',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: 'Настройки API',
            icon: const Icon(Icons.key_outlined),
            onPressed: _configure,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: AtlasBody(
        pageKey: isSearch ? 'discover' : 'favorites',
        children: isSearch
            ? _searchContent(context)
            : _favoriteContent(context),
      ),
      bottomNavigationBar: NavigationBar(
        height: 66,
        selectedIndex: _tab,
        onDestinationSelected: (index) => setState(() => _tab = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore),
            label: 'Поиск',
          ),
          NavigationDestination(
            icon: Icon(Icons.bookmark_border),
            selectedIcon: Icon(Icons.bookmark),
            label: 'Избранное',
          ),
        ],
      ),
    );
  }

  List<Widget> _searchContent(BuildContext context) => [
    const AtlasHero(),
    const SizedBox(height: 18),
    TextField(
      controller: _query,
      textInputAction: TextInputAction.search,
      onChanged: _onQueryChanged,
      decoration: InputDecoration(
        labelText: 'Название страны',
        hintText: 'Например, Japan',
        filled: true,
        fillColor: Colors.white,
        prefixIcon: const Icon(Icons.search),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    const SizedBox(height: 8),
    Wrap(
      spacing: 8,
      children: [
        for (final entry in _shortcuts.entries)
          ActionChip(
            label: Text(entry.value),
            onPressed: () {
              FocusScope.of(context).unfocus();
              _query.text = entry.key;
              _search(entry.key);
            },
          ),
      ],
    ),
    const SizedBox(height: 16),
    Text(
      _lastQuery == null
          ? (_isDemo ? 'Страны для знакомства' : 'Поиск по Country API')
          : 'Результаты поиска',
      style: Theme.of(
        context,
      ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
    ),
    const SizedBox(height: 10),
    if (_searchDelay != null || _request != null)
      const LinearProgressIndicator()
    else if (_error case final message?)
      InfoCard(
        icon: Icons.cloud_off_outlined,
        message: message,
        action: OutlinedButton.icon(
          onPressed: () => _search(_lastQuery!),
          icon: const Icon(Icons.refresh),
          label: const Text('Повторить'),
        ),
      )
    else if (_results.isEmpty)
      InfoCard(
        icon: Icons.travel_explore,
        message: _lastQuery == null
            ? 'Введите название страны на английском.'
            : 'Страны не найдены. Проверьте название или попробуйте другой запрос.',
      )
    else
      for (final country in _results) _countryTile(country),
  ];

  List<Widget> _favoriteContent(BuildContext context) => [
    Text(
      'Сохранённые страны',
      style: Theme.of(
        context,
      ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
    ),
    const SizedBox(height: 6),
    if (_favorites.isEmpty)
      const InfoCard(
        icon: Icons.bookmark_border,
        message:
            'Нажмите значок закладки в результатах поиска, чтобы сохранить страну.',
      )
    else ...[
      const Text('Выберите две страны, чтобы сопоставить их показатели.'),
      const SizedBox(height: 12),
      FilledButton.icon(
        onPressed: _selected.length == 2 ? _compare : null,
        icon: const Icon(Icons.compare_arrows),
        label: Text('Сравнить (${_selected.length}/2)'),
      ),
      const SizedBox(height: 16),
      for (final country in _favorites.values)
        _countryTile(
          country,
          selection: Checkbox(
            semanticLabel: 'Выбрать ${country.name} для сравнения',
            value: _selected.contains(country.code),
            onChanged: (value) => _pick(country, value ?? false),
          ),
        ),
    ],
  ];

  Widget _countryTile(Country country, {Widget? selection}) {
    final saved = _favorites.containsKey(country.code);
    return CountryTile(
      country: country,
      selection: selection,
      saved: saved,
      onSave: _saving ? null : () => _toggleFavorite(country),
      onOpen: () => _openDetails(country),
    );
  }
}

class _KeyDialog extends StatefulWidget {
  const _KeyDialog();

  @override
  State<_KeyDialog> createState() => _KeyDialogState();
}

class _KeyDialogState extends State<_KeyDialog> {
  final _input = TextEditingController();
  final _form = GlobalKey<FormState>();

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _save() {
    if (_form.currentState!.validate()) {
      Navigator.pop(context, _input.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Подключение к Country API'),
    content: SingleChildScrollView(
      child: Form(
        key: _form,
        child: TextFormField(
          controller: _input,
          autofocus: true,
          obscureText: true,
          autocorrect: false,
          enableSuggestions: false,
          textInputAction: TextInputAction.done,
          onFieldSubmitted: (_) => _save(),
          validator: (value) => value == null || value.trim().isEmpty
              ? 'Введите ключ API Ninjas'
              : null,
          decoration: const InputDecoration(
            labelText: 'Ключ API Ninjas',
            helperText: 'Действует до закрытия приложения.',
            helperMaxLines: 2,
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context, ''),
        child: const Text('Демо-режим'),
      ),
      FilledButton(onPressed: _save, child: const Text('Подключить')),
    ],
  );
}
