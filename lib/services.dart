import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'country.dart';

const countryApiHost = 'api.api-ninjas.com';

class ApiCredentials {
  String key = const String.fromEnvironment('API_NINJAS_KEY').trim();

  bool get isDemo => key.isEmpty;
}

class ApiKeyInterceptor extends Interceptor {
  ApiKeyInterceptor(this._credentials);

  final ApiCredentials _credentials;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (options.uri.scheme == 'https' &&
        options.uri.host == countryApiHost &&
        !_credentials.isDemo) {
      options.headers['X-Api-Key'] = _credentials.key;
    }
    handler.next(options);
  }
}

class CountryApi {
  CountryApi(this._dio);

  final Dio _dio;

  Future<List<Country>> search(String query, CancelToken cancelToken) async {
    final response = await _dio.get<List<dynamic>>(
      'country',
      queryParameters: {'name': query},
      cancelToken: cancelToken,
    );
    final data = response.data;
    if (data == null) throw const FormatException('Missing country list');
    return data.map((item) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('Invalid country object');
      }
      return Country.fromJson(item);
    }).toList();
  }
}

class FavoritesStore {
  FavoritesStore(this._preferences);

  static const _key = 'favorite_countries';
  final SharedPreferences _preferences;

  Map<String, Country> read() {
    final favorites = <String, Country>{};
    for (final entry in _preferences.getStringList(_key) ?? <String>[]) {
      try {
        final country = Country.fromJson(
          jsonDecode(entry) as Map<String, dynamic>,
        );
        favorites[country.code] = country;
      } on FormatException {
        continue;
      } on TypeError {
        continue;
      }
    }
    return favorites;
  }

  Future<void> save(Iterable<Country> countries) async {
    final entries = countries
        .map((country) => jsonEncode(country.toJson()))
        .toList();
    if (!await _preferences.setStringList(_key, entries)) {
      throw StateError('Could not save favorites');
    }
  }
}

void registerDependencies(GetIt services, SharedPreferences preferences) {
  services.registerSingleton<ApiCredentials>(ApiCredentials());
  services.registerLazySingleton<Dio>(() {
    final dio = Dio(
      BaseOptions(
        baseUrl: 'https://$countryApiHost/v1/',
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 15),
        followRedirects: false,
        headers: {'Accept': 'application/json'},
      ),
    );
    dio.interceptors.addAll([
      ApiKeyInterceptor(services<ApiCredentials>()),
      PrettyDioLogger(
        enabled: kDebugMode,
        requestHeader: false,
        responseHeader: false,
        responseBody: false,
      ),
    ]);
    return dio;
  }, dispose: (dio) => dio.close(force: true));
  services.registerLazySingleton<CountryApi>(() => CountryApi(services<Dio>()));
  services.registerSingleton<FavoritesStore>(FavoritesStore(preferences));
}
