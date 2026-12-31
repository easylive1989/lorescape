import 'dart:async';
import 'dart:math' as math;

import 'package:context_app/app/config/lorescape_tokens.dart';
import 'package:context_app/features/analytics/domain/models/analytics_event.dart';
import 'package:context_app/features/analytics/providers.dart';
import 'package:context_app/features/explore/domain/models/place.dart';
import 'package:context_app/features/explore/providers.dart';
import 'package:context_app/features/narration/domain/models/narration_content.dart';
import 'package:context_app/features/narration/domain/models/story_hook.dart';
import 'package:context_app/features/narration/presentation/controllers/narration_generation_controller.dart';
import 'package:context_app/features/narration/presentation/widgets/story_making.dart';
import 'package:context_app/features/narration/providers.dart';
import 'package:context_app/features/settings/domain/models/language.dart';
import 'package:context_app/shared/widgets/lorescape/lorescape_widgets.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// 挑一段想聽的，做好了就開始播。
///
/// 做故事的時候可以先去拍照：這一頁留在相機底下，做好了自己開始播，拍完回來
/// 就接到播放頁。
class SelectStoryHookScreen extends ConsumerStatefulWidget {
  const SelectStoryHookScreen({super.key, required this.place});

  final Place place;

  @override
  ConsumerState<SelectStoryHookScreen> createState() =>
      _SelectStoryHookScreenState();
}

class _SelectStoryHookScreenState extends ConsumerState<SelectStoryHookScreen> {
  int _selected = 0;

  /// 最後一次送出的那一段；null 是後端沒給題目、直接聽。付費回來要接著做同一段。
  StoryHook? _requested;

  /// 去拍照了，做好時這一頁不在最上面。
  bool _isAway = false;

  /// 拍照時就播起來的時候，不讓播放器因為沒人在看而被回收。
  ProviderSubscription<Object?>? _playing;

  Language get _language =>
      Language(EasyLocalization.of(context)?.locale.toLanguageTag() ?? 'zh-TW');

  StoryHookArgs get _hookArgs =>
      StoryHookArgs(place: widget.place, language: _language);

  late final _generationProvider = narrationGenerationControllerProvider(
    widget.place.id,
  );

  @override
  void dispose() {
    _playing?.close();
    super.dispose();
  }

  void _listen(StoryHook? hook) {
    _emitHookSelected(hook);
    _generate(hook);
  }

  void _generate(StoryHook? hook) {
    _requested = hook;
    unawaited(
      ref
          .read(_generationProvider.notifier)
          .generate(place: widget.place, language: _language, hook: hook),
    );
  }

  /// 記下使用者最後是「挑了第幾段」還是「直接聽」。後端沒給題目與挑了不聽，
  /// 靠 [HooksReturned] 的 outcome 在報表上分開。
  void _emitHookSelected(StoryHook? hook) {
    final hooks = ref.read(storyHookControllerProvider(_hookArgs)).hooks;
    final index = hook == null ? null : hooks.indexOf(hook);
    ref
        .read(analyticsEmitterProvider)
        .emit(
          HookSelected(
            placeId: widget.place.id,
            language: _language.code,
            // 找不到時寧可送 null 也不要送一個假的位置。
            hookIndex: index == null || index < 0 ? null : index,
            hookCount: hooks.length,
          ),
        );
  }

  Future<void> _takePhotos() async {
    _isAway = true;
    await context.push<String>('/record');
    if (!mounted) return;
    _isAway = false;
    final generation = ref.read(_generationProvider);
    if (generation.isSuccess) _openPlayer(generation.content!);
    if (generation.hasError) unawaited(_handleError(generation));
  }

  void _onSuccess(NarrationContent content) {
    if (!_isAway) return _openPlayer(content);
    _playing ??= ref.listenManual(playerControllerProvider, (_, _) {});
    final player = ref.read(playerControllerProvider.notifier);
    unawaited(
      player
          .initializeWithContent(widget.place, content)
          .then((_) => player.play()),
    );
  }

  void _openPlayer(NarrationContent content) {
    // 換掉這一頁而不是疊上去：挑完就沒有回頭的意義，播放頁的關閉要直接回到
    // 進來前的那一頁。
    context.pushReplacementNamed(
      'player',
      extra: {
        'place': widget.place,
        'narrationContent': content,
        'storyTitle': _requested?.title,
        'autoPlay': true,
      },
    );
  }

  Future<void> _handleError(NarrationGenerationState generation) async {
    final controller = ref.read(_generationProvider.notifier);
    if (generation.errorType == NarrationGenerationErrorType.quotaExceeded) {
      controller.reset();
      // 今天免費的用完了，帶去看方案；買完直接接著做剛剛那一段。後端會即時
      // 跟 RevenueCat 確認，不會因為資料還沒同步又擋一次。
      final purchased = await context.push<bool>('/subscription');
      if (purchased == true && mounted) _generate(_requested);
      return;
    }
    if (generation.errorType ==
        NarrationGenerationErrorType.insufficientSource) {
      // 留著狀態，畫面會換成「這裡還沒有故事可講」。
      return;
    }
    controller.reset();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('story_hook.generation_failed'.tr())),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(_generationProvider, (previous, current) {
      if (previous?.isSuccess != true && current.isSuccess) {
        _onSuccess(current.content!);
      }
      if (previous?.hasError != true && current.hasError && !_isAway) {
        unawaited(_handleError(current));
      }
    });
    final hooks = ref.watch(storyHookControllerProvider(_hookArgs));
    final generation = ref.watch(_generationProvider);
    final isMaking = generation.isGenerating || generation.isSuccess;
    final hasNoStory =
        hooks.isInsufficientSource ||
        generation.errorType == NarrationGenerationErrorType.insufficientSource;

