import 'dart:async';

import 'package:context_app/app/config/lorescape_tokens.dart';
import 'package:context_app/features/explore/providers.dart';
import 'package:context_app/features/journey/providers.dart';
import 'package:context_app/features/visit/domain/models/place_choice.dart';
import 'package:context_app/features/visit/domain/services/camera_session.dart';
import 'package:context_app/features/visit/presentation/controllers/record_controller.dart';
import 'package:context_app/features/visit/presentation/open_story.dart';
import 'package:context_app/features/visit/presentation/screens/place_picker_screen.dart';
import 'package:context_app/features/visit/providers.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:logging/logging.dart';

final _log = Logger('RecordScreen');

/// 「記下這裡」：打開就是相機，地點自動找好。不拍也可以，按完成就記下。
class RecordScreen extends ConsumerStatefulWidget {
  const RecordScreen({super.key});

  @override
  ConsumerState<RecordScreen> createState() => _RecordScreenState();
}

class _RecordScreenState extends ConsumerState<RecordScreen>
    with WidgetsBindingObserver {
  CameraSession? _camera;
  CameraProblem? _problem;
  bool _ready = false;
  bool _shooting = false;

  /// 一次只做一件事：連點不會開兩個頁面，也不會重複離開。
  bool _busy = false;
  bool _left = false;

  /// 真的去過背景。權限對話框關掉時也會收到 resumed，那時不能重來，否則被拒
  /// 絕後會一直跳出同一個對話框。
  bool _paused = false;

  /// 蓋在別的頁面底下時不開相機。
  bool _covered = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // 相機預覽是直的，轉成橫向會變形；拍的照片仍依手機方向記錄。
    unawaited(
      SystemChrome.setPreferredOrientations(const [
        DeviceOrientation.portraitUp,
      ]),
    );
    unawaited(_openCamera());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(SystemChrome.setPreferredOrientations(const []));
    unawaited(_camera?.close());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // 用 paused 而不是 inactive：系統的權限對話框也會讓 App 變成 inactive，
    // 那時把相機關掉會永遠開不起來。
    if (state == AppLifecycleState.paused) {
      _paused = true;
      unawaited(_closeCamera());
    } else if (state == AppLifecycleState.resumed && _paused) {
      _paused = false;
      if (!_covered) unawaited(_openCamera());
    }
  }

  Future<void> _openCamera() async {
    if (_camera != null) return;
    final camera = _camera = ref.read(cameraSessionFactoryProvider)();
    CameraProblem? problem;
    try {
      await camera.open();
    } on CameraProblemException catch (e) {
      problem = e.problem;
    }
    if (!mounted || _camera != camera) {
      await camera.close();
      return;
    }
    if (problem != null) _camera = null;
    setState(() {
      _ready = problem == null;
      _problem = problem;
    });
    // 相機的權限問完了才輪到定位；從設定頁開完權限回來也會再試一次。
    unawaited(_controller.locate());
  }

  Future<void> _closeCamera() async {
    final camera = _camera;
    if (camera == null) return;
    _camera = null;
    if (mounted) setState(() => _ready = false);
    await camera.close();
  }

  /// 去別的頁面時把相機放掉，回來再打開。
  Future<T?> _leaveFor<T>(Future<T?> Function() open) async {
    _covered = true;
    unawaited(_closeCamera());
    final result = await open();
    _covered = false;
    if (mounted) unawaited(_openCamera());
    return result;
  }

  RecordController get _controller =>
      ref.read(recordControllerProvider.notifier);

  /// 做 [action]，做完前不接受下一個；失敗時顯示 [errorKey]。
  Future<void> _run(String errorKey, Future<void> Function() action) async {
    if (_busy) return;
    _busy = true;
    try {
      await action();
    } catch (e, stack) {
      _log.warning('Recording action failed', e, stack);
      _showMessage(errorKey);
    } finally {
      _busy = false;
    }
  }

  Future<void> _shoot() => _run('visit.photo_failed', () async {
    final camera = _camera;
    if (camera == null || !_ready) return;
    setState(() => _shooting = true);
    unawaited(HapticFeedback.lightImpact());
    try {
      await _controller.addPhoto(await camera.takePhoto());
    } finally {
      if (mounted) setState(() => _shooting = false);
    }
  });

  Future<void> _changePlace() => _run('visit.save_failed', () async {
    final state = ref.read(recordControllerProvider);
    final choice = await _leaveFor(
      () => context.push<PlaceChoice>(
        '/place-picker',
        extra: PlacePickerArgs(
          position: state.position,
          current: state.place,
          time: DateTime.now(),
        ),
      ),
    );
    if (choice != null && mounted) await _controller.choosePlace(choice);
  });

  Future<void> _hearStory() => _run('visit.save_failed', () async {
    // 先記下再去聽：故事才會歸到同一趟旅程的同一站。
    final visit = await _controller.ensureRecorded();
    final place = visit.toPlace();
    if (place == null || !mounted) return;
    final heard = await ref.read(myJourneyProvider.future);
    if (!mounted) return;
    await _leaveFor<void>(() => openStory(context, place: place, heard: heard));
  });

  Future<void> _reviewPhotos() => _run('visit.save_failed', () async {
    final controller = _controller;
    final visit = await controller.ensureRecorded();
    await controller.pickPhotos();
    if (!mounted) return;
    await _leaveFor<void>(() => context.push('/visit/${visit.id}'));
    // 在那一頁把紀錄刪掉了，就不該留在相機裡接著拍。
    if (mounted && await controller.wasDeleted()) _leave();
  });

  Future<void> _finish() => _run('visit.save_failed', () async {
    await _controller.ensureRecorded();
    _leave();
  });

  /// 照片的收尾在 [PopScope] 做，滑動返回也會經過那裡。
  void _leave() {
    if (mounted && !_left) context.pop();
  }

  void _showMessage(String key) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(key.tr())));
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(recordControllerProvider);
    // 相機頁永遠是深底，不跟著主題變。
    const tokens = LorescapeTokens.light;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: PopScope(
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop || _left) return;
          _left = true;
          unawaited(_controller.pickPhotos());
        },
        child: Scaffold(
          backgroundColor: tokens.inkBg,
          body: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.3,
            child: SafeArea(
              child: Column(
                children: [
                  _TopBar(state: state, onClose: _leave, onPlace: _changePlace),
                  Expanded(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (_problem case final problem?)
                          _CameraProblemView(
                            problem: problem,
                            onOpenSettings: () => ref
                                .read(locationServiceProvider)
                                .openAppSettings(),
                          )
                        else if (_ready)
                          _camera!.buildPreview()
                        else
                          ColoredBox(color: tokens.inkBg2),
                        if (state.place?.placeId != null)
                          Align(
                            alignment: Alignment.bottomCenter,
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: _StoryButton(onPressed: _hearStory),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 14, bottom: 18),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        state.photoCount == 0
                            ? 'visit.no_photo_needed'.tr()
                            : 'visit.recorded_count'.tr(
                                args: ['${state.photoCount}'],
                              ),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  _Controls(
                    state: state,
                    canShoot: _ready && !_shooting,
                    onReview: _reviewPhotos,
                    onShoot: _shoot,
                    onFinish: _finish,
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.state,
    required this.onClose,
    required this.onPlace,
  });

  final RecordState state;
  final VoidCallback onClose;
  final VoidCallback onPlace;

  @override
  Widget build(BuildContext context) {
    final name = state.place?.name ?? '';
    final title = name.isNotEmpty
        ? name
        : state.isLocating
        ? 'visit.locating'.tr()
        : 'visit.unnamed_place'.tr();
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 10),
      child: Row(
        children: [
          IconButton(
            tooltip: 'visit.close_camera'.tr(),
            onPressed: onClose,
            icon: const Icon(Icons.close, size: 26, color: Colors.white),
          ),
          Expanded(
            child: InkWell(
              onTap: onPlace,
              borderRadius: BorderRadius.circular(22),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        name.isEmpty
                            ? 'visit.set_place'.tr()
                            : 'visit.change_place'.tr(),
                        style: TextStyle(
                          fontSize: 14,
                          color: LorescapeTokens.light.accentOnDark,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 48),
        ],
      ),
    );
  }
}

class _StoryButton extends StatelessWidget {
  const _StoryButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FilledButton.icon(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      backgroundColor: LorescapeTokens.light.paper,
      foregroundColor: LorescapeTokens.light.ink,
      minimumSize: const Size(0, 46),
      padding: const EdgeInsets.symmetric(horizontal: 18),
      shape: const StadiumBorder(),
      textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(fontSize: 15),
    ),
    icon: const Icon(Icons.headphones_outlined, size: 20),
    label: Text('visit.hear_story'.tr()),
  );
}

class _Controls extends StatelessWidget {
  const _Controls({
    required this.state,
    required this.canShoot,
    required this.onReview,
    required this.onShoot,
    required this.onFinish,
  });

  final RecordState state;
  final bool canShoot;
  final VoidCallback onReview;
  final VoidCallback onShoot;
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) {
    const tokens = LorescapeTokens.light;
    final lastPhoto = state.lastPhoto;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Semantics(
            button: true,
            enabled: lastPhoto != null,
            label: 'visit.last_photo'.tr(),
            child: GestureDetector(
              onTap: lastPhoto == null ? null : onReview,
              child: Container(
                width: 64,
                height: 64,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: tokens.inkBg3,
                  borderRadius: BorderRadius.circular(tokens.rImg),
                ),
                child: lastPhoto == null
                    ? null
                    : Image.file(
                        lastPhoto,
                        fit: BoxFit.cover,
                        cacheWidth: 192,
                        gaplessPlayback: true,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      ),
              ),
            ),
          ),
          Semantics(
            button: true,
            enabled: canShoot,
            label: 'visit.take_photo'.tr(),
            child: GestureDetector(
              key: const Key('shutter'),
              onTap: canShoot ? onShoot : null,
              child: Container(
                width: 88,
                height: 88,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 4),
                ),
                child: AnimatedOpacity(
                  opacity: canShoot ? 1 : 0.4,
                  duration: const Duration(milliseconds: 80),
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ),
          SizedBox.square(
            dimension: 64,
            child: FilledButton(
              onPressed: onFinish,
              style: FilledButton.styleFrom(
                backgroundColor: tokens.record,
                foregroundColor: tokens.onRecord,
                padding: EdgeInsets.zero,
                shape: const CircleBorder(),
                textStyle: Theme.of(
                  context,
                ).textTheme.labelLarge?.copyWith(fontSize: 15),
              ),
              child: Text('visit.done'.tr()),
            ),
          ),
        ],
      ),
    );
  }
}

class _CameraProblemView extends StatelessWidget {
  const _CameraProblemView({
    required this.problem,
    required this.onOpenSettings,
  });

  final CameraProblem problem;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    const tokens = LorescapeTokens.light;
    final denied = problem == CameraProblem.permissionDenied;
    return ColoredBox(
      color: tokens.inkBg2,
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              denied
                  ? 'visit.camera_denied'.tr()
                  : 'visit.camera_unavailable'.tr(),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, height: 1.6, color: tokens.onDark),
            ),
            if (denied)
              TextButton(
                onPressed: onOpenSettings,
                style: TextButton.styleFrom(
                  foregroundColor: tokens.accentOnDark,
                ),
                child: Text('visit.open_system_settings'.tr()),
              ),
          ],
        ),
      ),
    );
  }
}
