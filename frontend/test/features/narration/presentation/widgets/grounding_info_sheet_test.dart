import 'package:context_app/features/narration/domain/models/grounding_info.dart';
import 'package:context_app/features/narration/presentation/widgets/grounding_info_sheet.dart';
import 'package:context_app/shared/widgets/lorescape/lorescape_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('GroundingInfoSheet', () {
    testWidgets('lists every source with title and site', (tester) async {
      final grounding = GroundingInfo.fromRaw(
        sources: const [
          GroundingSource(uri: 'https://a.example.com', title: 'A'),
          GroundingSource(uri: 'https://b.example.com', title: 'B'),
        ],
      )!;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: GroundingInfoSheet(grounding: grounding)),
        ),
      );

      expect(find.text('narration.sources_title'), findsOneWidget);
      expect(find.text('A'), findsOneWidget);
      expect(find.text('B'), findsOneWidget);
      expect(find.text('a.example.com'), findsOneWidget);
      expect(find.text('b.example.com'), findsOneWidget);
    });

    testWidgets('lists nothing when no sources present', (tester) async {
      final grounding = GroundingInfo.fromRaw(
        webSearchQueries: const ['taipei 101'],
      )!;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: GroundingInfoSheet(grounding: grounding)),
        ),
      );

      expect(find.byType(LineRow), findsNothing);
    });
  });
}
