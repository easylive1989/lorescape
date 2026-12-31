import 'package:context_app/app/config/lorescape_tokens.dart';
import 'package:context_app/features/narration/domain/models/grounding_info.dart';
import 'package:context_app/features/narration/presentation/widgets/grounding_info_sheet.dart';
import 'package:context_app/features/narration/providers.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 固定在底部：資料來源、進度、速度、播放與上一句。
class PlayerControls extends ConsumerWidget {
  const PlayerControls({super.key, required this.grounding});

  final GroundingInfo? grounding;

  static const List<double> _speeds = [1, 1.25, 1.5, 0.75];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final player = ref.watch(playerControllerProvider);
    final controller = ref.read(playerControllerProvider.notifier);
    final speed = ref.watch(playbackSpeedProvider);
    final grounding = this.grounding;
    return ColoredBox(
      color: tokens.paper,
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(24, 8, 24, 20),
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.4,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (grounding != null) _Sources(grounding: grounding),
              ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: LinearProgressIndicator(
                  value: player.progress,
                  minHeight: 4,
                  color: tokens.clay,
                  backgroundColor: tokens.line,
                  semanticsLabel: 'player_screen.progress'.tr(),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SizedBox(
                    width: 64,
                    child: TextButton(
                      onPressed: () => controller.setSpeed(
                        _speeds[(_speeds.indexOf(speed) + 1) % _speeds.length],
                      ),
                      style: TextButton.styleFrom(
                        foregroundColor: tokens.ink,
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(64, 48),
                      ),
                      child: Text(
                        '$speed×',
                        semanticsLabel: 'player_screen.speed'.tr(
                          args: ['$speed'],
                        ),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  IconButton.filled(
                    onPressed: player.isLoading ? null : controller.playPause,
                    tooltip:
                        (player.isPlaying
                                ? 'player_screen.pause'
                                : 'player_screen.play')
                            .tr(),
                    style: IconButton.styleFrom(
                      backgroundColor: tokens.clay,
                      foregroundColor: tokens.onClay,
                      disabledBackgroundColor: tokens.clay.withValues(
                        alpha: 0.45,
                      ),
                      fixedSize: const Size.square(72),
                    ),
                    icon: Icon(
                      player.isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      size: 36,
                    ),
                  ),
                  SizedBox(
                    width: 64,
                    height: 48,
                    child: IconButton(
                      onPressed: player.canSkipPrevious
                          ? controller.skipToPreviousSegment
                          : null,
                      tooltip: 'player_screen.previous'.tr(),
                      color: tokens.ink,
                      icon: const Icon(Icons.replay, size: 26),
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

class _Sources extends StatelessWidget {
  const _Sources({required this.grounding});

  final GroundingInfo grounding;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: () => showGroundingInfoSheet(context, grounding: grounding),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'narration.sources'.tr(args: ['${grounding.sources.length}']),
                  style: TextStyle(fontSize: 14, color: tokens.ink2),
                ),
              ),
              Icon(Icons.chevron_right, size: 20, color: tokens.ink2),
            ],
          ),
        ),
      ),
    );
  }
}
