import 'package:context_app/features/journey/domain/models/journey_entry.dart';
import 'package:context_app/features/journey/providers.dart';
import 'package:context_app/features/visit/presentation/open_story.dart';
import 'package:context_app/features/visit/presentation/widgets/destination_trip_panel.dart';
import 'package:context_app/features/visit/presentation/widgets/record_widgets.dart';
import 'package:context_app/features/visit/providers.dart';
import 'package:context_app/shared/widgets/lorescape/lorescape_widgets.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum _StoryAction { replay, move, delete }

/// 只聽了故事、沒有另外記下地點的停點，能做的事。
Future<void> showStoryActions(BuildContext context, JourneyEntry entry) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final action = await showPanel<_StoryAction>(
    context: context,
    builder: (context) {
      void choose(_StoryAction action) => Navigator.of(context).pop(action);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionTitle(placeLabel(entry.place.name), bottom: 6),
          LineRow(
            icon: Icons.play_arrow_rounded,
            title: 'visit.replay'.tr(),
            hasDivider: false,
            onTap: () => choose(_StoryAction.replay),
          ),
          LineRow(
            icon: Icons.drive_file_move_outline,
            title: 'visit.move_to_trip'.tr(),
            trailing: const NextHint(),
            onTap: () => choose(_StoryAction.move),
          ),
          LineRow(
            icon: Icons.delete_outline,
            title: 'visit.delete_story'.tr(),
            isDestructive: true,
            onTap: () => choose(_StoryAction.delete),
          ),
        ],
      );
    },
  );
  if (action == null || !context.mounted) return;
  final messenger = ScaffoldMessenger.of(context);
  try {
    switch (action) {
      case _StoryAction.replay:
        await replayStory(context, entry);
      case _StoryAction.move:
        final destination = await askDestinationTrip(
          context,
          currentTripId: entry.tripId,
        );
        if (destination == null) return;
        await container.read(moveToTripProvider)(
          visits: const [],
          stories: [entry],
          tripId: destination.tripId,
        );
      case _StoryAction.delete:
        final confirmed = await confirmAction(
          context: context,
          title: 'visit.delete_story_title'.tr(),
          message: 'visit.delete_story_message'.tr(),
          confirmLabel: 'visit.delete_confirm'.tr(),
          cancelLabel: 'visit.keep'.tr(),
        );
        if (!confirmed) return;
        await container.read(journeyRepositoryProvider).delete(entry.id);
        container.invalidate(myJourneyProvider);
    }
  } catch (_) {
    messenger.showSnackBar(SnackBar(content: Text('visit.save_failed'.tr())));
  }
}
