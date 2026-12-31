import 'package:context_app/app/config/lorescape_tokens.dart';
import 'package:context_app/features/visit/domain/models/trip_record.dart';
import 'package:context_app/features/visit/presentation/widgets/record_widgets.dart';
import 'package:context_app/features/visit/presentation/widgets/trip_details_panel.dart';
import 'package:context_app/features/visit/providers.dart';
import 'package:context_app/shared/widgets/lorescape/lorescape_widgets.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 要放進哪一趟；[tripId] 為 null 代表不放進任何旅程。
class DestinationTrip {
  const DestinationTrip(this.tripId);

  final String? tripId;
}

/// 問使用者要移到哪一趟旅程；取消時回 null。
Future<DestinationTrip?> askDestinationTrip(
  BuildContext context, {
  required String? currentTripId,
}) => showPanel<DestinationTrip>(
  context: context,
  builder: (_) => _DestinationList(currentTripId: currentTripId),
);

class _DestinationList extends ConsumerWidget {
  const _DestinationList({required this.currentTripId});

  final String? currentTripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final records = ref.watch(tripRecordsProvider).valueOrNull ?? const [];
    void choose(String? tripId) =>
        Navigator.of(context).pop(DestinationTrip(tripId));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle('visit.move_to_trip'.tr(), bottom: 6),
        for (final record in records)
          if (record.trip case final trip?)
            _TripRow(
              record: record,
              isSelected: trip.id == currentTripId,
              onTap: () => choose(trip.id),
            ),
        LineRow(
          icon: Icons.add,
          title: 'visit.new_trip'.tr(),
          onTap: () async {
            final tripId = await showNewTripPanel(context);
            if (tripId != null && context.mounted) choose(tripId);
          },
        ),
        if (currentTripId != null)
          LineRow(
            icon: Icons.inbox_outlined,
            title: 'visit.take_out_of_trip'.tr(),
            onTap: () => choose(null),
          ),
      ],
    );
  }
}

class _TripRow extends StatelessWidget {
  const _TripRow({
    required this.record,
    required this.isSelected,
    required this.onTap,
  });

  final TripRecord record;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      SizedBox.square(
        dimension: 48,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(context.tokens.rImg),
          child: TripCover(record: record),
        ),
      ),
      const SizedBox(width: 14),
      Expanded(
        child: LineRow(
          title: tripLabel(record),
          subtitle: dateRangeLabel(record),
          hasDivider: false,
          isSelected: isSelected,
          onTap: onTap,
        ),
      ),
    ],
  );
}
