// 主線從頭走到尾：首頁 → 記下這裡 → 拍照 → 挑照片、寫心得 → 旅程回顧。

import 'package:context_app/features/explore/domain/models/place.dart';
import 'package:context_app/features/explore/providers.dart';
import 'package:context_app/features/journey/domain/models/journey_entry.dart';
import 'package:context_app/features/journey/providers.dart';
import 'package:context_app/features/trip/domain/models/trip.dart';
import 'package:context_app/features/trip/providers.dart';
import 'package:context_app/features/visit/domain/models/visit.dart';
import 'package:context_app/features/visit/domain/services/camera_session.dart';
import 'package:context_app/features/visit/domain/services/photo_picker.dart';
import 'package:context_app/features/visit/domain/services/photo_gallery.dart';
import 'package:context_app/features/visit/presentation/review.dart';
import 'package:context_app/features/visit/presentation/screens/footprints_screen.dart';
import 'package:context_app/features/visit/presentation/screens/home_screen.dart';
import 'package:context_app/features/visit/presentation/screens/import_photos_screen.dart';
import 'package:context_app/features/visit/presentation/screens/unsorted_screen.dart';
import 'package:context_app/features/journey/domain/services/place_coords_resolver.dart';
import 'package:context_app/features/explore/domain/models/place_location.dart';
import 'package:context_app/features/visit/presentation/screens/place_picker_screen.dart';
import 'package:context_app/features/visit/presentation/screens/record_screen.dart';
import 'package:context_app/features/visit/presentation/screens/trip_record_screen.dart';
import 'package:context_app/features/visit/presentation/screens/visit_screen.dart';
import 'package:context_app/features/visit/presentation/widgets/record_widgets.dart';
import 'package:context_app/features/visit/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../fakes/fake_camera_session.dart';
import '../../../fakes/fake_device_services.dart';
import '../../../fakes/fake_location_service.dart';
import '../../../fakes/fake_places_repository.dart';
import '../../../fakes/fake_visit_photo_store.dart';
import '../../../fakes/in_memory_journey_repository.dart';
import '../../../fakes/in_memory_trip_repository.dart';
import '../../../fakes/in_memory_visit_repository.dart';
import '../../../helpers/fake_map_style.dart';
import '../../../helpers/pump_app.dart';
import '../../../helpers/test_data.dart';
import '../../../helpers/visit_test_data.dart';

class _App {
  final visits = InMemoryVisitRepository();
  final trips = InMemoryTripRepository();
  final journeys = InMemoryJourneyRepository();
  final photos = FakeVisitPhotoStore();
  FakePhotoAnalyzer analyzer = FakePhotoAnalyzer();
  FakeCameraSession camera = FakeCameraSession();
  FakeLocationService location = FakeLocationService();
  FakePhotoGallery gallery = FakePhotoGallery();
  FakePlacesRepository places = FakePlacesRepository(
    nearbyPlaces: [
      buildPlace(id: 'wiki:far', name: 'Lookout', latitude: 25.005),
      buildPlace(id: 'wiki:near', name: 'Temple', latitude: 25.0005),
    ],
  );

