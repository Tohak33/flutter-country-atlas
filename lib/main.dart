import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'atlas_page.dart';
import 'services.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final services = GetIt.instance;
  registerDependencies(services, await SharedPreferences.getInstance());
  runApp(AtlasApp(services: services));
}

class AtlasApp extends StatelessWidget {
  const AtlasApp({super.key, required this.services});

  final GetIt services;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Атлас стран',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF176957),
        surface: const Color(0xFFF7F7EF),
      ),
      scaffoldBackgroundColor: const Color(0xFFF7F7EF),
      useMaterial3: true,
    ),
    home: AtlasPage(
      api: services<CountryApi>(),
      credentials: services<ApiCredentials>(),
      favorites: services<FavoritesStore>(),
    ),
  );
}
