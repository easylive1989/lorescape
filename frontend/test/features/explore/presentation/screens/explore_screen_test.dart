import 'package:context_app/features/explore/domain/errors/location_error.dart';
import 'package:context_app/features/explore/domain/models/place.dart';
import 'package:context_app/features/explore/presentation/screens/explore_screen.dart';
import 'package:context_app/features/explore/presentation/screens/story_search_screen.dart';
import 'package:context_app/features/explore/providers.dart';
import 'package:context_app/features/narration/providers.dart';
import 'package:context_app/shared/widgets/lorescape/lorescape_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../../../fakes/fake_location_service.dart';
import '../../../../fakes/fake_places_repository.dart';
import '../../../../helpers/fake_map_style.dart';
import '../../../../helpers/pump_app.dart';
import '../../../../helpers/test_data.dart';

const _attribution = 'OpenFreeMap © OpenMapTiles Data from OpenStreetMap';

void main() {
  setUpAll(initTestEnvironment);

  group('ExploreScreen', () {
    testWidgets('given nearby places, when the screen loads, '
        'then each one is listed and numbered on the map', (tester) async {
      await _pumpExplore(
        tester,
        repo: FakePlacesRepository(
          nearbyPlaces: [
            buildPlace(id: 'p1', name: 'Senso-ji'),
            buildPlace(id: 'p2', name: 'Meiji Shrine'),
          ],
        ),
      );

      expect(find.text('Senso-ji'), findsOneWidget);
      expect(find.text('Meiji Shrine'), findsOneWidget);
      expect(find.byType(MapDot), findsNWidgets(2));
    });

    testWidgets('given no nearby places, when the screen loads, '
        'then it says there is nothing around', (tester) async {
      await _pumpExplore(tester);

      expect(find.text('explore.nearby_empty'), findsOneWidget);
    });

    testWidgets('given the lookup fails, when the user retries, '
        'then the nearby places are looked up again', (tester) async {
      final repo = FakePlacesRepository(nearbyError: Exception('offline'));
      await _pumpExplore(tester, repo: repo);
      final before = repo.nearbyCallCount;

      await tester.tap(find.text('visit.retry'));
      await _settle(tester);

      expect(repo.nearbyCallCount, greaterThan(before));
    });

    testWidgets('given the position cannot be read, when the screen loads, '
        'then it does not claim there is nothing around', (tester) async {
      await _pumpExplore(
        tester,
        location: FakeLocationService(error: Exception('boom')),
      );

      expect(find.text('explore.load_failed'), findsOneWidget);
      expect(find.text('explore.nearby_empty'), findsNothing);
    });

    testWidgets('given the map is shown, when the page is laid out, '
        'then the attribution is not covered by the list', (tester) async {
      await _pumpExplore(
        tester,
        repo: FakePlacesRepository(nearbyPlaces: [buildPlace()]),
      );

      // 出處是 OpenFreeMap / OSM 的授權義務（見 ADR 0005），被蓋掉等同沒有。
      expect(
        tester.getRect(find.text(_attribution)).bottom,
        lessThanOrEqualTo(tester.getRect(find.byType(PanelEdge)).bottom),
      );
      expect(
        tester.getRect(find.text(_attribution)).bottom,
        lessThan(tester.getRect(find.text('explore.nearby')).top),
      );
    });

    testWidgets('given a place in the list, when the user taps it, '
        'then its stories open', (tester) async {
      final opened = <Object?>[];
      await _pumpExplore(
        tester,
        repo: FakePlacesRepository(
          nearbyPlaces: [buildPlace(id: 'p1', name: 'Senso-ji')],
        ),
        onOpenPlace: opened.add,
      );

      await tester.tap(find.text('Senso-ji'));
      await tester.pumpAndSettle();

      expect((opened.single! as Place).id, 'p1');
    });

    testWidgets('given a dot on the map, when the user taps it, '
        'then its stories open', (tester) async {
      final opened = <Object?>[];
      await _pumpExplore(
        tester,
        repo: FakePlacesRepository(nearbyPlaces: [buildPlace(id: 'p1')]),
        onOpenPlace: opened.add,
      );

      await tester.tap(find.byType(MapDot), warnIfMissed: false);
      await tester.pumpAndSettle();

      expect((opened.single! as Place).id, 'p1');
    });

    testWidgets('given the user moved the map, when they search there, '
        'then the area is looked up within the allowed radius', (tester) async {
      final repo = FakePlacesRepository(
        nearbyPlaces: [buildPlace(id: 'p1', name: 'Nearby')],
      );
      await _pumpExplore(tester, repo: repo);
      expect(find.text('explore.search_here'), findsNothing);
      final before = repo.nearbyCallCount;

      await tester.dragFrom(const Offset(200, 150), const Offset(60, 20));
      await _settle(tester);
      await tester.tap(find.text('explore.search_here'));
      await _settle(tester);

      expect(repo.nearbyCallCount, greaterThan(before));
      expect(
        repo.lastNearbyRadius,
        inInclusiveRange(kMinSearchRadiusMeters, kMaxSearchRadiusMeters),
      );
    });

    for (final (hasFreeStory, key) in [
      (true, 'explore.free_left'),
      (false, 'explore.free_used'),
    ]) {
      testWidgets('given the free story left is $hasFreeStory, when the screen '
          'loads, then it says so', (tester) async {
        await _pumpExplore(tester, hasFreeStory: hasFreeStory);

        expect(find.text(key), findsOneWidget);
      });
    }

    testWidgets('given a subscriber, when the screen loads, '
        'then nothing is said about free stories', (tester) async {
      await _pumpExplore(tester);

      expect(find.text('explore.free_left'), findsNothing);
      expect(find.text('explore.free_used'), findsNothing);
    });
  });

  group('StorySearchScreen', () {
    testWidgets('given a name, when the user submits it, '
        'then the matching places are listed', (tester) async {
      await _pumpExplore(
        tester,
        repo: FakePlacesRepository(
          searchResults: [buildPlace(id: 's1', name: 'Searched Place')],
        ),
        initialLocation: '/explore/search',
      );

      await tester.enterText(find.byType(TextField), 'searched');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await _settle(tester);

      expect(find.text('Searched Place'), findsOneWidget);
    });

    testWidgets('given the user is still typing, when they pause, '
        'then only the last words are searched', (tester) async {
      final repo = FakePlacesRepository();
      await _pumpExplore(
        tester,
        repo: repo,
        initialLocation: '/explore/search',
      );

      await tester.enterText(find.byType(TextField), '清');
      await tester.pump(const Duration(milliseconds: 100));
      await tester.enterText(find.byType(TextField), '清水寺');
      await tester.pump(const Duration(milliseconds: 500));
      await _settle(tester);

      expect(repo.searchCallCount, 1);
      expect(repo.lastSearchQuery, '清水寺');
      expect(find.text('explore.empty'), findsOneWidget);
    });

    testWidgets('given location is denied, when the user turns it on, '
        'then permission is asked and nearby places load', (tester) async {
      final location = FakeLocationService(
        error: LocationError.permissionDenied,
      );
      await _pumpExplore(tester, location: location);
      final before = location.getCurrentLocationCallCount;

      expect(find.byType(StorySearchScreen), findsOneWidget);
      await tester.tap(find.text('explore.turn_on_location'));
      await _settle(tester);

      expect(location.requestPermissionCallCount, 1);
      expect(location.getCurrentLocationCallCount, before + 1);
    });

    testWidgets('given location is denied, when the user still says no, '
        'then nothing is looked up again', (tester) async {
      final location = FakeLocationService(
        error: LocationError.permissionDenied,
        grantOnRequest: false,
      );
      await _pumpExplore(tester, location: location);
      final before = location.getCurrentLocationCallCount;

      await tester.tap(find.text('explore.turn_on_location'));
      await _settle(tester);

      expect(location.getCurrentLocationCallCount, before);
    });

    testWidgets('given location is denied forever, when the user turns it on, '
        'then the app settings open', (tester) async {
      final location = FakeLocationService(
        error: LocationError.permissionDeniedForever,
      );
      await _pumpExplore(tester, location: location);

      await tester.tap(find.text('explore.turn_on_location'));
      await _settle(tester);

      expect(location.openAppSettingsCallCount, 1);
    });

    testWidgets('given location is switched off, when the user turns it on, '
        'then the location settings open', (tester) async {
      final location = FakeLocationService(
        error: LocationError.serviceDisabled,
      );
      await _pumpExplore(tester, location: location);

      await tester.tap(find.text('explore.turn_on_location'));
      await _settle(tester);

      expect(location.openLocationSettingsCallCount, 1);
    });
  });
}

Future<void> _pumpExplore(
  WidgetTester tester, {
  FakePlacesRepository? repo,
  FakeLocationService? location,
  bool? hasFreeStory,
  void Function(Object? extra)? onOpenPlace,
  String initialLocation = '/',
}) async {
  await pumpRouterApp(
    tester,
    initialLocation: initialLocation,
    routes: [
      GoRoute(path: '/', builder: (_, _) => const ExploreScreen()),
      GoRoute(
        path: '/explore/search',
        builder: (_, _) => const StorySearchScreen(),
      ),
      GoRoute(
        name: 'config',
        path: '/config',
        builder: (_, state) {
          onOpenPlace?.call(state.extra);
          return const Scaffold();
        },
      ),
    ],
    overrides: [
      locationServiceProvider.overrideWithValue(
        location ?? FakeLocationService(),
      ),
      placesRepositoryProvider.overrideWithValue(
        repo ?? FakePlacesRepository(),
      ),
      hasFreeStoryTodayProvider.overrideWithValue(hasFreeStory),
      ...fakeMapStyleOverrides(),
    ],
  );
  await _settle(tester);
  await settleMapTimers(tester);
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i += 1) {
    await tester.pump(const Duration(milliseconds: 20));
  }
}
