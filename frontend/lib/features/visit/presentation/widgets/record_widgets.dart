import 'package:context_app/app/config/lorescape_tokens.dart';
import 'package:context_app/features/journey/domain/models/journey_entry.dart';
import 'package:context_app/features/visit/domain/models/trip_record.dart';
import 'package:context_app/features/visit/presentation/open_story.dart';
import 'package:context_app/features/visit/presentation/widgets/visit_photo_image.dart';
import 'package:context_app/shared/widgets/lorescape/lorescape_widgets.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// 還沒取名的地點用後備文字。
String placeLabel(String name) =>
    name.isEmpty ? 'visit.unnamed_place'.tr() : name;

String tripLabel(TripRecord record) =>
    record.trip?.name ?? 'visit.unsorted'.tr();

/// 打開整趟旅程；不屬於任何旅程的那些有自己的頁面。
void openTripRecord(BuildContext context, TripRecord record) {
  final trip = record.trip;
  context.push(trip == null ? '/unsorted' : '/trip/${trip.id}');
}

/// `2026/12/30 – 12/31`；[withYear] 為 false 時只在跨年才寫年份。
String dateRangeLabel(TripRecord record, {bool withYear = true}) {
  final start = record.startDate;
  final end = record.endDate;
  if (start == null || end == null) return '';
  final sameYear = start.year == end.year;
  final first = withYear || !sameYear
      ? '${start.year}/${start.month}/${start.day}'
      : '${start.month}/${start.day}';
  if (DateUtils.isSameDay(start, end)) return first;
  final last = '${end.month}/${end.day}';
  return sameYear ? '$first – $last' : '$first – ${end.year}/$last';
}

/// 一趟旅程的代表畫面：封面照片；沒拍照就用聽過的故事的配圖。
class TripCover extends StatelessWidget {
  const TripCover({super.key, required this.record});

  final TripRecord record;

  @override
  Widget build(BuildContext context) {
    final photo = record.cover;
    if (photo != null) return VisitPhotoImage(photo);
    final imageUrl = record.stories
        .map((story) => story.place.imageUrl)
        .nonNulls
        .lastOrNull;
    return RemoteImage(imageUrl);
  }
}

/// 聽過的故事，點了就再聽一次。
class HeardStoryPill extends StatelessWidget {
  const HeardStoryPill(this.entry, {super.key});

  final JourneyEntry entry;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final title = entry.storyHook?.title ?? 'visit.story'.tr();
    return Semantics(
      button: true,
      hint: 'visit.replay'.tr(),
      child: Material(
        color: tokens.clayTint,
        borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => replayStory(context, entry),
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.fromLTRB(12, 8, 16, 8),
            child: Row(
              children: [
                Icon(Icons.play_arrow_rounded, size: 24, color: tokens.clay),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.4,
                      fontWeight: FontWeight.w700,
                      color: tokens.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
