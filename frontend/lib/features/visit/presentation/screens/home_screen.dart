import 'package:context_app/app/config/lorescape_tokens.dart';
import 'package:context_app/features/settings/providers.dart';
import 'package:context_app/features/visit/domain/models/trip_record.dart';
import 'package:context_app/features/visit/domain/models/visit.dart';
import 'package:context_app/features/visit/presentation/open_story.dart';
import 'package:context_app/features/visit/presentation/review.dart';
import 'package:context_app/features/visit/presentation/widgets/record_timeline.dart';
import 'package:context_app/features/visit/presentation/widgets/record_widgets.dart';
import 'package:context_app/features/visit/providers.dart';
import 'package:context_app/shared/widgets/adaptive/adaptive_widgets.dart';
import 'package:context_app/shared/widgets/lorescape/lorescape_widgets.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// 首頁：上面是這趟旅程的照片，下面是時間軸。只有四個出口：記下這裡、
/// 故事、足跡、我的。
///
/// 旅程結束後、照片還沒整理過時，時間軸換成要整理的地點。
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  void initState() {
    super.initState();
    ref.listenManual(homeRequestProvider, fireImmediately: true, (_, request) {
      if (request == null) return;
      // 可能正在 build，等這一幀結束再導頁。
      WidgetsBinding.instance.addPostFrameCallback((_) => _handle(request));
    });
  }

  Future<void> _handle(HomeRequest request) async {
    if (!mounted) return;
    ref.read(homeRequestProvider.notifier).state = null;
    switch (request) {
      case HomeRequest.record:
        await _openCamera();
      case HomeRequest.reviewPhotos:
        final records = await ref.read(tripRecordsProvider.future);
        if (!mounted) return;
        for (final record in records) {
          final visits = record.visitsToReview;
          final trip = record.trip;
          if (visits.isEmpty || trip == null) continue;
          openReview(
            context,
            tripId: trip.id,
            visitIds: [for (final visit in visits) visit.id],
          );
          return;
        }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 把畫面語言同步給不碰 BuildContext 的 controller。build 期間不能改
    // provider，所以等這一幀結束。
    final localeTag = context.locale.toLanguageTag();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(currentLanguageProvider.notifier).updateLanguage(localeTag);
    });
  }

  DateTime? _openedCameraAt;

  Future<void> _openCamera() async {
    // 連點兩下不能開出兩台相機。
    final now = DateTime.now();
    final last = _openedCameraAt;
    if (last != null && now.difference(last) < const Duration(seconds: 1)) {
      return;
    }
    _openedCameraAt = now;
    final visitId = await context.push<String>('/record');
    if (visitId != null && mounted) _confirmRecorded(visitId);
  }

  void _confirmRecorded(String visitId) {
    final color = context.tokens.paper;
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 6),
          // 有動作的提示預設會一直留著，這裡時間到就收起來。
          persist: false,
          content: Row(
            children: [
              Icon(Icons.check, size: 20, color: color),
              const SizedBox(width: 10),
              Expanded(child: Text('visit.recorded'.tr())),
            ],
          ),
          action: SnackBarAction(
            label: 'visit.add_note'.tr(),
            onPressed: () => context.push('/visit/$visitId'),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final records = ref.watch(tripRecordsProvider);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: statusBarStyleOf(context),
      child: Scaffold(
        body: records.when(
          // 記完一筆回來時沿用舊畫面，不要閃一下轉圈。
          skipLoadingOnReload: true,
          loading: () => const Center(child: AdaptiveProgressIndicator()),
          error: (_, _) =>
              _LoadError(onRetry: () => ref.invalidate(tripRecordsProvider)),
          data: (records) => records.isEmpty
              ? const _EmptyHome()
              : _Records(current: records.first, others: records.sublist(1)),
        ),
        bottomNavigationBar: _HomeBar(onRecord: _openCamera),
      ),
    );
  }
}

/// 固定在底部的兩顆按鈕。
class _HomeBar extends StatelessWidget {
  const _HomeBar({required this.onRecord});

