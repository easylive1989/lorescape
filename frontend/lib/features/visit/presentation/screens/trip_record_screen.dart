import 'package:context_app/app/config/lorescape_tokens.dart';
import 'package:context_app/app/config/theme_config.dart';
import 'package:context_app/features/explore/providers.dart';
import 'package:context_app/features/visit/domain/models/trip_record.dart';
import 'package:context_app/features/visit/domain/models/visit.dart';
import 'package:context_app/features/visit/presentation/screens/visit_photos_screen.dart';
import 'package:context_app/features/visit/presentation/widgets/record_timeline.dart';
import 'package:context_app/features/visit/presentation/widgets/record_widgets.dart';
import 'package:context_app/features/visit/presentation/widgets/share_trip_panel.dart';
import 'package:context_app/features/visit/presentation/widgets/story_actions.dart';
import 'package:context_app/features/visit/presentation/widgets/trip_details_panel.dart';
import 'package:context_app/features/visit/providers.dart';
import 'package:context_app/shared/widgets/adaptive/adaptive_widgets.dart';
import 'package:context_app/shared/widgets/lorescape/lorescape_widgets.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

/// 一整趟旅程從頭看到尾：封面、路線、每一天的地點、照片與心得。
class TripRecordScreen extends ConsumerWidget {
  const TripRecordScreen({super.key, required this.tripId});

  final String tripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final records = ref.watch(tripRecordsProvider);
    final record = records.valueOrNull
        ?.where((record) => record.trip?.id == tripId)
        .firstOrNull;
    if (record != null) return _TripRecordView(record: record);
    return Scaffold(
      appBar: AppBar(),
      body: Center(
        child: records.isLoading
            ? const AdaptiveProgressIndicator()
            : Text(
                records.hasError
                    ? 'visit.load_error'.tr()
                    : 'visit.trip_empty'.tr(),
                style: Theme.of(context).textTheme.bodyLarge,
              ),
      ),
    );
  }
}

class _TripRecordView extends StatelessWidget {
  const _TripRecordView({required this.record});

  final TripRecord record;

  static const double _heroHeight = 508;

