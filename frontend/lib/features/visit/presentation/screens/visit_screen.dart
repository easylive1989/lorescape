import 'dart:async';

import 'package:context_app/app/config/lorescape_tokens.dart';
import 'package:context_app/app/config/theme_config.dart';
import 'package:context_app/features/journey/providers.dart';
import 'package:context_app/features/visit/domain/models/place_choice.dart';
import 'package:context_app/features/visit/domain/models/visit.dart';
import 'package:context_app/features/visit/domain/models/visit_photo.dart';
import 'package:context_app/features/visit/domain/use_cases/visit_recorder.dart';
import 'package:context_app/features/visit/presentation/open_story.dart';
import 'package:context_app/features/visit/presentation/screens/place_picker_screen.dart';
import 'package:context_app/features/visit/presentation/widgets/record_widgets.dart';
import 'package:context_app/features/visit/presentation/widgets/visit_photo_image.dart';
import 'package:context_app/features/visit/providers.dart';
import 'package:context_app/shared/widgets/adaptive/adaptive_widgets.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// 一個地點的紀錄：挑照片和寫心得在同一頁。改了就存，不用另外按儲存。
class VisitScreen extends ConsumerWidget {
  const VisitScreen({super.key, required this.visitId});

  final String visitId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final visits = ref.watch(visitsProvider);
    final visit = visits.valueOrNull
        ?.where((visit) => visit.id == visitId)
        .firstOrNull;
    if (visit != null) return _VisitView(key: ValueKey(visitId), visit: visit);
    return Scaffold(
      appBar: AppBar(),
      body: Center(
        child: visits.isLoading
            ? const AdaptiveProgressIndicator()
            : Text(
                visits.hasError
                    ? 'visit.load_error'.tr()
                    : 'visit.not_found'.tr(),
                style: Theme.of(context).textTheme.bodyLarge,
              ),
      ),
    );
  }
}

class _VisitView extends ConsumerStatefulWidget {
  const _VisitView({super.key, required this.visit});

  final Visit visit;

  @override
  ConsumerState<_VisitView> createState() => _VisitViewState();
}

class _VisitViewState extends ConsumerState<_VisitView> {
  late final TextEditingController _note = TextEditingController(
    text: widget.visit.note,
  );

  // 離開頁面時還要存最後打的字，那時 ref 已經不能用了。
  late final VisitRecorder _recorder = ref.read(visitRecorderProvider);
  late String _savedNote = widget.visit.note;
  Timer? _saveTimer;
  bool _deleted = false;
  bool _busy = false;

  /// 離開頁面後才存檔失敗也要讓使用者知道，所以先留著。
  late ScaffoldMessengerState _messenger;

  static const Duration _saveDelay = Duration(milliseconds: 800);

  @override
  void initState() {
    super.initState();
    _recorder;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _messenger = ScaffoldMessenger.of(context);
  }

  @override
  void didUpdateWidget(_VisitView oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 別台裝置改過心得、同步回來時跟著更新；正在打的字不動。只看真的有變的
    // 那次：存檔後、清單重讀前，畫面會先用舊的一份重建。
    final note = widget.visit.note;
    if (note == oldWidget.visit.note) return;
    if (_note.text.trim() == _savedNote && note != _savedNote) {
      _note.text = note;
    }
    _savedNote = note;
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    unawaited(_run(_saveNote));
    _note.dispose();
    super.dispose();
  }

  void _onNoteChanged(String _) {
    _saveTimer?.cancel();
    _saveTimer = Timer(_saveDelay, () => _run(_saveNote));
  }

