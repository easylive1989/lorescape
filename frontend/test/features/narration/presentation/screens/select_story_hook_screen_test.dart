import 'dart:async';

import 'package:context_app/core/errors/app_error.dart';
import 'package:context_app/features/analytics/domain/models/analytics_event.dart';
import 'package:context_app/features/analytics/domain/models/hooks_outcome.dart';
import 'package:context_app/features/analytics/providers.dart';
import 'package:context_app/features/narration/domain/errors/narration_error.dart';
import 'package:context_app/features/explore/domain/models/place.dart';
import 'package:context_app/features/journey/providers.dart';
import 'package:context_app/features/narration/domain/models/story_hook.dart';
import 'package:context_app/features/narration/domain/services/story_hook_service.dart';
import 'package:context_app/features/narration/presentation/screens/select_story_hook_screen.dart';
import 'package:context_app/features/narration/providers.dart';
import 'package:context_app/features/settings/domain/models/language.dart';
import 'package:context_app/features/subscription/providers.dart';
import 'package:context_app/features/trip/providers.dart';
import 'package:context_app/features/visit/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../../../fakes/fake_narration_service.dart';
import '../../../../fakes/fake_subscription_service.dart';
import '../../../../fakes/fake_tts_service.dart';
import '../../../../fakes/in_memory_journey_repository.dart';
import '../../../../fakes/in_memory_trip_repository.dart';
import '../../../../fakes/in_memory_visit_repository.dart';
import '../../../../fakes/recording_analytics_service.dart';
import '../../../../helpers/pump_app.dart';
import '../../../../helpers/test_data.dart';

/// Fake [StoryHookService] returning a fixed list (or throwing).
///
/// When [gate] is provided, the future stays pending until the gate is
/// completed — useful for asserting the loading state.
class _FakeStoryHookService implements StoryHookService {
  final List<StoryHook> hooks;
  final Object? error;
  final Completer<void>? gate;

  _FakeStoryHookService({this.hooks = const [], this.error, this.gate});

  @override
  Future<List<StoryHook>> generateHooks({
    required Place place,
    required Language language,
  }) async {
    if (gate != null) await gate!.future;
    if (error != null) throw error!;
    return hooks;
  }
}

const _hook1 = StoryHook(
  id: 'fire-1908',
  title: '1908 大火',
  teaser: '一場廚房裡的火，差點燒掉整座廟。',
);
const _hook2 = StoryHook(
  id: 'monk-tale',
  title: '住持的傳說',
  teaser: '住持的女兒和一位日本軍官的故事。',
);

