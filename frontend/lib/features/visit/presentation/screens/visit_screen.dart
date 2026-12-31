import 'dart:async';

import 'package:context_app/app/config/lorescape_tokens.dart';
import 'package:context_app/app/config/theme_config.dart';
import 'package:context_app/features/journey/domain/models/journey_entry.dart';
import 'package:context_app/features/journey/providers.dart';
import 'package:context_app/features/visit/domain/models/trip_record.dart';
import 'package:context_app/features/visit/domain/models/place_choice.dart';
import 'package:context_app/features/visit/domain/models/visit.dart';
import 'package:context_app/features/visit/domain/models/visit_photo.dart';
import 'package:context_app/features/visit/domain/use_cases/visit_recorder.dart';
import 'package:context_app/features/visit/presentation/open_story.dart';
import 'package:context_app/features/visit/presentation/screens/place_picker_screen.dart';
import 'package:context_app/features/visit/presentation/review.dart';
import 'package:context_app/features/visit/presentation/screens/visit_photos_screen.dart';
import 'package:context_app/features/visit/presentation/widgets/destination_trip_panel.dart';
import 'package:context_app/features/visit/presentation/widgets/record_widgets.dart';
import 'package:context_app/features/visit/presentation/widgets/visit_photo_image.dart';
import 'package:context_app/features/visit/providers.dart';
import 'package:context_app/shared/widgets/adaptive/adaptive_widgets.dart';
import 'package:context_app/shared/widgets/journal/lorescape_date_picker.dart';
import 'package:context_app/shared/widgets/lorescape/lorescape_widgets.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// 一個地點的紀錄：挑照片和寫心得在同一頁。改了就存，不用另外按儲存。
class VisitScreen extends ConsumerWidget {
  const VisitScreen({super.key, required this.visitId, this.review});

  final String visitId;

  /// 旅程結束後一個接一個整理時，現在到第幾個。
  final ReviewProgress? review;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final visits = ref.watch(visitsProvider);
    final visit = visits.valueOrNull
        ?.where((visit) => visit.id == visitId)
        .firstOrNull;
    if (visit != null) {
      return _VisitView(key: ValueKey(visitId), visit: visit, review: review);
    }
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
  const _VisitView({super.key, required this.visit, required this.review});

  final Visit visit;
  final ReviewProgress? review;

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

  Future<void> _changeTime() => _once(() async {
    final before = widget.visit.visitedAt;
    final date = await showLorescapeDatePicker(
      context: context,
      initialDate: before,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(before),
    );
    if (time == null) return;
    await _recorder.edit(
      widget.visit.id,
      (visit) => visit.copyWith(
        visitedAt: DateTime(
          date.year,
          date.month,
          date.day,
          time.hour,
          time.minute,
        ),
      ),
    );
  });

  Future<void> _moveToTrip() => _once(() async {
    final visit = widget.visit;
    final destination = await askDestinationTrip(
      context,
      currentTripId: visit.tripId,
    );
    if (destination == null) return;
    await ref.read(moveToTripProvider)(
      visits: [visit],
      stories: _stories,
      tripId: destination.tripId,
    );
  });

  Future<void> _addFromGallery() => _once(() async {
    final photos = await ref.read(photoGalleryProvider).pick();
    if (photos.isEmpty || !mounted) return;
    await ref.read(importPhotosProvider).addToVisit(widget.visit.id, photos);
  });

  Future<void> _hearStory() => _once(() async {
    final place = widget.visit.toPlace();
    if (place == null) return;
    final heard = await ref.read(myJourneyProvider.future);
    // 不等它回來：選好故事後那一頁會被播放頁換掉，永遠等不到結果。
    if (mounted) unawaited(openStory(context, place: place, heard: heard));
  });

  /// 在這裡聽過的故事。
  List<JourneyEntry> get _stories => storiesOf(
    ref.read(tripRecordsProvider).valueOrNull ?? const [],
    widget.visit.id,
  );

