import 'package:context_app/features/analytics/domain/models/consent_state.dart';
import 'package:context_app/features/analytics/providers.dart';
import 'package:context_app/features/auth/domain/models/auth_user.dart';
import 'package:context_app/features/auth/providers.dart';
import 'package:context_app/features/settings/presentation/screens/about_screen.dart';
import 'package:context_app/features/settings/presentation/screens/account_screen.dart';
import 'package:context_app/features/settings/presentation/screens/settings_screen.dart';
import 'package:context_app/features/settings/providers.dart';
import 'package:context_app/features/subscription/providers.dart';
import 'package:context_app/features/sync/data/local_ownership.dart';
import 'package:context_app/features/sync/domain/models/sync_status.dart';
import 'package:context_app/features/sync/providers.dart';
import 'package:context_app/features/visit/domain/models/visit.dart';
import 'package:context_app/features/visit/providers.dart';
import 'package:context_app/shared/widgets/lorescape/lorescape_widgets.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../fakes/fake_auth_service.dart';
import '../../../../fakes/fake_device_services.dart';
import '../../../../fakes/in_memory_consent_repository.dart';
import '../../../../fakes/in_memory_visit_repository.dart';
import '../../../../helpers/pump_app.dart';
import '../../../../helpers/visit_test_data.dart';

const _anonymous = AuthUser(id: 'anon-1', isAnonymous: true);
const _signedIn = AuthUser(id: 'u1', email: 'a@b.com', displayName: 'A');