  @override
  Widget build(BuildContext context) {
    final hasRoute = record.stops.any((stop) => stop.coordinates != null);
    final days = record.days;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: statusBarStyleOf(context),
      child: Scaffold(
        body: Stack(
          children: [
            CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: PhotoHero(
                    image: TripCover(record: record),
                    height: _heroHeight,
                    child: _HeroText(record: record),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                  sliver: SliverList.list(
                    children: [
                      if (hasRoute) ...[
                        _RouteMap(record: record),
                        const SizedBox(height: 30),
                      ],
                      if (days.isEmpty)
                        Text(
                          'visit.trip_empty'.tr(),
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      for (final (index, day) in days.indexed) ...[
                        if (index > 0) const SizedBox(height: 34),
                        TimelineDayHeader(
                          label: 'visit.day_number'.tr(
                            args: ['${record.dayNumber(day.date)}'],
                          ),
                          date: day.date,
                        ),
                        for (final (index, stop) in day.stops.indexed)
                          _TripStop(
                            key: ValueKey(stop.id),
                            stop: stop,
                            isLastOfDay: index == day.stops.length - 1,
                          ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: TopButtons(
                leading: const BackRoundButton(onPhoto: true),
                actions: [
                  RoundButton(
                    icon: Icons.ios_share,
                    label: 'visit.share'.tr(),
                    tooltip: 'visit.share_trip'.tr(),
                    onPhoto: true,
                    onPressed: record.stops.isEmpty
                        ? null
                        : () => showShareTripPanel(context, record),
                  ),
                  RoundButton(
                    icon: Icons.more_horiz,
                    tooltip: 'visit.more'.tr(),
                    onPhoto: true,
                    onPressed: () => _showDetails(context),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showDetails(BuildContext context) async {
    final isDeleted = await showTripDetailsPanel(context, record);
    if (isDeleted && context.mounted) context.pop();
  }
}

class _HeroText extends StatelessWidget {
  const _HeroText({required this.record});

  final TripRecord record;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        tripLabel(record),
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.displayLarge?.copyWith(
          fontSize: 40,
          height: 1.3,
          letterSpacing: 0,
          color: Colors.white,
        ),
      ),
      Text(
        dateRangeLabel(record),
        style: numeralStyle(fontSize: 18, color: Colors.white),
      ),
      Text(
        'visit.summary_kept'.tr(
          namedArgs: {
            'places': '${record.stops.length}',
            'photos': '${record.keptPhotos.length}',
          },
        ),
        style: const TextStyle(fontSize: 15, height: 1.6, color: Colors.white),
      ),
    ],
  );
}

/// 這趟走過的順序。只給看，不能拖：放在可捲動的頁面裡會跟捲動搶手勢。
class _RouteMap extends StatelessWidget {
  const _RouteMap({required this.record});

  final TripRecord record;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final points = [
      for (final stop in record.stops)
        if (stop.coordinates case (final latitude, final longitude))
          LatLng(latitude, longitude),
    ];
    return ClipRRect(
      borderRadius: BorderRadius.circular(tokens.rLg),
      child: SizedBox(
        height: 210,
        child: IgnorePointer(
          child: LorescapeMap(
            initialCenter: points.first,
            initialZoom: 14,
            fitToPoints: points,
            children: [
              if (points.length > 1)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: points,
                      color: tokens.clay,
                      strokeWidth: 5,
                      pattern: StrokePattern.dashed(segments: const [6, 10]),
                    ),
                  ],
                ),
              MarkerLayer(
                markers: [
                  for (final (index, point) in points.indexed)
                    Marker(
                      point: point,
                      width: 32,
                      height: 32,
                      child: MapDot(index + 1),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TripStop extends StatelessWidget {
  const _TripStop({super.key, required this.stop, required this.isLastOfDay});

  final RecordStop stop;
  final bool isLastOfDay;

  @override
  Widget build(BuildContext context) {
    final stop = this.stop;
    return switch (stop) {
      VisitStop(:final visit, :final stories) => TimelineStop(
        stop: stop,
        isLastOfDay: isLastOfDay,
        onTap: () => context.push('/visit/${visit.id}'),
        children: [
          if (visit.note.isNotEmpty)
            Text(
              visit.note,
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(fontSize: 17, height: 1.8),
            ),
          if (visit.keptPhotos.isNotEmpty) _Photos(visit: visit),
          for (final story in stories) HeardStoryPill(story),
        ],
      ),
      StoryStop(:final entry) => TimelineStop(
        stop: stop,
        isLastOfDay: isLastOfDay,
        onTap: () => showStoryActions(context, entry),
        children: [
          if (entry.place.imageUrl case final url?)
            SizedBox(
              height: 200,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(context.tokens.rImg),
                child: RemoteImage(url),
              ),
            ),
          HeardStoryPill(entry),
        ],
      ),
    };
  }
}

/// 一張大的，其餘兩張一排。
class _Photos extends StatelessWidget {
  const _Photos({required this.visit});

  final Visit visit;

  @override
  Widget build(BuildContext context) {
    final photos = visit.keptPhotos;
    Widget tile(int index) => Semantics(
      button: true,
      label: 'visit.photo_kept'.tr(args: ['${index + 1}']),
      child: GestureDetector(
        onTap: () => showVisitPhotos(
          context,
          visitId: visit.id,
          photos: photos,
          index: index,
        ),
        child: RoundedPhoto(photos[index]),
      ),
    );
    return Column(
      children: [
        SizedBox(height: 200, child: tile(0)),
        // 剩單數時最後一張自己一排，不留半格空白。
        for (var i = 1; i < photos.length; i += 2)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: SizedBox(
              height: 128,
              child: Row(
                children: [
                  Expanded(child: tile(i)),
                  if (i + 1 < photos.length) ...[
                    const SizedBox(width: 6),
                    Expanded(child: tile(i + 1)),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}
