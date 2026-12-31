// 用真的 router 走，因為看完之後要去哪裡是它的 redirect 決定的。

import 'package:context_app/app/config/router_config.dart';
import 'package:context_app/features/analytics/providers.dart';
import 'package:context_app/features/auth/providers.dart';
import 'package:context_app/features/explore/providers.dart';
import 'package:context_app/features/journey/providers.dart';
import 'package:context_app/features/onboarding/providers.dart';
import 'package:context_app/features/trip/providers.dart';
import 'package:context_app/features/visit/presentation/screens/home_screen.dart';
import 'package:context_app/features/visit/presentation/screens/record_screen.dart';
import 'package:context_app/features/visit/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../fakes/fake_auth_service.dart';
import '../../../../fakes/fake_camera_session.dart';
import '../../../../fakes/fake_location_service.dart';
import '../../../../fakes/fake_places_repository.dart';
import '../../../../fakes/in_memory_journey_repository.dart';
import '../../../../fakes/in_memory_onboarding_repository.dart';
import '../../../../fakes/in_memory_trip_repository.dart';
import '../../../../fakes/in_memory_visit_repository.dart';
import '../../../../helpers/pump_app.dart';

void main() {
  setUpAll(initTestEnvironment);

  testWidgets('given a first launch, when the user agrees to start, '
      'then the camera opens on top of home', (tester) async {
    final onboarding = InMemoryOnboardingRepository();
    await _launch(tester, onboarding: onboarding);

    await tester.tap(find.text('onboarding.start'));
    await tester.pumpAndSettle();
    expect(find.text('onboarding.permissions_title'), findsOneWidget);
    await tester.tap(find.text('onboarding.allow'));
    await tester.pumpAndSettle();

    expect(find.byType(RecordScreen), findsOneWidget);
    expect(onboarding.markWelcomeDoneCalls, 1);
  });

  testWidgets('given the permission page, when the user says not now, '
      'then home opens without the camera', (tester) async {
    await _launch(tester);
    await tester.tap(find.text('onboarding.start'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('onboarding.not_now'));
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(RecordScreen), findsNothing);
  });

  testWidgets('given a returning user, when they sign in, '
      'then home opens right away', (tester) async {
    final auth = FakeAuthService();
    await _launch(tester, auth: auth);

    await tester.tap(find.text('onboarding.sign_in'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sign_in_apple')));
    await tester.pumpAndSettle();

    expect(auth.appleSignInCount, 1);
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('given sign-in fails, when the user tries, '
      'then the panel stays and says so', (tester) async {
    final onboarding = InMemoryOnboardingRepository();
    await _launch(
      tester,
      onboarding: onboarding,
      auth: FakeAuthService()..shouldFailSignIn = true,
    );

    await tester.tap(find.text('onboarding.sign_in'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sign_in_google')));
    await tester.pumpAndSettle();
    expect(find.text('settings.sign_in_failed'), findsOneWidget);

    await tester.tap(find.text('auth.not_now'));
    await tester.pumpAndSettle();
    expect(find.text('onboarding.welcome_title'), findsOneWidget);
    expect(onboarding.markWelcomeDoneCalls, 0);
  });
}

Future<void> _launch(
  WidgetTester tester, {
  InMemoryOnboardingRepository? onboarding,
  FakeAuthService? auth,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await pumpRouterConfig(
    tester,
    router: routerProvider,
    overrides: [
      // 不碰 Firebase。
      routeObserversProvider.overrideWithValue(const []),
      onboardingRepositoryProvider.overrideWithValue(
        onboarding ?? InMemoryOnboardingRepository(),
      ),
      authServiceProvider.overrideWithValue(auth ?? FakeAuthService()),
      visitRepositoryProvider.overrideWithValue(InMemoryVisitRepository()),
      tripRepositoryProvider.overrideWithValue(InMemoryTripRepository()),
      journeyRepositoryProvider.overrideWithValue(InMemoryJourneyRepository()),
      cameraSessionFactoryProvider.overrideWithValue(FakeCameraSession.new),
      locationServiceProvider.overrideWithValue(FakeLocationService()),
      placesRepositoryProvider.overrideWithValue(FakePlacesRepository()),
    ],
  );
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}
