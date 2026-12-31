import 'package:context_app/app/config/lorescape_tokens.dart';
import 'package:context_app/features/visit/domain/models/trip_record.dart';
import 'package:context_app/features/visit/presentation/widgets/record_timeline.dart';
import 'package:context_app/features/visit/presentation/widgets/record_widgets.dart';
import 'package:context_app/features/visit/presentation/widgets/story_actions.dart';
import 'package:context_app/features/visit/presentation/widgets/trip_details_panel.dart';
import 'package:context_app/features/visit/providers.dart';
import 'package:context_app/shared/widgets/adaptive/adaptive_widgets.dart';
import 'package:context_app/shared/widgets/lorescape/lorescape_widgets.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// 不屬於任何旅程的地點與故事：勾幾個，放進一趟旅程。
class UnsortedScreen extends ConsumerStatefulWidget {
  const UnsortedScreen({super.key});

  @override
  ConsumerState<UnsortedScreen> createState() => _UnsortedScreenState();
}

class _UnsortedScreenState extends ConsumerState<UnsortedScreen> {
  final Set<String> _checked = {};
  String? _tripId;
  bool _isMoving = false;

  Future<void> _move(List<RecordStop> stops, String tripId) async {
    setState(() => _isMoving = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(moveToTripProvider)(
        visits: [
          for (final stop in stops)
            if (stop case VisitStop(:final visit)) visit,
        ],
        stories: [
          for (final stop in stops)
            ...switch (stop) {
              VisitStop(:final stories) => stories,
              StoryStop(:final entry) => [entry],
            },
        ],
        tripId: tripId,
      );
      if (!mounted) return;
      setState(_checked.clear);
      messenger.showSnackBar(SnackBar(content: Text('visit.moved'.tr())));
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text('visit.save_failed'.tr())));
    } finally {
      if (mounted) setState(() => _isMoving = false);
    }
  }

  Future<void> _newTrip() async {
    final tripId = await showNewTripPanel(context);
    if (tripId != null && mounted) setState(() => _tripId = tripId);
  }

  @override
  Widget build(BuildContext context) {
    final records = ref.watch(tripRecordsProvider);
    final all = records.valueOrNull ?? const <TripRecord>[];
    final stops =
        all
            .where((record) => record.trip == null)
            .firstOrNull
            ?.stops
            .reversed
            .toList() ??
        const <RecordStop>[];
    final trips = [
      for (final record in all)
        if (record.trip != null) record,
    ];
    final checked = [
      for (final stop in stops)
        if (_checked.contains(stop.id)) stop,
    ];
    final destination =
        trips.where((record) => record.trip!.id == _tripId).firstOrNull ??
        trips.firstOrNull;
    return Scaffold(
      body: PlainPage(
        title: 'visit.unsorted'.tr(),
        subtitle: stops.isEmpty ? null : 'visit.unsorted_body'.tr(),
        children: [
          if (stops.isEmpty)
            records.isLoading
                ? const Center(child: AdaptiveProgressIndicator())
                : Text(
                    'visit.unsorted_empty'.tr(),
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
          for (final stop in stops)
            _StopRow(
              key: ValueKey(stop.id),
              stop: stop,
              isChecked: _checked.contains(stop.id),
              onToggle: () => setState(
                () => _checked.contains(stop.id)
                    ? _checked.remove(stop.id)
                    : _checked.add(stop.id),
              ),
            ),
        ],
      ),
      bottomNavigationBar: stops.isEmpty
          ? null
          : _DestinationBar(
              trips: trips,
              selected: destination,
              isBusy: _isMoving,
              onSelect: (record) => setState(() => _tripId = record.trip!.id),
              onNewTrip: _newTrip,
              onMove: checked.isEmpty || destination == null
                  ? null
                  : () => _move(checked, destination.trip!.id),
            ),
    );
  }
}

class _StopRow extends StatelessWidget {
  const _StopRow({
    super.key,
    required this.stop,
    required this.isChecked,
    required this.onToggle,
  });