void main() {
  setUpAll(() async {
    await initTestEnvironment();
  });

  group('SelectStoryHookScreen', () {
    testWidgets('given a place, when the screen loads, '
        'then the place name is rendered', (tester) async {
      final place = buildPlace(name: 'Fushimi Inari');

      await _pumpScreen(tester, place: place);

      expect(find.text(place.name), findsOneWidget);
    });

    testWidgets('given the hook service is still loading, '
        'then the screen says it is looking up the place', (tester) async {
      final gate = Completer<void>();
      await _pumpScreen(
        tester,
        hookService: _FakeStoryHookService(gate: gate),
        settle: false,
      );
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('story_hook.looking'), findsOneWidget);
      expect(find.text('story_hook.listen'), findsNothing);

      gate.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('given a story is being made, when the user goes to take '
        'photos, then the player opens once they come back', (tester) async {
      final narrationService = FakeNarrationService()..gate = Completer<void>();
      await _pumpScreenWithRouter(
        tester,
        hookService: _FakeStoryHookService(hooks: const [_hook1]),
        narrationService: narrationService,
      );

      await tester.tap(find.text('story_hook.listen'));
      await _pumpFrames(tester);
      expect(find.text('story_hook.step_writing'), findsOneWidget);
      await tester.tap(find.text('story_hook.take_photos'));
      await _pumpFrames(tester);
      expect(find.byKey(const Key('record-screen')), findsOneWidget);

      narrationService.gate!.complete();
      await _pumpFrames(tester);
      expect(
        find.byKey(const Key('record-screen')),
        findsOneWidget,
        reason: '拍到一半不能被故事打斷',
      );

      await tester.tap(find.byKey(const Key('record-done')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('player-screen')), findsOneWidget);
    });

    test('given a story is being made for one place, when another place '
        'is opened, then it does not take over that story', () async {
      final narrationService = FakeNarrationService()..gate = Completer<void>();
      final container = ProviderContainer(
        overrides: _overrides(narrationService: narrationService),
      );
      addTearDown(container.dispose);

      final making = container
          .read(narrationGenerationControllerProvider('a').notifier)
          .generate(
            place: buildPlace(id: 'a'),
            language: Language.english,
          );

      expect(
        container.read(narrationGenerationControllerProvider('a')).isGenerating,
        isTrue,
      );
      expect(
        container.read(narrationGenerationControllerProvider('b')).isIdle,
        isTrue,
      );
      narrationService.gate!.complete();
      await making;
    });

    testWidgets('given hooks load successfully, '
        'then both hook titles and teasers are rendered', (tester) async {
      await _pumpScreen(
        tester,
        hookService: _FakeStoryHookService(hooks: const [_hook1, _hook2]),
      );

      expect(find.text('story_hook.title'), findsOneWidget);
      expect(find.text(_hook1.title), findsOneWidget);
      expect(find.text(_hook1.teaser), findsOneWidget);
      expect(find.text(_hook2.title), findsOneWidget);
    });

    testWidgets('given the service returns an empty list, '
        'then the story can still be listened to without a topic', (
      tester,
    ) async {
      await _pumpScreen(
        tester,
        hookService: _FakeStoryHookService(hooks: const []),
      );

      expect(find.text('story_hook.listen'), findsOneWidget);
    });

    testWidgets('given the service throws, '
        'then the story can still be listened to without a topic', (
      tester,
    ) async {
      await _pumpScreen(
        tester,
        hookService: _FakeStoryHookService(
          error: const AppError(type: NarrationError.networkError),
        ),
      );

      expect(find.text('story_hook.listen'), findsOneWidget);
    });

    testWidgets('given the service throws insufficientSource, '
        'then the no-story message is shown and the listen button is NOT', (
      tester,
    ) async {
      await _pumpScreen(
        tester,
        hookService: _FakeStoryHookService(
          error: const AppError(type: NarrationError.insufficientSource),
        ),
      );

      expect(find.text('story_hook.insufficient_source_title'), findsOneWidget);
      expect(find.text('story_hook.insufficient_source_body'), findsOneWidget);
      expect(find.text('story_hook.listen'), findsNothing);
    });

    testWidgets('given a hook card, when tapped, '
        'then narration generation is triggered with that hook', (
      tester,
    ) async {
      final narrationService = FakeNarrationService();

      await _pumpScreenWithRouter(
        tester,
        hookService: _FakeStoryHookService(hooks: const [_hook1]),
        narrationService: narrationService,
      );

      await _listenTo(tester, _hook1);
      await tester.pumpAndSettle();

      expect(narrationService.lastHook, equals(_hook1));
    });

    testWidgets('given the fallback state, when the listen button is tapped, '
        'then narration generation is triggered without a hook', (
      tester,
    ) async {
      final narrationService = FakeNarrationService();

      await _pumpScreenWithRouter(
        tester,
        hookService: _FakeStoryHookService(hooks: const []),
        narrationService: narrationService,
      );

      await tester.tap(find.text('story_hook.listen'));
      await tester.pumpAndSettle();

      expect(narrationService.lastHook, isNull);
      expect(narrationService.lastPlace, isNotNull);
    });

    testWidgets(
      'given two hooks are returned, when the user taps the second one, '
      'then requested / returned / selected are recorded with its index',
      (tester) async {
        final analytics = RecordingAnalyticsService();

        await _pumpScreenWithRouter(
          tester,
          hookService: _FakeStoryHookService(hooks: const [_hook1, _hook2]),
          analytics: analytics,
        );

        await _listenTo(tester, _hook2);
        await tester.pumpAndSettle();

        expect(analytics.types, [
          'hooks_requested',
          'hooks_returned',
          'hook_selected',
          'story_generation_requested',
          'story_generation_returned',
        ]);

        final returned = analytics.firstOfType<HooksReturned>()!;
        expect(returned.outcome, HooksOutcome.success);
        expect(returned.hookCount, 2);

        final selected = analytics.firstOfType<HookSelected>()!;
        expect(selected.hookIndex, 1);
        expect(selected.hookCount, 2);
        expect(selected.placeId, isNotEmpty);
        expect(selected.language, 'zh-TW');

        final generated = analytics.firstOfType<StoryGenerationReturned>()!;
        expect(generated.outcome, 'success');
        expect(generated.usedHook, isTrue);
        expect(generated.contentLength, greaterThan(0));
      },
    );

    testWidgets('given no hooks were returned, when the user listens anyway, '
        'then the outcome is empty and the selection is flagged as default', (
      tester,
    ) async {
      final analytics = RecordingAnalyticsService();

      await _pumpScreenWithRouter(
        tester,
        hookService: _FakeStoryHookService(hooks: const []),
        analytics: analytics,
      );

      await tester.tap(find.text('story_hook.listen'));
      await tester.pumpAndSettle();

      expect(
        analytics.firstOfType<HooksReturned>()!.outcome,
        HooksOutcome.empty,
      );
      // 沒挑角度時不送假的位置，靠 hook_index == null 分流。
      expect(analytics.firstOfType<HookSelected>()!.hookIndex, isNull);
    });

    testWidgets('given the source is insufficient, when the screen loads, '
        'then the outcome is recorded as insufficient_source', (tester) async {
      final analytics = RecordingAnalyticsService();

      await _pumpScreen(
        tester,
        hookService: _FakeStoryHookService(
          error: const AppError(type: NarrationError.insufficientSource),
        ),
        analytics: analytics,
      );

      // 「沒給角度」與「給了角度沒人挑」必須分得出來，否則漏斗無法解讀。
      expect(analytics.types, ['hooks_requested', 'hooks_returned']);
      expect(
        analytics.firstOfType<HooksReturned>()!.outcome,
        HooksOutcome.insufficientSource,
      );
    });

    testWidgets(
      'given the backend reports quota exhausted, when a hook is tapped, '
      'then the paywall opens instead of an error dialog',
      (tester) async {
        await pumpRouterApp(
          tester,
          routes: [
            GoRoute(
              path: '/',
              builder: (_, __) => SelectStoryHookScreen(place: buildPlace()),
            ),
            GoRoute(
              path: '/subscription',
              builder: (_, __) => const Scaffold(
                key: Key('subscription-screen'),
                body: SizedBox.shrink(),
              ),
            ),
          ],
          overrides: _overrides(
            hookService: _FakeStoryHookService(hooks: const [_hook1]),
            narrationService: FakeNarrationService(
              error: const AppError(type: NarrationError.freeQuotaExceeded),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await _listenTo(tester, _hook1);
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('subscription-screen')), findsOneWidget);
        expect(find.text('story_hook.generation_failed'), findsNothing);
      },
    );

    testWidgets('given the user completes a purchase from the quota paywall, '
        'when they return, then the same hook regenerates automatically '
        'and the player opens without a second tap', (tester) async {
      final narrationService = FakeNarrationService(
        error: const AppError(type: NarrationError.freeQuotaExceeded),
      );

      await pumpRouterApp(
        tester,
        routes: [
          GoRoute(
            path: '/',
            builder: (_, __) => SelectStoryHookScreen(place: buildPlace()),
          ),
          GoRoute(
            path: '/subscription',
            builder: (context, __) => Scaffold(
              key: const Key('subscription-screen'),
              body: ElevatedButton(
                key: const Key('fake-purchase-button'),
                onPressed: () => context.pop(true),
                child: const Text('buy'),
              ),
            ),
          ),
          GoRoute(
            name: 'player',
            path: '/player',
            builder: (_, __) => const Scaffold(
              key: Key('player-screen'),
              body: SizedBox.shrink(),
            ),
          ),
        ],
        overrides: _overrides(
          hookService: _FakeStoryHookService(hooks: const [_hook1]),
          narrationService: narrationService,
        ),
      );
      await tester.pumpAndSettle();

      await _listenTo(tester, _hook1);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('subscription-screen')), findsOneWidget);

      // 模擬購買成功——webhook／live check 已經補上權益，這次不再擋。
      narrationService.error = null;
      await tester.tap(find.byKey(const Key('fake-purchase-button')));
      await tester.pumpAndSettle();

      // 沒有停在角度列表要求再點一次，而是直接進了播放器——同一個 hook
      // 自動續作。
      expect(find.byKey(const Key('player-screen')), findsOneWidget);
      expect(narrationService.lastHook, equals(_hook1));
    });

    testWidgets(
      'given a router, when a hook is tapped and generation succeeds, '
      'then the player route is pushed with the narration content',
      (tester) async {
        final extras = <Object?>[];
        final journeyRepo = InMemoryJourneyRepository();

        await pumpRouterApp(
          tester,
          routes: [
            GoRoute(
              path: '/',
              builder: (_, __) => SelectStoryHookScreen(place: buildPlace()),
            ),
            GoRoute(
              name: 'player',
              path: '/player',
              builder: (_, state) {
                extras.add(state.extra);
                return const Scaffold(
                  key: Key('player-screen'),
                  body: SizedBox.shrink(),
                );
              },
            ),
          ],
          overrides: [
            narrationServiceProvider.overrideWithValue(FakeNarrationService()),
            storyHookServiceProvider.overrideWithValue(
              _FakeStoryHookService(hooks: const [_hook1]),
            ),
            journeyRepositoryProvider.overrideWithValue(journeyRepo),
            tripRepositoryProvider.overrideWithValue(InMemoryTripRepository()),
            visitRepositoryProvider.overrideWithValue(
              InMemoryVisitRepository(),
            ),
          ],
        );
        await tester.pumpAndSettle();

        await _listenTo(tester, _hook1);
        await tester.pumpAndSettle();

        expect(extras, hasLength(1));
        final extra = extras.single as Map<String, dynamic>;
        expect(extra['place'], isNotNull);
        expect(extra['narrationContent'], isNotNull);
        expect(extra['autoPlay'], isTrue);
        expect(extra['storyTitle'], equals(_hook1.title));

        final saved = await journeyRepo.getAll();
        expect(saved, hasLength(1));
        expect(saved.single.storyHook, equals(_hook1));
      },
    );
  });
}