void main() {
  setUpAll(initTestEnvironment);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('SettingsScreen', () {
    testWidgets('given only an anonymous session, when the user signs in, '
        'then the page switches to the backup status', (tester) async {
      final auth = FakeAuthService(initialUser: _anonymous);
      await _pump(tester, auth: auth);
      expect(find.text('settings.local_only'), findsOneWidget);

      await tester.tap(find.text('settings.sign_in_backup'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sign_in_google')));
      await tester.pumpAndSettle();

      expect(auth.googleSignInCount, 1);
      expect(find.text('settings.local_only'), findsNothing);
      expect(find.text('settings.backup_done'), findsOneWidget);
    });

    testWidgets('given a free user, when they tap the plan, '
        'then the plans open', (tester) async {
      await _pump(tester);

      await tester.tap(find.text('settings.plan'));
      await tester.pumpAndSettle();

      expect(find.text('plans'), findsOneWidget);
    });

    testWidgets('given a subscriber, when they tap the plan, '
        'then they are not sold it again', (tester) async {
      await _pump(tester, premium: true);
      expect(find.text('settings.plan_unlimited'), findsOneWidget);

      await tester.tap(find.text('settings.plan'));
      await tester.pumpAndSettle();

      expect(find.text('plans'), findsNothing);
    });

    testWidgets('given the reminder is off, when the user turns it on and '
        'allows notifications, then it stays on', (tester) async {
      await _pump(tester);
      expect(_switchIn('settings.reminder', tester), isFalse);

      await tester.tap(find.text('settings.reminder'));
      await tester.pumpAndSettle();

      expect(_switchIn('settings.reminder', tester), isTrue);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('photo_reminder'), isTrue);
    });

    testWidgets('given notifications are refused, when the user turns the '
        'reminder on, then it stays off and says why', (tester) async {
      await _pump(tester, reminder: FakePhotoReminder(allowed: false));

      await tester.tap(find.text('settings.reminder'));
      await tester.pumpAndSettle();

      expect(_switchIn('settings.reminder', tester), isFalse);
      expect(find.text('settings.reminder_denied'), findsOneWidget);
    });

    testWidgets('given the app follows the phone, when the user picks English '
        'and then the phone again, then the choice is kept and dropped', (
      tester,
    ) async {
      await _pump(tester);
      expect(find.text('settings.language_system'), findsOneWidget);

      await tester.tap(find.text('settings.language'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();

      expect(find.text('English'), findsOneWidget);
      expect(
        tester.element(find.byType(SettingsScreen)).locale,
        const Locale('en'),
      );

      await tester.tap(find.text('settings.language'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('settings.language_system').last);
      await tester.pumpAndSettle();

      expect(find.text('settings.language_system'), findsOneWidget);
    });
  });

  group('AccountScreen', () {
    testWidgets('given photos wait for Wi-Fi, when the page opens, '
        'then it says how many and why', (tester) async {
      await _pump(
        tester,
        at: '/settings/account',
        auth: FakeAuthService(initialUser: _signedIn),
        onWifi: false,
        visits: [
          buildVisit(
            photos: [
              buildPhoto('a'),
              buildPhoto('b', remotePath: 'b.jpg'),
              buildPhoto('c', kept: false),
            ],
          ),
        ],
      );

      expect(find.text('a@b.com'), findsOneWidget);
      expect(find.text('settings.backup_waiting'), findsOneWidget);
      expect(find.text('settings.backup_waiting_wifi'), findsOneWidget);
    });

    testWidgets('given the last sync failed, when the page opens, '
        'then it does not claim to be backed up', (tester) async {
      await _pump(
        tester,
        at: '/settings/account',
        auth: FakeAuthService(initialUser: _signedIn),
        syncErrors: ['offline'],
      );

      expect(find.text('settings.backup_incomplete'), findsOneWidget);
      expect(find.text('settings.backup_done'), findsNothing);
    });

    testWidgets('given the user signs out, when they confirm, '
        'then they are signed out and back at settings', (tester) async {
      final auth = FakeAuthService(initialUser: _signedIn);
      await _pump(tester, auth: auth);
      await tester.tap(find.text('settings.backup_done'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('settings.sign_out'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('settings.sign_out').last);
      await tester.pumpAndSettle();

      expect(auth.signOutCount, 1);
      expect(find.byType(AccountScreen), findsNothing);
      expect(find.byType(SettingsScreen), findsOneWidget);
    });

    testWidgets('given local data, when the user clears it, '
        'then it is only cleared after they confirm', (tester) async {
      final store = _FakeOwnershipStore();
      await _pump(
        tester,
        at: '/settings/account',
        auth: FakeAuthService(initialUser: _signedIn),
        store: store,
      );

      await tester.tap(find.text('settings.clear_local_data'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('visit.keep'));
      await tester.pumpAndSettle();
      expect(store.clearCount, 0);

      await tester.tap(find.text('settings.clear_local_data'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('settings.clear_confirm'));
      await tester.pumpAndSettle();
      expect(store.clearCount, 1);
      expect(find.text('settings.cleared'), findsOneWidget);
    });
  });

  group('AboutScreen', () {
    testWidgets('given usage data is shared, when the user turns it off, '
        'then the choice is saved', (tester) async {
      final consent = InMemoryConsentRepository();
      await consent.write(
        ConsentState(enabled: true, updatedAt: DateTime(2024)),
      );
      await _pump(tester, at: '/settings/about', consent: consent);

      await tester.tap(find.text('settings.analytics_consent.title'));
      await tester.pumpAndSettle();

      expect((await consent.read()).enabled, isFalse);
    });

    testWidgets('given the page opens, when the map credits are looked up, '
        'then they can be reached', (tester) async {
      await _pump(tester, at: '/settings/about');

      // 出處是 OpenFreeMap / OSM 的授權義務（見 ADR 0005）。地圖角標是「從
      // 地圖直接可及」那一份，這裡是完整版，兩份都不得移除。
      expect(find.text('settings_map.source_body'), findsOneWidget);
    });

    testWidgets('given only an anonymous session, when the page opens, '
        'then their data and account can still be deleted', (tester) async {
      await _pump(
        tester,
        at: '/settings/about',
        auth: FakeAuthService(initialUser: _anonymous),
      );

      expect(find.byKey(const ValueKey('delete_account_row')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('clear_local_data_row')),
        findsOneWidget,
      );
    });
  });
}

bool _switchIn(String title, WidgetTester tester) => tester
    .widget<LineSwitch>(
      find.descendant(
        of: find.widgetWithText(LineRow, title),
        matching: find.byType(LineSwitch),
      ),
    )
    .value;

class _FakeOwnershipStore implements LocalOwnershipStore {
  int clearCount = 0;

  @override
  Future<int> claimUnowned(String userId) async => 0;

  @override
  Future<void> clearAll() async => clearCount += 1;
}

Future<void> _pump(
  WidgetTester tester, {
  String at = '/',
  FakeAuthService? auth,
  FakePhotoReminder? reminder,
  InMemoryConsentRepository? consent,
  LocalOwnershipStore? store,
  List<Visit> visits = const [],
  List<String> syncErrors = const [],
  bool onWifi = true,
  bool premium = false,
}) async {
  tester.view.physicalSize = const Size(390, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final repository = InMemoryVisitRepository();
  for (final visit in visits) {
    await repository.save(visit);
  }
  await pumpRouterApp(
    tester,
    initialLocation: at,
    routes: [
      GoRoute(path: '/', builder: (_, _) => const SettingsScreen()),
      GoRoute(
        path: '/settings/account',
        builder: (_, _) => const AccountScreen(),
      ),
      GoRoute(path: '/settings/about', builder: (_, _) => const AboutScreen()),
      GoRoute(
        path: '/subscription',
        builder: (_, _) => const Scaffold(body: Text('plans')),
      ),
    ],
    overrides: [
      authServiceProvider.overrideWithValue(auth ?? FakeAuthService()),
      appVersionStringProvider.overrideWith((_) async => 'Lorescape 9.9.9'),
      isPremiumProvider.overrideWithValue(premium),
      photoReminderProvider.overrideWithValue(reminder ?? FakePhotoReminder()),
      consentRepositoryProvider.overrideWithValue(
        consent ?? InMemoryConsentRepository(),
      ),
      networkMonitorProvider.overrideWithValue(
        FakeNetworkMonitor(onWifi: onWifi),
      ),
      visitRepositoryProvider.overrideWithValue(repository),
      localOwnershipStoresProvider.overrideWithValue([?store]),
      syncStatusProvider.overrideWith(
        (_) => SyncStatus(
          finishedAt: DateTime.now(),
          pushed: 0,
          pulled: 0,
          errors: syncErrors,
        ),
      ),
    ],
  );
  await tester.pumpAndSettle();
}