    final Widget content;
    Widget? bottom;
    if (isMaking) {
      content = _Making(canTakePhotos: generation.isGenerating);
      bottom = BigButton(
        label: 'story_hook.take_photos'.tr(),
        icon: Icons.photo_camera_outlined,
        kind: BigButtonKind.tint,
        onPressed: generation.isGenerating ? _takePhotos : null,
      );
    } else if (hasNoStory) {
      content = _NoStory(place: widget.place);
      bottom = BigButton(
        label: 'story_hook.just_record'.tr(),
        icon: Icons.photo_camera_outlined,
        kind: BigButtonKind.record,
        onPressed: () => context.push('/record'),
      );
    } else if (hooks.isLoading) {
      content = const StoryMaking(steps: ['story_hook.looking'], current: 0);
    } else {
      final selected = hooks.hooks.isEmpty
          ? null
          : hooks.hooks[math.min(_selected, hooks.hooks.length - 1)];
      content = _Hooks(
        hooks: hooks.hooks,
        selected: selected,
        onSelect: (index) => setState(() => _selected = index),
      );
      bottom = _ListenAction(onListen: () => _listen(selected));
    }
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: statusBarStyleOf(context),
      child: Scaffold(
        body: Stack(
          children: [
            ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                PhotoHero(
                  image: RemoteImage(widget.place.primaryPhoto?.url),
                  height: math.min(
                    420,
                    (MediaQuery.sizeOf(context).height * 0.48).floorToDouble(),
                  ),
                  child: _Heading(
                    title: isMaking ? _requested?.title : null,
                    placeName: widget.place.name,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  child: content,
                ),
              ],
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: TopButtons(
                leading: BackRoundButton(onPhoto: true, isClose: isMaking),
              ),
            ),
          ],
        ),
        bottomNavigationBar: bottom == null ? null : BottomActions([bottom]),
      ),
    );
  }
}

/// 照片上的字：有故事名就故事名在上、地點在下。
class _Heading extends StatelessWidget {
  const _Heading({required this.title, required this.placeName});

  final String? title;
  final String placeName;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      PageTitle(title ?? placeName, fontSize: 32, color: Colors.white),
      if (title != null) Text(placeName),
    ],
  );
}

class _Hooks extends StatelessWidget {
  const _Hooks({
    required this.hooks,
    required this.selected,
    required this.onSelect,
  });

  final List<StoryHook> hooks;
  final StoryHook? selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    if (hooks.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionTitle('story_hook.fallback_title'.tr(), bottom: 8),
          Text('story_hook.fallback_body'.tr(), style: _bodyStyle(context)),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle('story_hook.title'.tr(), bottom: 6),
        for (final (index, hook) in hooks.indexed)
          LineRow(
            title: hook.title,
            subtitle: hook.teaser,
            hasDivider: index > 0,
            isSelected: hook == selected,
            onTap: () => onSelect(index),
          ),
      ],
    );
  }
}

class _ListenAction extends ConsumerWidget {
  const _ListenAction({required this.onListen});

  final VoidCallback onListen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasFreeStory = ref.watch(hasFreeStoryTodayProvider);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BigButton(
          label: 'story_hook.listen'.tr(),
          icon: Icons.headphones_outlined,
          onPressed: onListen,
        ),
        if (hasFreeStory != null) ...[
          const SizedBox(height: 10),
          Text(
            (hasFreeStory ? 'story_hook.free_today' : 'explore.free_used').tr(),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: context.tokens.ink2),
          ),
        ],
      ],
    );
  }
}

class _Making extends StatelessWidget {
  const _Making({required this.canTakePhotos});

  final bool canTakePhotos;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SizedBox(height: 6),
      StoryMaking(
        steps: const [
          'story_hook.step_sources',
          'story_hook.step_writing',
          'story_hook.step_voice',
        ],
        current: canTakePhotos ? 1 : 2,
      ),
      const SizedBox(height: 4),
      Text('story_hook.making_body'.tr(), style: _bodyStyle(context)),
    ],
  );
}

/// 查不到可靠的資料：說清楚，然後給別的選擇。
class _NoStory extends ConsumerWidget {
  const _NoStory({required this.place});

  final Place place;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 只看已經找好的，不為了這一頁再去要一次定位。
    final nearby = ref.exists(placesControllerProvider)
        ? ref.watch(placesControllerProvider).valueOrNull ?? const <Place>[]
        : const <Place>[];
    final others = nearby.where((other) => other.id != place.id).take(2);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle('story_hook.insufficient_source_title'.tr(), bottom: 8),
        Text(
          'story_hook.insufficient_source_body'.tr(),
          style: _bodyStyle(context),
        ),
        if (others.isNotEmpty) ...[
          const SizedBox(height: 28),
          SectionTitle('story_hook.nearby'.tr(), bottom: 4),
          for (final (index, other) in others.indexed)
            LineRow(
              icon: Icons.headphones_outlined,
              title: other.name,
              hasDivider: index > 0,
              trailing: const NextHint(),
              onTap: () => context.pushReplacementNamed('config', extra: other),
            ),
        ],
      ],
    );
  }
}

TextStyle _bodyStyle(BuildContext context) =>
    TextStyle(fontSize: 17, height: 1.8, color: context.tokens.ink2);