  Future<void> _finish() => _once(() async {
    _saveTimer?.cancel();
    await _saveNote();
    await _recorder.edit(
      widget.visit.id,
      (visit) =>
          visit.photosReviewed ? visit : visit.copyWith(photosReviewed: true),
    );
    if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? false)) return;
    final review = widget.review;
    if (review == null) {
      context.pop();
    } else if (review.isLast) {
      context.pushReplacement('/trip/${review.tripId}');
    } else {
      openReview(
        context,
        tripId: review.tripId,
        visitIds: review.visitIds,
        index: review.index + 1,
        replace: true,
      );
    }
  });

  Future<void> _delete() async {
    final visit = widget.visit;
    final confirmed = await confirmAction(
      context: context,
      title: 'visit.delete_title'.tr(args: [placeLabel(visit.name)]),
      message: visit.photos.isEmpty
          ? 'visit.delete_message_no_photo'.tr()
          : 'visit.delete_message'.tr(args: ['${visit.photos.length}']),
      confirmLabel: 'visit.delete_confirm'.tr(),
      cancelLabel: 'visit.keep'.tr(),
    );
    if (!confirmed || !mounted) return;

    _deleted = true;
    final deleting = _run(() => _recorder.delete(visit.id));
    // 不等刪完就離開：留在頁面上會閃一下「紀錄已經不在」。
    context.pop();
    await deleting;
  }

  Future<void> _showMore() async {
    final visit = widget.visit;
    final action = await showPanel<Future<void> Function()>(
      context: context,
      builder: (context) {
        void choose(Future<void> Function() action) =>
            Navigator.of(context).pop(action);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionTitle(placeLabel(visit.name), bottom: 6),
            if (visit.toPlace() != null && _stories.isEmpty)
              LineRow(
                icon: Icons.headphones_outlined,
                title: 'visit.hear_story'.tr(),
                hasDivider: false,
                trailing: const NextHint(),
                onTap: () => choose(_hearStory),
              ),
            LineRow(
              icon: Icons.place_outlined,
              title: 'visit.change_place'.tr(),
              hasDivider: visit.toPlace() != null && _stories.isEmpty,
              trailing: const NextHint(),
              onTap: () => choose(_changePlace),
            ),
            LineRow(
              icon: Icons.schedule,
              title: 'visit.change_time'.tr(),
              trailing: NextHint(
                DateFormat('M/d HH:mm').format(visit.visitedAt),
              ),
              onTap: () => choose(_changeTime),
            ),
            LineRow(
              icon: Icons.drive_file_move_outline,
              title: 'visit.move_to_trip'.tr(),
              trailing: const NextHint(),
              onTap: () => choose(_moveToTrip),
            ),
            LineRow(
              icon: Icons.photo_library_outlined,
              title: 'visit.add_from_gallery'.tr(),
              trailing: const NextHint(),
              onTap: () => choose(_addFromGallery),
            ),
            LineRow(
              icon: Icons.delete_outline,
              title: 'visit.delete'.tr(),
              isDestructive: true,
              onTap: () => choose(_delete),
            ),
          ],
        );
      },
    );
    if (action != null && mounted) await action();
  }

  @override
  Widget build(BuildContext context) {
    final visit = widget.visit;
    final review = widget.review;
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final photos = visit.photos;
    final stories = storiesOf(
      ref.watch(tripRecordsProvider).valueOrNull ?? const [],
      visit.id,
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: statusBarStyleOf(context),
      child: Scaffold(
        body: Column(
          children: [
            TopButtons(
              leading: const BackRoundButton(),
              middle: review == null
                  ? null
                  : Text(
                      'visit.review_progress'.tr(
                        namedArgs: {
                          'index': '${review.index + 1}',
                          'total': '${review.visitIds.length}',
                        },
                      ),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: tokens.ink2,
                      ),
                    ),
              actions: [
                RoundButton(
                  icon: Icons.more_horiz,
                  tooltip: 'visit.more'.tr(),
                  onPressed: _showMore,
                ),
              ],
            ),
            Expanded(
              child: CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    sliver: SliverList.list(
                      children: [
                        PageTitle(placeLabel(visit.name)),
                        const SizedBox(height: 2),
                        _Summary(visit: visit),
                      ],
                    ),
                  ),
                  if (photos.isNotEmpty)
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                      sliver: SliverGrid.builder(
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 3,
                              mainAxisSpacing: 7,
                              crossAxisSpacing: 7,
                            ),
                        itemCount: photos.length,
                        itemBuilder: (context, index) => _PhotoTile(
                          key: ValueKey(photos[index].id),
                          photo: photos[index],
                          number: index + 1,
                          onOpen: () => showVisitPhotos(
                            context,
                            visitId: visit.id,
                            photos: photos,
                            index: index,
                          ),
                          onToggle: () => _toggle(photos[index]),
                        ),
                      ),
                    ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    sliver: SliverList.list(
                      children: [
                        for (final story in stories)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: HeardStoryPill(story),
                          ),
                        Semantics(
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
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: BottomActions([
          BigButton(
            label: review == null
                ? 'visit.finish'.tr()
                : review.isLast
                ? 'visit.finish_review'.tr()
                : 'visit.finish_next'.tr(),
            onPressed: _finish,
          ),
        ]),
      ),
    );
  }
}

/// 時間，以及留下幾張。
class _Summary extends StatelessWidget {
  const _Summary({required this.visit});

  final Visit visit;

  @override
  Widget build(BuildContext context) {
    final color = context.tokens.ink2;
    return Semantics(
      liveRegion: true,
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: DateFormat('M/d HH:mm').format(visit.visitedAt),
              style: numeralStyle(fontSize: 15, color: color),
            ),
            if (visit.photos.isNotEmpty) ...[
              TextSpan(text: 'visit.comma'.tr()),
              TextSpan(
                text: 'visit.kept_hint'.tr(
                  args: ['${visit.keptPhotos.length}'],
                ),
              ),
            ],
          ],
        ),
        style: TextStyle(fontSize: 15, height: 1.6, color: color),
      ),
    );
  }
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({
    super.key,
    required this.photo,
    required this.number,
    required this.onOpen,
    required this.onToggle,
  });

  final VisitPhoto photo;
  final int number;

  /// 點照片：放大一張一張看。
  final VoidCallback onOpen;

  /// 點右上角的勾：直接改留不留。
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final kept = photo.kept;
    final label = (kept ? 'visit.photo_kept' : 'visit.photo_dropped').tr(
      args: ['$number'],
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(context.tokens.rImg),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Semantics(
            button: true,
            label: label,
            child: GestureDetector(
              onTap: onOpen,
              child: ColoredBox(
                color: context.tokens.paperSunk,
                child: AnimatedOpacity(
                  opacity: kept ? 1 : 0.38,
                  duration: const Duration(milliseconds: 120),
                  child: VisitPhotoImage(photo),
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.topRight,
            child: Semantics(
              button: true,
              checked: kept,
              label: 'visit.keep_photo'.tr(args: ['$number']),
              child: GestureDetector(
                key: ValueKey('keep-${photo.id}'),
                behavior: HitTestBehavior.opaque,
                onTap: onToggle,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 6, 12),
                  child: Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: kept
                          ? LorescapeTokens.light.clay
                          : const Color(0x9E0C0E18),
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: kept
                        ? const Icon(Icons.check, size: 15, color: Colors.white)
                        : null,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
