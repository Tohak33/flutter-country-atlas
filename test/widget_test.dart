import 'dart:async';
import 'dart:typed_data';

import 'package:country_atlas/main.dart';
import 'package:country_atlas/services.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _TestAdapter implements HttpClientAdapter {
  _TestAdapter(this.respond);

  final Future<ResponseBody> Function(RequestOptions) respond;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => respond(options);

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(String body, int status) => ResponseBody.fromString(
  body,
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

void main() {
  late GetIt services;

  setUp(() async {
    services = GetIt.asNewInstance();
    SharedPreferences.setMockInitialValues({});
    registerDependencies(services, await SharedPreferences.getInstance());
  });

  tearDown(() async => services.reset());

  test(
    'Country API uses Dio, maps JSON and adds the key only to API Ninjas',
    () async {
      final credentials = services<ApiCredentials>()..key = 'test-key';
      final dio = services<Dio>();
      final logs = <String>[];
      dio.interceptors.removeLast();
      dio.interceptors.add(
        PrettyDioLogger(
          logPrint: (message) => logs.add(message.toString()),
          requestHeader: false,
        ),
      );
      final requests = <RequestOptions>[];
      dio.httpClientAdapter = _TestAdapter((options) async {
        requests.add(options);
        return _json('[{"iso2":"JP","name":"Japan","population":125836}]', 200);
      });

      final countries = await services<CountryApi>().search(
        'JP',
        CancelToken(),
      );
      expect(
        requests.single.uri.toString(),
        'https://api.api-ninjas.com/v1/country?name=JP',
      );
      expect(requests.single.headers['X-Api-Key'], credentials.key);
      expect(countries.single.populationLabel, '125\u202f836\u202f000 чел.');
      await dio.get<Object?>('https://example.com');
      expect(requests.last.headers.containsKey('X-Api-Key'), isFalse);
      expect(logs.join(), isNot(contains(credentials.key)));
    },
  );

  testWidgets(
    'Demonstration supports search, details, favorites and comparison',
    (tester) async {
      await tester.pumpWidget(AtlasApp(services: services));
      expect(find.text('Подключить API'), findsNothing);
      expect(find.byTooltip('Настройки API'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Jap');
      await tester.pump();
      expect(
        tester
            .widget<EditableText>(find.byType(EditableText))
            .focusNode
            .hasFocus,
        isTrue,
      );
      final japanTile = find.widgetWithText(ListTile, 'Japan');
      expect(find.text('Canada'), findsNothing);

      expect(japanTile, findsOneWidget);
      await tester.tap(japanTile);
      await tester.pumpAndSettle();
      expect(find.text('Карточка страны'), findsOneWidget);
      expect(find.text('Tokyo'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Сохранить Japan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Канада'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Сохранить Canada'));
      await tester.pumpAndSettle();
      expect(
        services<FavoritesStore>().read().keys,
        unorderedEquals(['JP', 'CA']),
      );

      await tester.tap(find.text('Избранное'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Checkbox).first);
      await tester.tap(find.byType(Checkbox).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Сравнить (2/2)'));
      await tester.pumpAndSettle();
      expect(find.text('Сравнение стран'), findsOneWidget);
      expect(find.text('Ottawa'), findsOneWidget);
      expect(find.text('Tokyo'), findsOneWidget);
    },
  );

  testWidgets('Typing batches network searches and discards stale results', (
    tester,
  ) async {
    services<ApiCredentials>().key = 'test-key';
    final requests = <RequestOptions>[];
    final japanResponse = Completer<ResponseBody>();
    services<Dio>().httpClientAdapter = _TestAdapter((options) async {
      requests.add(options);
      if (options.queryParameters['name'] == 'Japan') {
        return japanResponse.future;
      }
      return _json('[{"iso2":"CA","name":"Canada","capital":"Ottawa"}]', 200);
    });
    await tester.pumpWidget(AtlasApp(services: services));
    final search = find.byType(TextField);

    await tester.enterText(search, 'Jap');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.enterText(search, 'Japan');
    await tester.pump(const Duration(milliseconds: 349));
    expect(requests, isEmpty);
    await tester.pump(const Duration(milliseconds: 1));
    expect(requests.single.queryParameters['name'], 'Japan');

    await tester.enterText(search, 'Canada');
    expect(requests.single.cancelToken!.isCancelled, isTrue);
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(requests.last.queryParameters['name'], 'Canada');
    japanResponse.complete(
      _json('[{"iso2":"JP","name":"Japan","capital":"Tokyo"}]', 200),
    );
    await tester.pumpAndSettle();
    expect(find.text('Ottawa'), findsOneWidget);
    expect(find.text('Tokyo'), findsNothing);
  });

  testWidgets(
    'A rejected API key is explained and a failed search can be retried',
    (tester) async {
      services<ApiCredentials>().key = 'test-key';
      var calls = 0;
      services<Dio>().httpClientAdapter = _TestAdapter((_) async {
        calls++;
        if (calls == 1) return _json('{"error":"Invalid API Key."}', 400);
        return _json('[{"iso2":"JP","name":"Japan","capital":"Tokyo"}]', 200);
      });
      await tester.pumpWidget(AtlasApp(services: services));

      await tester.tap(find.text('Япония'));
      await tester.pumpAndSettle();
      expect(
        find.text('Проверьте ключ и доступ к Country API в настройках.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Повторить'));
      await tester.pumpAndSettle();
      expect(find.text('Tokyo'), findsOneWidget);
      expect(calls, 2);
    },
  );
}