  Future<void> pump(
    WidgetTester tester, {
    String at = '/',
    Size size = const Size(390, 844),
    List<Trip> trips = const [],
    List<Visit> visits = const [],
    List<JourneyEntry> stories = const [],
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final trip in trips) {
      await this.trips.save(trip);
    }
    for (final visit in visits) {
      await this.visits.save(visit);
    }
    for (final story in stories) {
      await journeys.save(story);
    }
    await pumpRouterApp(
      tester,
      // 提示上的按鈕不會換行，要用實際的長度量。
      translations: const {
        'visit': {'add_note': '寫心得'},
      },
      initialLocation: at,
      routes: [
        GoRoute(path: '/', builder: (_, _) => const HomeScreen()),
        GoRoute(path: '/record', builder: (_, _) => const RecordScreen()),
        GoRoute(
          path: '/place-picker',
          builder: (_, state) =>
              PlacePickerScreen(args: state.extra! as PlacePickerArgs),
        ),
        GoRoute(
          path: '/visit/:id',
          builder: (_, state) => VisitScreen(
            key: ValueKey(state.pathParameters['id']),
            visitId: state.pathParameters['id']!,
            review: state.extra as ReviewProgress?,
          ),
        ),
        GoRoute(
          path: '/import',
          builder: (_, state) =>
              ImportPhotosScreen(photos: state.extra! as List<GalleryPhoto>),
        ),
        GoRoute(path: '/journey', builder: (_, _) => const FootprintsScreen()),
        GoRoute(path: '/unsorted', builder: (_, _) => const UnsortedScreen()),
        GoRoute(
          path: '/trip/:id',
          builder: (_, state) =>
              TripRecordScreen(tripId: state.pathParameters['id']!),
        ),
        GoRoute(
          path: '/config',
          name: 'config',
          // 跟真的選故事頁一樣，選好後用播放頁換掉自己。
          builder: (context, state) => Scaffold(
            body: TextButton(
              onPressed: () => context.pushReplacementNamed('player'),
              child: Text('story of ${(state.extra! as Place).name}'),
            ),
          ),
        ),
        GoRoute(
          path: '/player',
          name: 'player',
          builder: (_, _) => const Scaffold(body: Text('replaying')),
        ),
      ],
      overrides: [
        ...fakeMapStyleOverrides(),
        visitRepositoryProvider.overrideWithValue(this.visits),
        tripRepositoryProvider.overrideWithValue(this.trips),
        journeyRepositoryProvider.overrideWithValue(journeys),
        visitPhotoStoreProvider.overrideWithValue(photos),
        visitPhotoRemoteProvider.overrideWithValue(null),
        photoAnalyzerProvider.overrideWithValue(analyzer),
        cameraSessionFactoryProvider.overrideWithValue(() => camera),
        locationServiceProvider.overrideWithValue(location),
        placesRepositoryProvider.overrideWithValue(places),
        photoGalleryProvider.overrideWithValue(gallery),
        networkMonitorProvider.overrideWithValue(FakeNetworkMonitor()),
        placeCoordsResolverProvider.overrideWithValue(_NoCoords()),
      ],
    );
    await tester.pumpAndSettle();
  }
}

class _NoCoords implements PlaceCoordsResolver {
  @override
  Future<Map<String, PlaceLocation>> resolve(Set<String> qids) async =>
      const {};
}

Finder _keep(String photoId) => find.byKey(ValueKey('keep-$photoId'));

