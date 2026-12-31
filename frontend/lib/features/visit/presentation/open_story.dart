import 'package:context_app/features/explore/domain/models/place.dart';
import 'package:context_app/features/journey/domain/models/journey_entry.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// 重聽已經聽過的故事。全文存在紀錄裡，不會再生成一次，也不佔每日額度。
Future<void> replayStory(BuildContext context, JourneyEntry entry) =>
    context.pushNamed(
      'player',
      extra: {
        'place': entry.place.toPlace(),
        'narrationContent': entry.narrationContent,
        'autoPlay': true,
      },
    );

/// 聽 [place] 的故事；[heard] 裡有這個地點的就直接重聽。
Future<void> openStory(
  BuildContext context, {
  required Place place,
  required Iterable<JourneyEntry> heard,
}) {
  final entry = heard.where((entry) => entry.place.id == place.id).firstOrNull;
  return entry == null
      ? context.pushNamed('config', extra: place)
      : replayStory(context, entry);
}
