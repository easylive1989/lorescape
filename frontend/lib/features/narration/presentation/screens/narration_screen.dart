import 'dart:async';

import 'package:context_app/app/config/lorescape_tokens.dart';
import 'package:context_app/core/utils/share_position_origin.dart';
import 'package:context_app/features/explore/domain/models/place.dart';
import 'package:context_app/features/narration/domain/models/narration_content.dart';
import 'package:context_app/features/narration/domain/models/narration_segment.dart';
import 'package:context_app/features/narration/presentation/controllers/player_controller.dart';
import 'package:context_app/features/narration/presentation/widgets/player_controls.dart';
import 'package:context_app/features/narration/providers.dart';
import 'package:context_app/shared/widgets/lorescape/lorescape_widgets.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:scroll_to_index/scroll_to_index.dart';
import 'package:share_plus/share_plus.dart';

/// 播放已經寫好的故事：正在唸的那一句放大，跟著捲。
class NarrationScreen extends ConsumerStatefulWidget {
  const NarrationScreen({
    super.key,
    required this.place,
    required this.narrationContent,
    this.storyTitle,
    this.autoPlay = false,
  });

  final Place place;
  final NarrationContent narrationContent;

  /// 挑的那一段的題目；沒有題目時用地點名稱當標題。
  final String? storyTitle;
  final bool autoPlay;

  @override
  ConsumerState<NarrationScreen> createState() => _NarrationScreenState();
}

class _NarrationScreenState extends ConsumerState<NarrationScreen> {
  final AutoScrollController _scroll = AutoScrollController();

  /// 先存起來：[dispose] 裡不能再用 `ref`。
  late final PlayerController _player;

  @override
  void initState() {
    super.initState();
    _player = ref.read(playerControllerProvider.notifier);
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  Future<void> _start() async {
    if (!mounted) return;
    await _player.initializeWithContent(widget.place, widget.narrationContent);
    if (!mounted || !widget.autoPlay) return;
    // 拍照時就播起來的，接著播就好。
    if (ref.read(playerControllerProvider).isReady) await _player.play();
  }

  @override
  void dispose() {
    // NarrationAnalyticsObserver 一直聽著播放器，它不會自己被回收，離開時要
    // 明確停下來。
    unawaited(_player.stop());
    _scroll.dispose();
    super.dispose();
  }

  void _follow(int index) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      unawaited(
        _scroll.scrollToIndex(
          index,
          preferPosition: AutoScrollPosition.middle,
          duration: const Duration(milliseconds: 300),
        ),
      );
    });
  }

  String get _title {
    final title = widget.storyTitle?.trim() ?? '';
    return title.isEmpty ? widget.place.name : title;
  }

  Future<void> _share(BuildContext context) => Share.share(
    [
      if (_title != widget.place.name) _title,
      widget.place.name,
      '',
      widget.narrationContent.text,
      '',
      'visit.shared_with'.tr(),
    ].join('\n'),
    sharePositionOrigin: sharePositionOriginOf(context),
  );

  @override
  Widget build(BuildContext context) {
    ref.listen(playerControllerProvider.select((s) => s.currentSegmentIndex), (
      previous,
      current,
    ) {
      // 剛打開時停在照片，唸到第二句才開始跟著捲。
      if (previous != null && current != null) _follow(current);
    });
    final player = ref.watch(playerControllerProvider);
    final segments = widget.narrationContent.segments;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: statusBarStyleOf(context),
      child: Scaffold(
        body: Stack(
          children: [
            ListView(
              controller: _scroll,
              padding: const EdgeInsets.only(bottom: 40),
              children: [
                PhotoHero(
                  image: RemoteImage(widget.place.primaryPhoto?.url),
                  height: 330,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      PageTitle(_title, color: Colors.white),
                      if (_title != widget.place.name) Text(widget.place.name),
                    ],
                  ),
                ),
                if (player.hasError)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                    child: Text(
                      'player_screen.voice_failed'.tr(),
                      style: TextStyle(
                        fontSize: 15,
                        height: 1.6,
                        color: context.tokens.danger,
                      ),
                    ),
                  ),
                for (final (index, segment) in segments.indexed)
                  AutoScrollTag(
                    key: ValueKey(index),
                    controller: _scroll,
                    index: index,
                    child: _Sentence(
                      segment: segment,
                      isCurrent: index == (player.currentSegmentIndex ?? 0),
                      onTap: () => _player.skipToSegment(index),
                    ),
                  ),
              ],
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: TopButtons(
                leading: BackRoundButton(
                  onPhoto: true,
                  isClose: true,
                  // 從連結直接打開時沒有上一頁，回首頁。
                  onPressed: () =>
                      context.canPop() ? context.pop() : context.go('/'),
                ),
                actions: [
                  Builder(
                    builder: (context) => RoundButton(
                      icon: Icons.ios_share,
                      label: 'visit.share'.tr(),
                      tooltip: 'visit.share'.tr(),
                      onPhoto: true,
                      onPressed: () => _share(context),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: PlayerControls(
          grounding: widget.narrationContent.grounding,
        ),
      ),
    );
  }
}

class _Sentence extends StatelessWidget {
  const _Sentence({
    required this.segment,
    required this.isCurrent,
    required this.onTap,
  });

  final NarrationSegment segment;
  final bool isCurrent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Semantics(
      selected: isCurrent,
      hint: 'player_screen.play_from_here'.tr(),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          child: Text(
            segment.text,
            style: isCurrent
                ? TextStyle(
                    fontSize: 23,
                    height: 1.6,
                    fontWeight: FontWeight.w700,
                    color: tokens.ink,
                  )
                : TextStyle(fontSize: 18, height: 1.6, color: tokens.ink2),
          ),
        ),
      ),
    );
  }
}