  final VoidCallback onRecord;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textStyle = Theme.of(
      context,
    ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700, height: 1.3);
    return ColoredBox(
      color: tokens.paper,
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(20, 12, 20, 16),
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.2,
          child: Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: onRecord,
                  style: FilledButton.styleFrom(
                    backgroundColor: tokens.record,
                    foregroundColor: tokens.onRecord,
                    minimumSize: const Size.fromHeight(68),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    shape: const StadiumBorder(),
                    textStyle: textStyle?.copyWith(fontSize: 20),
                  ),
                  icon: const Icon(Icons.photo_camera_outlined, size: 26),
                  // 英文較長，窄螢幕縮小字級，不折行。
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('visit.record_here'.tr()),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 150),
                child: FilledButton.icon(
                  onPressed: () => context.push('/explore'),
                  style: FilledButton.styleFrom(
                    backgroundColor: tokens.clayTint,
                    foregroundColor: tokens.clay,
                    minimumSize: const Size(104, 68),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    shape: const StadiumBorder(),
                    textStyle: textStyle?.copyWith(fontSize: 17),
                  ),
                  icon: const Icon(Icons.headphones_outlined, size: 24),
                  label: Text('visit.stories'.tr()),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Records extends StatelessWidget {
  const _Records({required this.current, required this.others});

  final TripRecord current;
  final List<TripRecord> others;

  @override
  Widget build(BuildContext context) {
    final toReview = current.isActive || current.trip == null
        ? const <Visit>[]
        : current.visitsToReview;
    final past = [
      for (final record in others)
        if (record.trip != null) record,
    ];
    return Stack(
      children: [
        CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Stack(
                children: [
                  Semantics(
                    button: true,
                    child: GestureDetector(
                      onTap: () => openTripRecord(context, current),
                      child: PhotoHero(
                        image: TripCover(record: current),
                        height: toReview.isEmpty ? 372 : 300,
                        child: _HeroText(record: current),
                      ),
                    ),
                  ),
                  // 名字跟著照片捲走，不要疊在底下的字上。
                  const Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: IgnorePointer(
                      child: TopButtons(leading: _AppName(onPhoto: true)),
                    ),
                  ),
                ],
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 34),
              sliver: SliverList.list(
                children: toReview.isEmpty
                    ? _timeline(context, current)
                    : _reviewList(context, current, toReview),
              ),
            ),
            if (past.isNotEmpty)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                sliver: SliverList.list(children: _pastTrips(context, past)),
              ),
          ],
        ),
        const Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: TopButtons(
            actions: [
              _FootprintsButton(onPhoto: true),
              _SettingsButton(onPhoto: true),
            ],
          ),
        ),
      ],
    );
  }
}

class _AppName extends StatelessWidget {
  const _AppName({required this.onPhoto});

  final bool onPhoto;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 44),
    alignment: Alignment.centerLeft,
    padding: const EdgeInsets.only(left: 4),
    child: Text(
      'app.name'.tr(),
      textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.2),
      style: Theme.of(context).textTheme.displayMedium?.copyWith(
        fontSize: 26,
        height: 1.3,
        letterSpacing: 0,
        color: onPhoto ? Colors.white : null,
        shadows: onPhoto
            ? const [Shadow(color: Color(0x99000000), blurRadius: 10)]
            : null,
      ),
    ),
  );
}

class _FootprintsButton extends StatelessWidget {
  const _FootprintsButton({required this.onPhoto});

  final bool onPhoto;

  @override
  Widget build(BuildContext context) => RoundButton(
    icon: Icons.place_outlined,
    label: 'visit.open_footprints'.tr(),
    tooltip: 'visit.open_footprints'.tr(),
    onPhoto: onPhoto,
    onPressed: () => context.push('/journey'),
  );
}

class _SettingsButton extends StatelessWidget {
  const _SettingsButton({required this.onPhoto});

  final bool onPhoto;

  @override
  Widget build(BuildContext context) => RoundButton(
    icon: Icons.person_outline,
    tooltip: 'visit.open_settings'.tr(),
    onPhoto: onPhoto,
    onPressed: () => context.push('/settings'),
  );
}

class _HeroText extends StatelessWidget {
  const _HeroText({required this.record});

  final TripRecord record;

  /// 結束多久以內還說「剛結束」。
  static const Duration _justEnded = Duration(days: 30);

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final String? status;
    if (record.trip == null) {
      status = null;
    } else if (record.isActive) {
      status = 'visit.traveling_day'.tr(args: ['${record.dayNumber(now)}']);
    } else if (now.difference(record.lastActivity) < _justEnded) {
      status = 'visit.just_ended'.tr();
    } else {
      status = 'visit.latest_trip'.tr();
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (status != null)
          Text(status, style: const TextStyle(fontWeight: FontWeight.w700)),
        Text(
          tripLabel(record),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.displayLarge?.copyWith(
            fontSize: 38,
            height: 1.3,
            letterSpacing: 0,
            color: Colors.white,
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                'visit.summary'.tr(
                  namedArgs: {
                    'places': '${record.stops.length}',
                    'photos': '${record.keptPhotos.length}',
                  },
                ),
              ),
            ),
            const Icon(Icons.chevron_right, size: 20, color: Colors.white),
          ],
        ),
      ],
    );
  }
}

/// 最新的在最上面：剛記下的那一筆，回到首頁馬上看得到。
List<Widget> _timeline(BuildContext context, TripRecord record) {
  if (record.stops.isEmpty) {
    return [
      Text(
        'visit.trip_empty'.tr(),
        style: Theme.of(context).textTheme.bodyMedium,
      ),
    ];
  }
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final yesterday = DateTime(now.year, now.month, now.day - 1);
  return [
    for (final (dayIndex, day) in record.days.reversed.indexed) ...[
      if (dayIndex > 0) const SizedBox(height: 26),
      TimelineDayHeader(
        label: day.date == today
            ? 'visit.today'.tr()
            : day.date == yesterday
            ? 'visit.yesterday'.tr()
            : 'visit.day_number'.tr(args: ['${record.dayNumber(day.date)}']),
        date: day.date,
      ),
      for (final (index, stop) in day.stops.reversed.indexed)
        _HomeStop(
          key: ValueKey(stop.id),
          stop: stop,
          isLastOfDay: index == day.stops.length - 1,
        ),
    ],
  ];
}

