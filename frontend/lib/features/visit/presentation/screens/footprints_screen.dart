import 'package:context_app/app/config/lorescape_tokens.dart';
import 'package:context_app/app/config/theme_config.dart';
import 'package:context_app/features/journey/providers.dart';
import 'package:context_app/features/visit/domain/models/trip_record.dart';
import 'package:context_app/features/visit/presentation/widgets/footprint_map.dart';
import 'package:context_app/features/visit/presentation/widgets/record_widgets.dart';
import 'package:context_app/features/visit/presentation/widgets/trip_details_panel.dart';
import 'package:context_app/features/visit/providers.dart';
import 'package:context_app/shared/widgets/adaptive/adaptive_widgets.dart';
import 'package:context_app/shared/widgets/lorescape/lorescape_widgets.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// 足跡：走過的地方在地圖上，下面是所有旅程，新的在前。
class FootprintsScreen extends ConsumerWidget {
  const FootprintsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 舊紀錄沒有座標的，進來時補一次，地圖上才會出現。
    ref.watch(journeyCoordsBackfillProvider);
    final records = ref.watch(tripRecordsProvider);
    final all = records.valueOrNull ?? const <TripRecord>[];
    final trips = [
      for (final record in all)
        if (record.trip != null) record,
    ]..sort((a, b) => _startOf(b).compareTo(_startOf(a)));
    final unsorted = all.where((record) => record.trip == null).firstOrNull;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: statusBarStyleOf(context),
      child: Scaffold(
        body: Stack(
          children: [
            ListView(
              padding: EdgeInsets.only(
                bottom: MediaQuery.paddingOf(context).bottom + 32,
              ),
              children: [
                SizedBox(
                  height: 368,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      FootprintMap(
                        trips: trips,
                        onOpen: (record) => openTripRecord(context, record),
                      ),
                      const PanelEdge(),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _Summary(records: all, tripCount: trips.length),
                      if (records.isLoading && all.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(32),
                          child: Center(child: AdaptiveProgressIndicator()),
                        )
                      else if (records.hasError)
                        Padding(
                          padding: const EdgeInsets.only(top: 20),
                          child: Text(
                            'visit.load_error'.tr(),
                            style: Theme.of(context).textTheme.bodyLarge,
                          ),
                        )
                      else if (trips.isEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 20),
                          child: Text(
                            'visit.footprints_empty'.tr(),
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(fontSize: 15, height: 1.7),
                          ),
                        ),
                      for (final (index, record) in trips.indexed) ...[
                        if (index == 0 ||
                            _startOf(trips[index - 1]).year !=
                                _startOf(record).year)
                          _YearHeader(_startOf(record).year),
                        _TripRow(record: record),
                      ],
                      if (unsorted != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: LineRow(
                            icon: Icons.inbox_outlined,
                            title: 'visit.unsorted'.tr(),
                            trailing: NextHint('${unsorted.stops.length}'),
                            onTap: () => context.push('/unsorted'),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: TopButtons(leading: BackRoundButton(onPhoto: true)),
            ),
          ],
        ),
      ),
    );
  }
}

DateTime _startOf(TripRecord record) =>
    record.startDate ?? DateTime.fromMillisecondsSinceEpoch(0);

class _Summary extends ConsumerWidget {
  const _Summary({required this.records, required this.tripCount});

  final List<TripRecord> records;
  final int tripCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final finder = ref.watch(countryFinderProvider).valueOrNull;
    final stops = [for (final record in records) ...record.stops];
    final countries = {
      if (finder != null)
        for (final stop in stops)
          if (stop.coordinates case (final latitude, final longitude))
            finder.find(latitude, longitude),
    }.nonNulls.length;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PageTitle(
                'visit.trip_count'.tr(args: ['$tripCount']),
                fontSize: 26,
              ),
              Text(
                countries == 0
                    ? 'visit.place_count'.tr(args: ['${stops.length}'])
                    : 'visit.country_count'.tr(
                        namedArgs: {
                          'countries': '$countries',
                          'places': '${stops.length}',
                        },
                      ),
                style: TextStyle(
                  fontSize: 15,
                  height: 1.5,
                  color: context.tokens.ink2,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        RoundButton(
          icon: Icons.add,
          label: 'visit.add_trip'.tr(),
          tooltip: 'visit.add_trip'.tr(),
          background: context.tokens.clayTint,
          onPressed: () => showNewTripPanel(context),
        ),
      ],
    );
  }
}

class _YearHeader extends StatelessWidget {
  const _YearHeader(this.year);

  final int year;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 2),
    child: Semantics(
      header: true,
      child: Text(
        '$year',
        style: numeralStyle(
          fontSize: 15,
          color: context.tokens.ink2,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
  );
}

class _TripRow extends StatelessWidget {
  const _TripRow({required this.record});

  final TripRecord record;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final detail = TextStyle(fontSize: 14, height: 1.5, color: tokens.ink2);
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: () => openTripRecord(context, record),
          borderRadius: BorderRadius.circular(tokens.rImg),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Row(
              children: [
                SizedBox(
                  width: 92,
                  height: 70,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(tokens.rImg),
                    child: TripCover(record: record),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tripLabel(record),
                        style: TextStyle(
                          fontSize: 17,
                          height: 1.4,
                          fontWeight: FontWeight.w700,
                          color: tokens.ink,
                        ),
                      ),
                      Text(
                        dateRangeLabel(record, withYear: false),
                        style: detail,
                      ),
                      Text(
                        'visit.summary'.tr(
                          namedArgs: {
                            'places': '${record.stops.length}',
                            'photos': '${record.keptPhotos.length}',
                          },
                        ),
                        style: detail,
                      ),
                    ],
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
