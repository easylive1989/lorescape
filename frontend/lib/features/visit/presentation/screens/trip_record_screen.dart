import 'dart:async';

import 'package:context_app/app/config/lorescape_tokens.dart';
import 'package:context_app/app/config/theme_config.dart';
import 'package:context_app/core/utils/share_position_origin.dart';
import 'package:context_app/features/explore/providers.dart';
import 'package:context_app/features/trip/providers.dart';
import 'package:context_app/features/visit/domain/models/trip_record.dart';
import 'package:context_app/features/visit/domain/models/visit.dart';
import 'package:context_app/features/visit/domain/models/visit_photo.dart';
import 'package:context_app/features/visit/presentation/open_story.dart';
import 'package:context_app/features/visit/presentation/widgets/record_timeline.dart';
import 'package:context_app/features/visit/presentation/widgets/record_widgets.dart';
import 'package:context_app/features/visit/providers.dart';
import 'package:context_app/shared/widgets/adaptive/adaptive_widgets.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:share_plus/share_plus.dart';

/// 一整趟旅程從頭看到尾：封面、路線、每一天的地點、照片與心得。
///
/// [tripId] 為 null 時顯示不屬於任何旅程的紀錄。
class TripRecordScreen extends ConsumerWidget {
  const TripRecordScreen({super.key, this.tripId});