  final RecordStop stop;
  final bool isChecked;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final stop = this.stop;
    final time = DateFormat('yyyy/M/d HH:mm').format(stop.time);
    final (Widget? image, detail, open) = switch (stop) {
      VisitStop(:final visit) => (
        visit.keptPhotos.isEmpty ? null : RoundedPhoto(visit.keptPhotos.first),
        visit.photos.isEmpty
            ? null
            : 'visit.photo_count'.tr(args: ['${visit.keptPhotos.length}']),
        () => context.push('/visit/${visit.id}'),
      ),
      StoryStop(:final entry) => (
        entry.place.imageUrl == null
            ? null
            : ClipRRect(
                borderRadius: BorderRadius.circular(tokens.rImg),
                child: RemoteImage(entry.place.imageUrl),
              ),
        entry.storyHook?.title ?? 'visit.heard_story'.tr(),
        () => showStoryActions(context, entry),
      ),
    };
    return Row(
      children: [
        Expanded(
          child: MergeSemantics(
            child: Semantics(
              checked: isChecked,
              child: InkWell(
                onTap: onToggle,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      CheckMark(isChecked),
                      const SizedBox(width: 14),
                      SizedBox.square(
                        dimension: 64,
                        child:
                            image ??
                            DecoratedBox(
                              decoration: BoxDecoration(
                                color: tokens.paperSunk,
                                borderRadius: BorderRadius.circular(
                                  tokens.rImg,
                                ),
                              ),
                              child: Icon(
                                Icons.place_outlined,
                                color: tokens.ink3,
                              ),
                            ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              placeLabel(stop.name),
                              style: TextStyle(
                                fontSize: 17,
                                height: 1.4,
                                fontWeight: FontWeight.w700,
                                color: tokens.ink,
                              ),
                            ),
                            Text(
                              detail == null
                                  ? time
                                  : '$time${'visit.comma'.tr()}$detail',
                              style: TextStyle(
                                fontSize: 14,
                                height: 1.5,
                                color: tokens.ink2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: 'visit.more'.tr(),
          onPressed: open,
          icon: Icon(Icons.chevron_right, color: tokens.ink2),
        ),
      ],
    );
  }
}

/// 固定在底部：選一趟旅程，放進去。
class _DestinationBar extends StatelessWidget {
  const _DestinationBar({
    required this.trips,
    required this.selected,
    required this.isBusy,
    required this.onSelect,
    required this.onNewTrip,
    required this.onMove,
  });

  final List<TripRecord> trips;
  final TripRecord? selected;
  final bool isBusy;
  final ValueChanged<TripRecord> onSelect;
  final VoidCallback onNewTrip;
  final VoidCallback? onMove;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final selected = this.selected;
    return Material(
      color: tokens.paperSunk,
      borderRadius: BorderRadius.vertical(top: Radius.circular(tokens.rXl)),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 16),
        child: Padding(
          padding: const EdgeInsets.only(top: 20),
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.2,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    'visit.which_trip'.tr(),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: tokens.ink,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 140,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    children: [
                      for (final record in trips)
                        _TripCard(
                          record: record,
                          isSelected: record == selected,
                          onTap: () => onSelect(record),
                        ),
                      _NewTripCard(onTap: onNewTrip),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: BigButton(
                    label: selected == null
                        ? 'visit.put_in_trip'.tr()
                        : 'visit.put_in'.tr(args: [tripLabel(selected)]),
                    isBusy: isBusy,
                    onPressed: onMove,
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

class _TripCard extends StatelessWidget {
  const _TripCard({
    required this.record,
    required this.isSelected,
    required this.onTap,
  });

  final TripRecord record;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: MergeSemantics(
        child: Semantics(
          button: true,
          selected: isSelected,
          child: GestureDetector(
            onTap: onTap,
            child: Container(
              width: 132,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: tokens.paperRaised,
                borderRadius: BorderRadius.circular(tokens.rLg),
                border: Border.all(
                  color: isSelected ? tokens.clay : tokens.line,
                  width: 2,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: TripCover(record: record),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    tripLabel(record),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.4,
                      fontWeight: FontWeight.w700,
                      color: tokens.ink,
                    ),
                  ),
                  Text(
                    dateRangeLabel(record, withYear: false),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: tokens.ink2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NewTripCard extends StatelessWidget {
  const _NewTripCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 108,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(tokens.rLg),
            border: Border.all(color: tokens.lineStrong, width: 2),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.add, color: tokens.clay),
              const SizedBox(height: 6),
              Text(
                'visit.new_trip'.tr(),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  height: 1.4,
                  fontWeight: FontWeight.w700,
                  color: tokens.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