Finder _shutter() => find.byKey(const Key('shutter'));

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(initTestEnvironment);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('given nothing recorded yet, when the user records a place with '
      'photos, then a trip appears at home with that place', (tester) async {
    final app = _App()
      ..analyzer = FakePhotoAnalyzer(const [
        PhotoQuality(sharpness: 50, hash: 1),
        PhotoQuality(sharpness: 90, hash: 1),
      ]);
    await app.pump(tester);
    expect(find.text('visit.empty_title'), findsOneWidget);

    await _tap(tester, find.text('visit.record_here'));
    expect(find.text('Temple'), findsOneWidget);
    await _tap(tester, _shutter());
    await _tap(tester, _shutter());
    await _tap(tester, find.text('visit.done'));

    expect(find.text('Temple'), findsOneWidget);
    expect(find.text('visit.traveling_day'), findsOneWidget);
    expect(find.text('visit.recorded'), findsOneWidget);
    final visit = (await app.visits.getAll()).single;
    expect(visit.placeId, 'wiki:near');
    expect(visit.photos.map((photo) => photo.kept), [false, true]);
    expect(app.camera.isOpen, isFalse);
  });

  testWidgets('given the user brought back a dropped photo from the camera, '
      'when they finish, then their choice is not overridden', (tester) async {
    final app = _App()
      ..analyzer = FakePhotoAnalyzer(const [
        PhotoQuality(sharpness: 50, hash: 1),
        PhotoQuality(sharpness: 90, hash: 1),
      ]);
    await app.pump(tester);
    await _tap(tester, find.text('visit.record_here'));
    await _tap(tester, _shutter());
    await _tap(tester, _shutter());

    await _tap(tester, find.bySemanticsLabel('visit.last_photo'));
    final dropped = (await app.visits.getAll()).single.photos.first;
    expect(dropped.kept, isFalse);
    await _tap(tester, _keep(dropped.id));
    await _tap(tester, find.text('visit.finish'));
    await _tap(tester, find.text('visit.done'));

    final photos = (await app.visits.getAll()).single.photos;
    expect(photos.every((photo) => photo.kept), isTrue);
  });

  testWidgets('given the camera is open, when the user closes it without a '
      'photo, then nothing is recorded', (tester) async {
    final app = _App();
    await app.pump(tester);
    await _tap(tester, find.text('visit.record_here'));
    await _tap(tester, find.byIcon(Icons.close));

    expect(await app.visits.getAll(), isEmpty);
    expect(await app.trips.getAll(), isEmpty);
  });

  testWidgets('given neither camera nor location is allowed, when the user '
      'taps done, then the place is still recorded', (tester) async {
    final app = _App()
      ..camera = FakeCameraSession(problem: CameraProblem.permissionDenied)
      ..location = FakeLocationService(error: StateError('denied'));
    await app.pump(tester);
    await _tap(tester, find.text('visit.record_here'));
    expect(find.text('visit.camera_denied'), findsOneWidget);

    await _tap(tester, find.text('visit.done'));

    expect(find.text('visit.unnamed_place'), findsOneWidget);
    expect((await app.visits.getAll()).single.location, isNull);
  });

  testWidgets('given nearby sights cannot be looked up, when a photo is taken, '
      'then the record still has its position', (tester) async {
    final app = _App()
      ..places = FakePlacesRepository(nearbyError: StateError('off'));
    await app.pump(tester);
    await _tap(tester, find.text('visit.record_here'));
    await _tap(tester, _shutter());
    await _tap(tester, find.text('visit.done'));

    expect((await app.visits.getAll()).single.location, isNotNull);
  });

  testWidgets('given a record was made from the camera, when the user deletes '
      'it from the photo page, then the camera closes too', (tester) async {
    final app = _App();
    await app.pump(tester);
    await _tap(tester, find.text('visit.record_here'));
    await _tap(tester, _shutter());
    await _tap(tester, find.bySemanticsLabel('visit.last_photo'));
    await _tap(tester, find.byIcon(Icons.more_horiz));
    await _tap(tester, find.text('visit.delete'));
    await _tap(tester, find.text('visit.delete_confirm'));

    expect(find.byType(RecordScreen), findsNothing);
    expect(await app.visits.getAll(), isEmpty);
  });

  testWidgets('given a new story was heard from a record, when the user comes '
      'back, then done still works', (tester) async {
    final app = _App();
    await app.pump(
      tester,
      trips: [buildTrip()],
      visits: [buildVisit(placeId: 'wiki:1', location: buildPlace().location)],
    );
    await _tap(tester, find.text('Old Street'));
    await _tap(tester, find.byIcon(Icons.more_horiz));
    await _tap(tester, find.text('visit.hear_story'));
    await _tap(tester, find.textContaining('story of'));
    Navigator.of(tester.element(find.text('replaying'))).pop();
    await tester.pumpAndSettle();
    await _tap(tester, find.text('visit.finish'));

    expect(find.byType(VisitScreen), findsNothing);
    expect((await app.visits.getAll()).single.photosReviewed, isTrue);
  });

  testWidgets('given a photo is still being taken, when the user taps done, '
      'then it is saved before the camera closes', (tester) async {
    final app = _App()..camera = FakeCameraSession(shutterDelay: 500);
    await app.pump(tester);
    await _tap(tester, find.text('visit.record_here'));
    await tester.tap(_shutter());
    await tester.tap(find.text('visit.done'));
    await tester.pumpAndSettle(const Duration(milliseconds: 100));

    expect(find.byType(RecordScreen), findsNothing);
    expect((await app.visits.getAll()).single.photos, hasLength(1));
    expect(app.camera.isOpen, isFalse);
  });

  // 短的在離場動畫途中拍完，長的在頁面消失之後才拍完。
  for (final delay in [100, 1500]) {
    testWidgets('given the last photo of a burst takes $delay ms, when the '
        'user closes the camera right away, then it is saved and culled with '
        'the others', (tester) async {
      final app = _App()
        ..camera = FakeCameraSession(shutterDelay: delay)
        ..analyzer = FakePhotoAnalyzer(const [
          PhotoQuality(sharpness: 50, hash: 1),
          PhotoQuality(sharpness: 90, hash: 1),
        ]);
      await app.pump(tester);
      await _tap(tester, find.text('visit.record_here'));
      await tester.tap(_shutter());
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      await tester.tap(_shutter());
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle(const Duration(milliseconds: 50));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      final photos = (await app.visits.getAll()).single.photos;
      expect(photos.map((photo) => photo.kept), [false, true]);
      expect(app.camera.isOpen, isFalse);
      final scope = ProviderScope.containerOf(
        tester.element(find.byType(HomeScreen)),
      );
      expect(scope.read(photosAwaitingPickProvider), isFalse);
    });
  }

  testWidgets('given home is open, when the record button is tapped twice '
      'quickly, then only one camera opens', (tester) async {
    final app = _App();
    await app.pump(tester);
    await tester.tap(find.text('visit.record_here'));
    await tester.tap(find.text('visit.record_here'));
    await tester.pumpAndSettle();

    expect(app.camera.openCount, 1);
  });

  testWidgets('given the camera is open, when the app goes to the background '
      'and comes back, then the camera is released and opened again', (
    tester,
  ) async {
    final app = _App();
    await app.pump(tester, at: '/record');
    void go(List<AppLifecycleState> states) =>
        states.forEach(tester.binding.handleAppLifecycleStateChanged);

    go(const [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]);
    await tester.pump();
    expect(app.camera.isOpen, isFalse);

    go(const [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]);
    await tester.pumpAndSettle();
    expect(app.camera.isOpen, isTrue);
  });

  testWidgets('given camera permission was refused, when only the dialog '
      'closes, then it is not asked again until the user returns from '
      'settings', (tester) async {
    final app = _App()
      ..camera = FakeCameraSession(problem: CameraProblem.permissionDenied);
    await app.pump(tester, at: '/record');
    void go(List<AppLifecycleState> states) =>
        states.forEach(tester.binding.handleAppLifecycleStateChanged);

    go(const [AppLifecycleState.inactive, AppLifecycleState.resumed]);
    await tester.pumpAndSettle();
    expect(app.camera.openCount, 1);

    go(const [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]);
    app.camera.problem = null;
    go(const [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]);
    await tester.pumpAndSettle();
    expect(app.camera.isOpen, isTrue);
  });

  testWidgets('given nearby sights cannot be looked up, when the picker opens, '
      'then the user can retry', (tester) async {
    final app = _App()
      ..places = FakePlacesRepository(nearbyError: StateError('off'));
    await app.pump(tester);
    await _tap(tester, find.text('visit.record_here'));
    await _tap(tester, find.text('visit.set_place'));
    await settleMapTimers(tester);

    expect(find.text('visit.nearby_error'), findsOneWidget);
    expect(find.text('visit.retry'), findsOneWidget);
  });

  testWidgets('given a small phone with the largest text, when walking '
      'through the main pages, then nothing overflows', (tester) async {
    final app = _App();
    tester.platformDispatcher.textScaleFactorTestValue = 3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await app.pump(
      tester,
      size: const Size(320, 568),
      trips: [buildTrip()],
      visits: [
        buildVisit(photos: [buildPhoto('a')], placeId: 'wiki:1'),
      ],
    );
    await _tap(tester, find.text('visit.record_here'));
    await _tap(tester, find.text('visit.change_place'));
    await settleMapTimers(tester);
    tester.view.viewInsets = const FakeViewPadding(bottom: 253);
    await tester.pumpAndSettle();
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    await _tap(tester, find.text('visit.here'));
    await _tap(tester, find.text('visit.done'));
    for (final path in ['/visit/visit-1', '/trip/trip-1']) {
      GoRouter.of(tester.element(find.byType(Scaffold).last)).go(path);
      await tester.pumpAndSettle();
      await settleMapTimers(tester);
    }
    // 溢出會由測試框架直接回報成失敗，並指出是哪個元件。
  });

  testWidgets('given the wrong place was found, when the user picks their own '
      'name, then the photo taken before is filed under it', (tester) async {
    final app = _App();
    await app.pump(tester);
    await _tap(tester, find.text('visit.record_here'));
    await _tap(tester, _shutter());

    await _tap(tester, find.text('visit.change_place'));
    await settleMapTimers(tester);
    await _tap(tester, find.text('visit.own_name'));
    await tester.enterText(find.byType(TextField), 'Noodle shop');
    await tester.pumpAndSettle();
    await _tap(tester, find.text('visit.here').last);
    expect(find.text('Noodle shop'), findsOneWidget);
    await _tap(tester, find.text('visit.done'));

    final visit = (await app.visits.getAll()).single;
    expect(visit.name, 'Noodle shop');
    expect(visit.placeId, isNull);
    expect(visit.photos, hasLength(1));
  });

  testWidgets('given the picker is open, when the user picks a nearby place, '
      'then that place replaces the current one', (tester) async {
    final app = _App();
    await app.pump(tester);
    await _tap(tester, find.text('visit.record_here'));
    await _tap(tester, find.text('visit.change_place'));
    await settleMapTimers(tester);
    await _tap(tester, find.text('Lookout'));
    await _tap(tester, find.text('visit.here'));
    expect(find.text('Lookout'), findsOneWidget);
    await _tap(tester, find.text('visit.done'));

    expect((await app.visits.getAll()).single.placeId, 'wiki:far');
  });

  testWidgets('given a record with picked photos, when the user brings one '
      'back, writes a note and taps done, then all of it is saved', (
    tester,
  ) async {
    final app = _App();
    await app.pump(
      tester,
      trips: [buildTrip()],
      visits: [
        buildVisit(photos: [buildPhoto('a'), buildPhoto('b', kept: false)]),
      ],
    );
    await _tap(tester, find.text('visit.review_start'));

    await _tap(tester, _keep('b'));
    await tester.enterText(find.byType(TextField), 'Best light at four.');
    await _tap(tester, find.text('visit.finish_review'));

    final visit = (await app.visits.getAll()).single;
    expect(visit.photos.every((photo) => photo.kept), isTrue);
    expect(visit.note, 'Best light at four.');
    expect(visit.photosReviewed, isTrue);
    expect(find.text('Best light at four.'), findsOneWidget);
  });

  testWidgets('given a half-written note, when the user leaves with back, '
      'then the note is not lost', (tester) async {
    final app = _App();
    await app.pump(tester, trips: [buildTrip()], visits: [buildVisit()]);
    await _tap(tester, find.text('Old Street'));
    await tester.enterText(find.byType(TextField), 'Taro beats peanut');
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    expect((await app.visits.getAll()).single.note, 'Taro beats peanut');
    expect(find.text('Taro beats peanut'), findsOneWidget);
  });

  testWidgets('given a record, when the user deletes it and confirms, '
      'then it is gone', (tester) async {
    final app = _App();
    await app.pump(tester, trips: [buildTrip()], visits: [buildVisit()]);
    await _tap(tester, find.text('Old Street'));
    await _tap(tester, find.byIcon(Icons.more_horiz));
    await _tap(tester, find.text('visit.delete'));
    await _tap(tester, find.text('visit.delete_confirm'));

    expect(await app.visits.getAll(), isEmpty);
    expect(find.text('Old Street'), findsNothing);
  });

  testWidgets('given a story was already heard, when the user opens it from '
      'the record, then it replays instead of generating again', (
    tester,
  ) async {
    final app = _App();
    final place = buildPlace(id: 'wiki:near', name: 'Temple');
    await app.pump(
      tester,
      at: '/visit/visit-1',
      trips: [buildTrip()],
      visits: [
        buildVisit(
          name: 'Temple',
          placeId: 'wiki:near',
          location: place.location,
        ),
      ],
      stories: [buildJourneyEntry(place: place, tripId: 'trip-1')],
    );
    await _tap(tester, find.text('visit.story'));

    expect(find.text('replaying'), findsOneWidget);
  });

  group('review after a trip', () {
    testWidgets('given two places to go through, when the user finishes the '
        'first, then the next opens, and the trip shows at the end', (
      tester,
    ) async {
      final app = _App();
      await app.pump(
        tester,
        trips: [buildTrip()],
        visits: [
          buildVisit(photos: [buildPhoto('a')]),
          buildVisit(
            id: 'visit-2',
            name: 'Cafe',
            visitedAt: DateTime(2024, 1, 3),
            photos: [buildPhoto('b')],
          ),
        ],
      );

      await _tap(tester, find.text('visit.review_start'));
      expect(find.text('Old Street'), findsOneWidget);
      await _tap(tester, find.text('visit.finish_next'));
      expect(find.text('Cafe'), findsOneWidget);
      await _tap(tester, find.text('visit.finish_review'));
      await settleMapTimers(tester);

      expect(find.byType(TripRecordScreen), findsOneWidget);
      expect(
        (await app.visits.getAll()).every((visit) => visit.photosReviewed),
        isTrue,
      );
    });
  });

  group('photos from the gallery', () {
    testWidgets('given photos from two places, when the user picks them from '
        'the camera, then each place becomes a record', (tester) async {
      final app = _App()
        ..gallery = FakePhotoGallery([
          GalleryPhoto(path: '/1.jpg', takenAt: DateTime(2024, 5, 1, 9)),
          GalleryPhoto(path: '/2.jpg', takenAt: DateTime(2024, 5, 1, 9, 5)),
          GalleryPhoto(path: '/3.jpg', takenAt: DateTime(2024, 5, 1, 15)),
        ]);
      await app.pump(tester);
      await _tap(tester, find.text('visit.record_here'));
      await _tap(tester, find.bySemanticsLabel('visit.gallery'));
      expect(find.byType(ImportPhotosScreen), findsOneWidget);
      expect(find.textContaining('visit.photo_count'), findsNWidgets(2));

      await _tap(tester, find.text('visit.import_action'));

      final visits = await app.visits.getAll();
      expect(
        visits.map((visit) => visit.photos.length),
        unorderedEquals([2, 1]),
      );
      expect(visits.every((visit) => visit.visitedAt.year == 2024), isTrue);
    });

    testWidgets('given nothing is picked, when the gallery closes, '
        'then the camera is still open', (tester) async {
      final app = _App();
      await app.pump(tester);
      await _tap(tester, find.text('visit.record_here'));
      await _tap(tester, find.bySemanticsLabel('visit.gallery'));

      expect(find.byType(RecordScreen), findsOneWidget);
      expect(app.camera.isOpen, isTrue);
    });
  });

  group('footprints', () {
    testWidgets('given trips and loose records, when the user files the loose '
        'ones, then they join that trip', (tester) async {
      final app = _App();
      await app.pump(
        tester,
        at: '/journey',
        trips: [buildTrip()],
        visits: [
          buildVisit(location: buildPlace().location),
          buildVisit(id: 'loose', tripId: null, name: 'Loose'),
        ],
      );
      expect(find.text('Kyoto Adventure'), findsWidgets);

      await _tap(tester, find.text('visit.unsorted'));
      await _tap(tester, find.text('Loose'));
      await _tap(tester, find.text('Kyoto Adventure'));
      await _tap(tester, find.text('visit.put_in'));

      final visits = await app.visits.getAll();
      expect(visits.map((visit) => visit.tripId), ['trip-1', 'trip-1']);
    });

    testWidgets('given the footprints page, when the user adds a trip, '
        'then it is listed', (tester) async {
      final app = _App();
      await app.pump(
        tester,
        at: '/journey',
        trips: [buildTrip()],
        visits: [buildVisit()],
      );
      await _tap(tester, find.text('visit.add_trip'));
      await tester.enterText(find.byType(TextField), 'Lisbon');
      await tester.pumpAndSettle();
      await _tap(tester, find.text('visit.create_trip'));

      expect(
        (await app.trips.getAll()).map((trip) => trip.name),
        contains('Lisbon'),
      );
    });
  });

  group('trip page', () {
    Future<_App> openTrip(WidgetTester tester) async {
      final app = _App();
      await app.pump(
        tester,
        trips: [buildTrip()],
        visits: [
          buildVisit(
            note: 'Day one',
            visitedAt: DateTime(2024, 1, 2, 9),
            location: buildPlace().location,
          ),
          buildVisit(
            id: 'visit-2',
            name: 'Cafe',
            visitedAt: DateTime(2024, 1, 3, 9),
          ),
        ],
        stories: [buildJourneyEntry(tripId: 'trip-1')],
      );
      await _tap(tester, find.text('Kyoto Adventure'));
      await settleMapTimers(tester);
      return app;
    }

    testWidgets('given a trip with several days, when it is opened, '
        'then every stop is shown in order with the date range', (
      tester,
    ) async {
      await openTrip(tester);

      expect(find.text('2024/1/2 – 1/3'), findsOneWidget);
      await tester.drag(
        find.byType(CustomScrollView).last,
        const Offset(0, -600),
      );
      await tester.pumpAndSettle();
      expect(find.text('Day one'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Old Street').last).dy,
        lessThan(tester.getTopLeft(find.text('Cafe').last).dy),
      );
      expect(find.byType(HeardStoryPill), findsOneWidget);
    });

    testWidgets('given a trip, when the user renames it, '
        'then the new name shows on the page', (tester) async {
      final app = await openTrip(tester);

      await _tap(tester, find.byIcon(Icons.more_horiz));
      await tester.enterText(find.byType(TextField), 'Kyoto in snow');
      await tester.pumpAndSettle();
      await _tap(tester, find.text('visit.done'));

      expect(find.text('Kyoto in snow'), findsOneWidget);
      expect((await app.trips.getAll()).single.name, 'Kyoto in snow');
    });

    testWidgets('given the delete dialog, when the user cancels, '
        'then the trip stays', (tester) async {
      final app = await openTrip(tester);
      await _tap(tester, find.byIcon(Icons.more_horiz));
      await _tap(tester, find.text('visit.delete_trip'));
      await _tap(tester, find.text('visit.keep'));

      expect(await app.trips.getAll(), hasLength(1));
    });

    testWidgets('given the delete dialog, when the user confirms, '
        'then the trip goes but its records and stories stay', (tester) async {
      final app = await openTrip(tester);
      await _tap(tester, find.byIcon(Icons.more_horiz));
      await _tap(tester, find.text('visit.delete_trip'));
      await _tap(tester, find.text('visit.delete_confirm'));

      expect(await app.trips.getAll(), isEmpty);
      final visits = await app.visits.getAll();
      expect(visits.map((visit) => visit.tripId), [null, null]);
      expect((await app.journeys.getAll()).single.tripId, isNull);
      expect(find.byType(HomeScreen), findsOneWidget);
    });
  });
}