class _HomeStop extends StatelessWidget {
  const _HomeStop({super.key, required this.stop, required this.isLastOfDay});

  final RecordStop stop;
  final bool isLastOfDay;

  @override
  Widget build(BuildContext context) {
    final stop = this.stop;
    return switch (stop) {
      VisitStop(:final visit, :final stories) => TimelineStop(
        stop: stop,
        onTap: () => context.push('/visit/${visit.id}'),
        isLastOfDay: isLastOfDay,
        children: [
          if (visit.keptPhotos.isNotEmpty)
            PhotoStrip(photos: visit.keptPhotos.take(3).toList()),
          if (visit.note.isNotEmpty)
            Text(
              visit.note,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(fontSize: 15),
            ),
          for (final story in stories) HeardStoryPill(story),
        ],
      ),
      StoryStop(:final entry) => TimelineStop(
        stop: stop,
        onTap: () => replayStory(context, entry),
        isLastOfDay: isLastOfDay,
        children: [HeardStoryPill(entry)],
      ),
    };
  }
}

/// 旅程剛結束：列出還沒整理的地點。
List<Widget> _reviewList(
  BuildContext context,
  TripRecord record,
  List<Visit> visits,
) {
  void start(int from) => openReview(
    context,
    tripId: record.trip!.id,
    visitIds: [for (final visit in visits) visit.id],
    index: from,
  );
  return [
    SectionTitle('visit.review_title'.tr(), bottom: 4),
    Text(
      'visit.review_body'.tr(),
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 15),
    ),
    const SizedBox(height: 18),
    for (final (index, visit) in visits.indexed)
      _ReviewRow(visit: visit, onTap: () => start(index)),
    const SizedBox(height: 6),
    BigButton(label: 'visit.review_start'.tr(), onPressed: () => start(0)),
  ];
}

class _ReviewRow extends StatelessWidget {
  const _ReviewRow({required this.visit, required this.onTap});

  final Visit visit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final total = visit.photos.length;
    final kept = visit.keptPhotos.length;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(tokens.rImg),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Row(
              children: [
                SizedBox.square(
                  dimension: 72,
                  child: RoundedPhoto(
                    visit.keptPhotos.firstOrNull ?? visit.photos.first,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        placeLabel(visit.name),
                        style: TextStyle(
                          fontSize: 17,
                          height: 1.4,
                          fontWeight: FontWeight.w700,
                          color: tokens.ink,
                        ),
                      ),
                      Text(
                        kept == total
                            ? 'visit.review_all_kept'.tr(args: ['$total'])
                            : 'visit.review_picked'.tr(
                                namedArgs: {'total': '$total', 'kept': '$kept'},
                              ),
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.5,
                          color: tokens.ink2,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, size: 22, color: tokens.ink2),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 首頁只放最近幾趟，其他的在足跡。
const int _pastTripsShown = 4;

/// 標題與兩個一排的旅程。
List<Widget> _pastTrips(BuildContext context, List<TripRecord> all) {
  final records = all.take(_pastTripsShown).toList();
  return [
    SectionTitle('visit.past_trips'.tr()),
    for (var i = 0; i < records.length; i += 2)
      Padding(
        padding: EdgeInsets.only(top: i == 0 ? 0 : 20),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _PastTrip(record: records[i])),
            const SizedBox(width: 12),
            Expanded(
              child: i + 1 < records.length
                  ? _PastTrip(record: records[i + 1])
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
  ];
}

class _PastTrip extends StatelessWidget {
  const _PastTrip({required this.record});

  final TripRecord record;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final start = record.startDate;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: () => openTripRecord(context, record),
          borderRadius: BorderRadius.circular(tokens.rLg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 112,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(tokens.rLg),
                  child: TripCover(record: record),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                tripLabel(record),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.titleMedium?.copyWith(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                'visit.past_summary'.tr(
                  namedArgs: {
                    'date': start == null ? '' : '${start.year}/${start.month}',
                    'photos': '${record.keptPhotos.length}',
                  },
                ),
                style: textTheme.bodySmall?.copyWith(color: tokens.ink2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyHome extends StatelessWidget {
  const _EmptyHome();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const TopButtons(
          leading: _AppName(onPhoto: false),
          actions: [
            _FootprintsButton(onPhoto: false),
            _SettingsButton(onPhoto: false),
          ],
        ),
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Center(child: BrandMark(width: 200)),
                  const SizedBox(height: 40),
                  PageTitle('visit.empty_title'.tr(), fontSize: 34),
                  const SizedBox(height: 14),
                  Text(
                    'visit.empty_body'.tr(),
                    style: textTheme.bodyLarge?.copyWith(
                      height: 1.7,
                      color: context.tokens.ink2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'visit.load_error'.tr(),
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        const SizedBox(height: 8),
        TextButton(onPressed: onRetry, child: Text('visit.retry'.tr())),
      ],
    ),
  );
}