Future<void> _pumpScreen(
  WidgetTester tester, {
  Place? place,
  _FakeStoryHookService? hookService,
  FakeNarrationService? narrationService,
  bool settle = true,
  RecordingAnalyticsService? analytics,
}) async {
  await pumpScreen(
    tester,
    child: SelectStoryHookScreen(place: place ?? buildPlace()),
    overrides: _overrides(
      hookService: hookService,
      narrationService: narrationService,
      analytics: analytics,
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  }
}

/// Pumps the screen under a GoRouter with a stub `player` route, so that
/// the screen's success-listener can navigate without throwing.
Future<void> _pumpScreenWithRouter(
  WidgetTester tester, {
  Place? place,
  _FakeStoryHookService? hookService,
  FakeNarrationService? narrationService,
  RecordingAnalyticsService? analytics,
}) async {
  await pumpRouterApp(
    tester,
    routes: [
      GoRoute(
        path: '/',
        builder: (_, __) => SelectStoryHookScreen(place: place ?? buildPlace()),
      ),
      GoRoute(
        name: 'player',
        path: '/player',
        builder: (_, __) =>
            const Scaffold(key: Key('player-screen'), body: SizedBox.shrink()),
      ),
      GoRoute(
        path: '/record',
        builder: (context, _) => Scaffold(
          key: const Key('record-screen'),
          body: TextButton(
            key: const Key('record-done'),
            onPressed: context.pop,
            child: const Text('done'),
          ),
        ),
      ),
    ],
    overrides: _overrides(
      hookService: hookService,
      narrationService: narrationService,
      analytics: analytics,
    ),
  );
  await tester.pumpAndSettle();
}

List<Override> _overrides({
  _FakeStoryHookService? hookService,
  FakeNarrationService? narrationService,
  RecordingAnalyticsService? analytics,
}) {
  return [
    // 一律 override：畫面載入就會送 hooks_requested，不攔的話會摸到真的
    // FirebaseAnalytics.instance（測試環境沒有 Firebase，直接炸）。
    analyticsServiceProvider.overrideWithValue(
      analytics ?? RecordingAnalyticsService(),
    ),
    narrationServiceProvider.overrideWithValue(
      narrationService ?? FakeNarrationService(),
    ),
    storyHookServiceProvider.overrideWithValue(
      hookService ?? _FakeStoryHookService(hooks: const [_hook1]),
    ),
    journeyRepositoryProvider.overrideWithValue(InMemoryJourneyRepository()),
    tripRepositoryProvider.overrideWithValue(InMemoryTripRepository()),
    visitRepositoryProvider.overrideWithValue(InMemoryVisitRepository()),
    ttsServiceProvider.overrideWithValue(FakeTtsService()),
    subscriptionServiceProvider.overrideWithValue(FakeSubscriptionService()),
  ];
}

/// 挑一段，再按下「聽這個故事」。
Future<void> _listenTo(WidgetTester tester, StoryHook hook) async {
  await tester.ensureVisible(find.text(hook.title));
  await tester.tap(find.text(hook.title));
  await tester.pump();
  await tester.tap(find.text('story_hook.listen'));
}

/// 做故事時有一直轉的圈，不能用 pumpAndSettle。
Future<void> _pumpFrames(WidgetTester tester) async {
  for (var i = 0; i < 6; i += 1) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}