  Future<void> _saveNote() async {
    final note = _note.text.trim();
    if (_deleted || note == _savedNote) return;
    await _recorder.edit(
      widget.visit.id,
      (visit) => visit.copyWith(note: note),
    );
    _savedNote = note;
  }

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
    } catch (_) {
      _messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('visit.save_failed'.tr())));
    }
  }

  /// 會離開這一頁的動作：做完前不接受下一個，連點才不會開兩個頁面。
  Future<void> _once(Future<void> Function() action) async {
    if (_busy) return;
    _busy = true;
    await _run(action);
    _busy = false;
  }

  Future<void> _toggle(VisitPhoto photo) => _run(
    () => _recorder.edit(
      widget.visit.id,
      (visit) => visit.copyWith(
        photos: [
          for (final other in visit.photos)
            other.id == photo.id ? other.withKept(!other.kept) : other,
        ],
      ),
    ),
  );

  Future<void> _changePlace() => _once(() async {
    final visit = widget.visit;
    final choice = await context.push<PlaceChoice>(
      '/place-picker',
      extra: PlacePickerArgs(
        time: visit.visitedAt,
        position: visit.location,
        current: PlaceChoice(
          name: visit.name,
          placeId: visit.placeId,
          address: visit.address,
          location: visit.location,
        ),
      ),
    );
    if (choice != null) await _recorder.changePlace(visit.id, choice);
  });

  Future<void> _hearStory() => _once(() async {
    final place = widget.visit.toPlace();
    if (place == null) return;
    final heard = await ref.read(myJourneyProvider.future);
    // 不等它回來：選好故事後那一頁會被播放頁換掉，永遠等不到結果。
    if (mounted) unawaited(openStory(context, place: place, heard: heard));
  });

  Future<void> _finish() => _once(() async {
    _saveTimer?.cancel();
    await _saveNote();
    await _recorder.edit(
      widget.visit.id,
      (visit) =>
          visit.photosReviewed ? visit : visit.copyWith(photosReviewed: true),
    );
    if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) context.pop();
  });

  Future<void> _delete() async {
    final confirmed = await showAdaptiveAlertDialog<bool>(
      context: context,
      title: 'visit.delete'.tr(),
      content: 'visit.delete_message'.tr(),
      actions: [
        AdaptiveDialogAction(label: 'visit.cancel'.tr(), result: false),
        AdaptiveDialogAction(
          label: 'visit.delete'.tr(),
          isDestructive: true,
          result: true,
        ),
      ],
    );
    if (confirmed != true || !mounted) return;

    _deleted = true;
    final deleting = _run(() => _recorder.delete(widget.visit.id));
    // 不等刪完就離開：留在頁面上會閃一下「紀錄已經不在」。
    context.pop();
    await deleting;
  }

  @override
  Widget build(BuildContext context) {
    final visit = widget.visit;
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final photos = visit.photos;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'visit.back'.tr(),
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back),
        ),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 20),
              child: Text(
                DateFormat('M/d HH:mm').format(visit.visitedAt),
                textScaler: MediaQuery.textScalerOf(
                  context,
                ).clamp(maxScaleFactor: 1.2),
                style: numeralStyle(fontSize: 18, color: tokens.ink2),
              ),
            ),
          ),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 20, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Semantics(
                      button: true,
                      hint: 'visit.change_place'.tr(),
                      child: InkWell(
                        onTap: _changePlace,
                        child: Text(
                          placeLabel(visit.name),
                          style: textTheme.displayMedium?.copyWith(
                            fontSize: 30,
                            height: 1.3,
                            letterSpacing: 0,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (visit.placeId != null) ...[
                    const SizedBox(width: 12),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 160),
                      child: MediaQuery.withClampedTextScaling(
                        maxScaleFactor: 1.3,
                        child: FilledButton.icon(
                          onPressed: _hearStory,
                          style: FilledButton.styleFrom(
                            backgroundColor: tokens.clayTint,
                            foregroundColor: tokens.clay,
                            minimumSize: const Size(0, 44),
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            shape: const StadiumBorder(),
                            textStyle: textTheme.labelLarge?.copyWith(
                              fontSize: 15,
                            ),
                          ),
                          icon: const Icon(Icons.headphones_outlined, size: 20),
                          label: Text(
                            'visit.story'.tr(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (photos.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 6, 24, 12),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    (visit.needsPhotoReview
                            ? 'visit.picked_hint'
                            : 'visit.kept_hint')
                        .tr(args: ['${visit.keptPhotos.length}']),
                    style: textTheme.bodyMedium?.copyWith(fontSize: 15),
                  ),
                ),
              ),
            ),
            SliverGrid.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 3,
                crossAxisSpacing: 3,
              ),
              itemCount: photos.length,
              itemBuilder: (context, index) => _PhotoTile(
                key: ValueKey(photos[index].id),
                photo: photos[index],
                number: index + 1,
                onTap: () => _toggle(photos[index]),
                onLongPress: () => _showPhoto(context, photos[index]),
              ),
            ),
          ],
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
              child: Semantics(
                label: 'visit.note_label'.tr(),
                child: TextField(
                  controller: _note,
                  onChanged: _onNoteChanged,
                  minLines: 4,
                  maxLines: null,
                  keyboardType: TextInputType.multiline,
                  textCapitalization: TextCapitalization.sentences,
                  style: textTheme.bodyLarge?.copyWith(
                    fontSize: 17,
                    height: 1.8,
                  ),
                  decoration: InputDecoration(
                    hintText: 'visit.note_hint'.tr(),
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: Center(
                child: TextButton(
                  onPressed: _delete,
                  style: TextButton.styleFrom(foregroundColor: tokens.ink2),
                  child: Text('visit.delete'.tr()),
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        child: FilledButton(
          onPressed: _finish,
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(56),
            shape: const StadiumBorder(),
          ),
          child: Text('visit.done'.tr()),
        ),
      ),
    );
  }
}

/// 全螢幕看一張，可以放大。
Future<void> _showPhoto(BuildContext context, VisitPhoto photo) =>
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (context) => Scaffold(
          backgroundColor: Colors.black,
          body: Stack(
            fit: StackFit.expand,
            children: [
              InteractiveViewer(
                maxScale: 5,
                child: VisitPhotoImage(photo, fit: BoxFit.contain),
              ),
              Align(
                alignment: Alignment.topLeft,
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: PhotoOverlayButton(
                      icon: Icons.close,
                      tooltip: 'visit.close'.tr(),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({
    super.key,
    required this.photo,
    required this.number,
    required this.onTap,
    required this.onLongPress,
  });

  final VisitPhoto photo;
  final int number;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final kept = photo.kept;
    return Semantics(
      button: true,
      selected: kept,
      label: (kept ? 'visit.photo_kept' : 'visit.photo_dropped').tr(
        args: ['$number'],
      ),
      child: GestureDetector(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Stack(
          fit: StackFit.expand,
          children: [
            AnimatedOpacity(
              opacity: kept ? 1 : 0.38,
              duration: const Duration(milliseconds: 120),
              child: VisitPhotoImage(photo),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: kept ? tokens.clay : const Color(0x6610233A),
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: kept
                    ? Icon(Icons.check, size: 16, color: tokens.onClay)
                    : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
