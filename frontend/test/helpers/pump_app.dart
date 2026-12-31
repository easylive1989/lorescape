import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Common widget test bootstrap used across all screen tests.
///
/// Installs an in-memory [SharedPreferences] before each test and ensures
/// [EasyLocalization] is initialised so screens can call `tr()` and read
/// `context.locale` without crashing.
Future<void> initTestEnvironment() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues(<String, Object>{});
  await EasyLocalization.ensureInitialized();
}

/// AssetLoader that by default has no translations, so `tr()` returns the key.
///
/// Keeping translations out of the tests lets assertions match the raw
/// i18n key, which is both deterministic and locale-independent.
class _FixedAssetLoader extends AssetLoader {
  const _FixedAssetLoader([this.translations = const {}]);

  final Map<String, dynamic> translations;

  @override
  Future<Map<String, dynamic>?> load(String path, Locale locale) async =>
      translations;
}

const _kEmptyAssetLoader = _FixedAssetLoader();

/// Pumps [child] inside a minimal app host with [EasyLocalization],
/// [ProviderScope] and a [MaterialApp] wrapper.
///
/// Use this for screens that do not rely on GoRouter navigation.
/// Pass an optional [theme] to override the default Material theme.
Future<void> pumpScreen(
  WidgetTester tester, {
  required Widget child,
  List<Override> overrides = const [],
  Locale locale = const Locale('zh', 'TW'),
  ThemeData? theme,
}) async {
  await tester.pumpWidget(
    EasyLocalization(
      supportedLocales: const [Locale('zh', 'TW'), Locale('en')],
      path: 'assets/translations',
      fallbackLocale: locale,
      startLocale: locale,
      assetLoader: _kEmptyAssetLoader,
      useOnlyLangCode: false,
      child: ProviderScope(
        overrides: overrides,
        child: Builder(
          builder: (context) => MaterialApp(
            locale: context.locale,
            supportedLocales: context.supportedLocales,
            localizationsDelegates: context.localizationDelegates,
            theme: theme,
            home: child,
          ),
        ),
      ),
    ),
  );
  await _settleBoot(tester);
}

/// Pumps a GoRouter-driven app for screens that rely on routing.
///
/// Pass the list of [routes] the test cares about along with an optional
/// [initialLocation]. Provider [overrides] replace production services.
/// [translations] is only for texts whose real length matters.
Future<void> pumpRouterApp(
  WidgetTester tester, {
  required List<RouteBase> routes,
  String initialLocation = '/',
  Object? initialExtra,
  List<Override> overrides = const [],
  Locale locale = const Locale('zh', 'TW'),
  Map<String, dynamic> translations = const {},
}) async {
  final router = GoRouter(
    initialLocation: initialLocation,
    initialExtra: initialExtra,
    routes: routes,
  );

  await pumpRouterConfig(
    tester,
    router: Provider((_) => router),
    overrides: overrides,
    locale: locale,
    translations: translations,
  );
}

/// Pumps the app around an existing [router] provider, such as the real one.
Future<void> pumpRouterConfig(
  WidgetTester tester, {
  required ProviderListenable<GoRouter> router,
  List<Override> overrides = const [],
  Locale locale = const Locale('zh', 'TW'),
  Map<String, dynamic> translations = const {},
}) async {
  await tester.pumpWidget(
    EasyLocalization(
      supportedLocales: const [Locale('zh', 'TW'), Locale('en')],
      path: 'assets/translations',
      fallbackLocale: locale,
      startLocale: locale,
      assetLoader: _FixedAssetLoader(translations),
      useOnlyLangCode: false,
      child: ProviderScope(
        overrides: overrides,
        child: Consumer(
          builder: (context, ref, _) => MaterialApp.router(
            locale: context.locale,
            supportedLocales: context.supportedLocales,
            localizationsDelegates: context.localizationDelegates,
            routerConfig: ref.watch(router),
          ),
        ),
      ),
    ),
  );
  await _settleBoot(tester);
}

/// Pumps enough frames for [EasyLocalization] to finish its async
/// bootstrap and for first-frame post-callbacks to run.
Future<void> _settleBoot(WidgetTester tester) async {
  for (var i = 0; i < 3; i += 1) {
    await tester.pump(const Duration(milliseconds: 10));
  }
}
