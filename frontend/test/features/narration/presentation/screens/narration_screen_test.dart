import 'package:context_app/features/explore/domain/models/place.dart';
import 'package:context_app/features/narration/domain/models/grounding_info.dart';
import 'package:context_app/features/narration/domain/models/narration_content.dart';
import 'package:context_app/features/narration/presentation/screens/narration_screen.dart';
import 'package:context_app/features/narration/providers.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../fakes/fake_tts_service.dart';
import '../../../../helpers/pump_app.dart';
import '../../../../helpers/test_data.dart';

void main() {
  setUpAll(() async {
    await initTestEnvironment();
  });

  group('NarrationScreen', () {
    testWidgets('given a story, when the screen loads, '
        'then its title, the place and every sentence are shown', (
      tester,
    ) async {
      final content = buildNarrationContent();

      await _givenNarrationScreen(
        tester,
        place: buildPlace(name: 'St Peters'),
        content: content,
        storyTitle: 'The Hundred-Year Gamble',
      );

      expect(find.text('The Hundred-Year Gamble'), findsOneWidget);
      expect(find.text('St Peters'), findsOneWidget);
      expect(find.text(content.segments.first.text), findsOneWidget);
    });

    testWidgets('given no story title, when the screen loads, '
        'then the place name is the title and appears once', (tester) async {
      await _givenNarrationScreen(
        tester,
        place: buildPlace(name: 'St Peters'),
        content: buildNarrationContent(),
      );

      expect(find.text('St Peters'), findsOneWidget);
    });

    testWidgets('given a story grounded on web sources, when the user taps the '
        'sources, then they are listed', (tester) async {
      await _givenNarrationScreen(
        tester,
        place: buildPlace(),
        content: buildNarrationContent(
          grounding: const GroundingInfo(
            renderedContent: null,
            webSearchQueries: ['kinkakuji history'],
            sources: [
              GroundingSource(uri: 'https://a.example', title: 'Source A'),
              GroundingSource(uri: 'https://b.example', title: 'Source B'),
            ],
          ),
        ),
      );

      await tester.tap(find.text('narration.sources'));
      await tester.pumpAndSettle();

      expect(find.text('Source A'), findsOneWidget);
      expect(find.text('Source B'), findsOneWidget);
    });

    testWidgets('given a story, when the user taps a sentence, '
        'then it plays from there', (tester) async {
      final tts = FakeTtsService();
      final content = buildNarrationContent(text: 'One. Two. Three.');
      await _givenNarrationScreen(
        tester,
        place: buildPlace(),
        content: content,
        tts: tts,
      );
      await _whenInitializationCompletes(tester);

      final last = content.segments.last.text;
      await tester.ensureVisible(find.text(last));
      await tester.tap(find.text(last));
      await tester.pump(const Duration(milliseconds: 50));

      expect(tts.speakCount, 1);
      expect(tts.lastSpokenText, contains(last));
    });

    testWidgets('given a story, when the user taps the speed, '
        'then it reads faster', (tester) async {
      final tts = FakeTtsService();
      await _givenNarrationScreen(
        tester,
        place: buildPlace(),
        content: buildNarrationContent(),
        tts: tts,
      );
      await _whenInitializationCompletes(tester);

      await tester.tap(find.text('1.0×'));
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('1.25×'), findsOneWidget);
    });

    testWidgets('given narration without grounding, when the reader renders, '
        'then no source footer is shown', (tester) async {
      await _givenNarrationScreen(
        tester,
        place: buildPlace(),
        content: buildNarrationContent(),
      );

      expect(find.text('narration.sources'), findsNothing);
    });

    testWidgets(
      'given autoPlay is true, when the screen finishes initialising, '
      'then the TTS fake receives a speak command',
      (tester) async {
        final tts = FakeTtsService();
        final content = buildNarrationContent();

        await _givenNarrationScreen(
          tester,
          place: buildPlace(),
          content: content,
          autoPlay: true,
          tts: tts,
        );
        await _whenInitializationCompletes(tester);

        _thenTtsReceivedSpeakCommand(tts);
      },
    );

    testWidgets(
      'given autoPlay is false, when the screen finishes initialising, '
      'then the TTS fake is not asked to speak',
      (tester) async {
        final tts = FakeTtsService();

        await _givenNarrationScreen(
          tester,
          place: buildPlace(),
          content: buildNarrationContent(),
          tts: tts,
        );
        await _whenInitializationCompletes(tester);

        _thenTtsDidNotSpeak(tts);
      },
    );
  });
}

Future<void> _givenNarrationScreen(
  WidgetTester tester, {
  required Place place,
  required NarrationContent content,
  bool autoPlay = false,
  String? storyTitle,
  FakeTtsService? tts,
}) async {
  final resolvedTts = tts ?? FakeTtsService();
  await pumpScreen(
    tester,
    child: NarrationScreen(
      place: place,
      narrationContent: content,
      storyTitle: storyTitle,
      autoPlay: autoPlay,
    ),
    overrides: [ttsServiceProvider.overrideWithValue(resolvedTts)],
  );
  // Initial addPostFrameCallback schedules initializeWithContent.
  await tester.pump(const Duration(milliseconds: 10));
}

Future<void> _whenInitializationCompletes(WidgetTester tester) async {
  // initializeWithContent awaits initialize() and setLanguage() before
  // transitioning to the ready state.
  await tester.pump(const Duration(milliseconds: 20));
  await tester.pump(const Duration(milliseconds: 20));
  await tester.pump(const Duration(milliseconds: 20));
}

void _thenTtsReceivedSpeakCommand(FakeTtsService tts) {
  expect(tts.speakCount, greaterThanOrEqualTo(1));
}

void _thenTtsDidNotSpeak(FakeTtsService tts) {
  expect(tts.speakCount, equals(0));
}