  final String? tripId;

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
                    record: record,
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
              left: 16,
              right: 16,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    children: [
                      PhotoOverlayButton(
                        icon: Icons.arrow_back,
                        tooltip: 'visit.back'.tr(),
                        onPressed: () => context.pop(),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: _ShareButton(record: record),
                        ),
                      ),
                      if (record.trip != null || record.stories.isNotEmpty) ...[
                        const SizedBox(width: 10),
                        _MoreButton(record: record),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _dateRange(TripRecord record) {
  final start = record.startDate;
  final end = record.endDate;
  if (start == null || end == null) return '';
  final first = '${start.year}/${start.month}/${start.day}';
  if (DateUtils.isSameDay(start, end)) return first;
  final last = '${end.month}/${end.day}';
  return start.year == end.year
      ? '$first – $last'
      : '$first – ${end.year}/$last';
}

String _tripName(TripRecord record) =>
    record.trip?.name ?? 'trip.uncategorized'.tr();

class _HeroText extends StatelessWidget {
  const _HeroText({required this.record});

  final TripRecord record;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        _tripName(record),
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.displayLarge?.copyWith(
          fontSize: 38,
          height: 1.3,
          letterSpacing: 0,
          color: Colors.white,
        ),
      ),
      Text(
        _dateRange(record),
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
                      strokeWidth: 3,
                    ),
                  ],
                ),
              MarkerLayer(
                markers: [
                  for (final (index, point) in points.indexed)
                    Marker(
                      point: point,
                      width: 28,
                      height: 28,
                      child: Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: tokens.clay,
                          border: Border.all(color: tokens.paper, width: 2),
                        ),
                        child: Text(
                          '${index + 1}',
                          textScaler: TextScaler.noScaling,
                          style: numeralStyle(
                            fontSize: 13,
                            color: tokens.onClay,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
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
    final (onTap, children) = switch (stop) {
      VisitStop(:final visit, :final stories) => (
        () => context.push('/visit/${visit.id}'),
        [
          if (visit.note.isNotEmpty)
            Text(
              visit.note,
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(fontSize: 17, height: 1.8),
            ),
          if (visit.keptPhotos.isNotEmpty) _Photos(photos: visit.keptPhotos),
          for (final story in stories)
            TimelineAction(
              label: story.storyHook?.title ?? 'visit.story'.tr(),
              action: 'visit.replay'.tr(),
              onTap: () => replayStory(context, story),
            ),
        ],
      ),
      StoryStop(:final entry) => (
        () => replayStory(context, entry),
        [
          if (entry.place.imageUrl case final url?)
            SizedBox(
              height: 200,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(context.tokens.rImg),
                child: StoryImage(url: url),
              ),
            ),
          TimelineAction(
            label: entry.storyHook?.title ?? 'visit.story'.tr(),
            action: 'visit.replay'.tr(),
            onTap: () => replayStory(context, entry),
          ),
        ],
      ),
    };
    return TimelineStop(
      stop: stop,
      isFilled: true,
      isLastOfDay: isLastOfDay,
      onTap: onTap,
      children: children,
    );
  }
}

/// 一張大的，其餘兩張一排。
class _Photos extends StatelessWidget {
  const _Photos({required this.photos});

  final List<VisitPhoto> photos;

  @override
  Widget build(BuildContext context) {
    // 剩單數時最後一張自己一排，不留半格空白。
    final rest = photos.skip(1).toList();
    return Column(
      children: [
        SizedBox(height: 200, child: RoundedPhoto(photos.first)),
        for (var i = 0; i < rest.length; i += 2)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: SizedBox(
              height: 128,
              child: Row(
                children: [
                  Expanded(child: RoundedPhoto(rest[i])),
                  if (i + 1 < rest.length) ...[
                    const SizedBox(width: 6),
                    Expanded(child: RoundedPhoto(rest[i + 1])),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _ShareButton extends ConsumerStatefulWidget {
  const _ShareButton({required this.record});

  final TripRecord record;

  @override
  ConsumerState<_ShareButton> createState() => _ShareButtonState();
}

class _ShareButtonState extends ConsumerState<_ShareButton> {
  bool _sharing = false;

  /// 一次給太多張，多數聊天軟體會直接拒收。
  static const int _maxPhotos = 10;

  Future<void> _share() async {
    setState(() => _sharing = true);
    final record = widget.record;
    final origin = sharePositionOriginOf(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final store = ref.read(visitPhotoStoreProvider);
      final files = <XFile>[];
      for (final photo in _spread(record.keptPhotos, _maxPhotos)) {
        final file = await store.fileFor(photo);
        if (file != null) files.add(XFile(file.path, mimeType: 'image/jpeg'));
      }
      final text = _shareText(record);
      if (files.isEmpty) {
        await Share.share(text, sharePositionOrigin: origin);
      } else {
        await Share.shareXFiles(files, text: text, sharePositionOrigin: origin);
      }
    } catch (_) {
      messenger.showSnackBar(
        SnackBar(content: Text('visit.share_failed'.tr())),
      );
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  static String _shareText(TripRecord record) => [
    _tripName(record),
    _dateRange(record),
    for (final stop in record.stops)
      if (stop.name.isNotEmpty)
        if (stop case VisitStop(visit: Visit(:final note)) when note.isNotEmpty)
          '${stop.name}：$note'
        else
          stop.name,
    'visit.shared_with'.tr(),
  ].join('\n');

  /// 從整趟平均取 [count] 張，而不是只有第一站的照片。
  static List<VisitPhoto> _spread(List<VisitPhoto> photos, int count) =>
      photos.length <= count
      ? photos
      : [for (var i = 0; i < count; i++) photos[i * photos.length ~/ count]];

  @override
  Widget build(BuildContext context) => PhotoOverlayButton(
    icon: Icons.ios_share,
    label: 'visit.share_trip'.tr(),
    tooltip: 'visit.share_trip'.tr(),
    onPressed: _sharing ? null : () => unawaited(_share()),
  );
}

enum _TripAction { edit, stories, toggleCurrent, delete }

class _MoreButton extends ConsumerWidget {
  const _MoreButton({required this.record});

  final TripRecord record;

  @override
  Widget build(BuildContext context, WidgetRef ref) => PhotoOverlayButton(
    icon: Icons.more_horiz,
    tooltip: 'visit.more'.tr(),
    onPressed: () => _open(context, ref),
  );

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    final trip = record.trip;
    final isActive = record.isActive;
    final action = await showAdaptiveActionSheet<_TripAction>(
      context: context,
      title: _tripName(record),
      actions: [
        if (trip != null)
          AdaptiveDialogAction(
            label: 'visit.edit_trip'.tr(),
            result: _TripAction.edit,
          ),
        if (record.stories.isNotEmpty)
          AdaptiveDialogAction(
            label: 'visit.manage_stories'.tr(),
            result: _TripAction.stories,
          ),
        if (trip != null) ...[
          AdaptiveDialogAction(
            label: isActive ? 'visit.end_trip'.tr() : 'visit.start_trip'.tr(),
            result: _TripAction.toggleCurrent,
          ),
          AdaptiveDialogAction(
            label: 'visit.delete_trip'.tr(),
            isDestructive: true,
            result: _TripAction.delete,
          ),
        ],
      ],
      cancelLabel: 'visit.cancel'.tr(),
    );
    if (action == null || !context.mounted) return;
    switch (action) {
      case _TripAction.edit:
        unawaited(context.push('/trip/edit/${trip!.id}'));
      case _TripAction.stories:
        unawaited(context.push('/trip/${trip?.id ?? 'uncategorized'}/stories'));
      case _TripAction.toggleCurrent:
        await ref
            .read(currentTripIdProvider.notifier)
            .setCurrentTripId(isActive ? null : trip!.id);
      case _TripAction.delete:
        await _delete(context, ref, trip!.id);
    }
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    String tripId,
  ) async {
    final confirmed = await showAdaptiveAlertDialog<bool>(
      context: context,
      title: 'visit.delete_trip'.tr(),
      content: 'trip.delete_message'.tr(),
      actions: [
        AdaptiveDialogAction(label: 'visit.cancel'.tr(), result: false),
        AdaptiveDialogAction(
          label: 'trip.delete_confirm'.tr(),
          isDestructive: true,
          result: true,
        ),
      ],
    );
    if (confirmed != true || !context.mounted) return;
    final deleteTrip = ref.read(deleteTripProvider);
    final messenger = ScaffoldMessenger.of(context);
    context.pop();
    try {
      await deleteTrip(tripId);
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text('visit.save_failed'.tr())));
    }
  }
}
