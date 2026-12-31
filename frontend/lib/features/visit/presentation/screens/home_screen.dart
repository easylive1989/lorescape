import 'package:context_app/app/config/lorescape_tokens.dart';
import 'package:context_app/features/settings/providers.dart';
import 'package:context_app/features/visit/domain/models/trip_record.dart';
import 'package:context_app/features/visit/presentation/open_story.dart';
import 'package:context_app/features/visit/presentation/widgets/record_timeline.dart';
import 'package:context_app/features/visit/presentation/widgets/record_widgets.dart';
import 'package:context_app/features/visit/providers.dart';
import 'package:context_app/shared/widgets/adaptive/adaptive_widgets.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// 首頁：上面是這趟旅程的照片，下面是時間軸，「記下這裡」固定在底部。
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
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
              : _Records(current: records.first, past: records.sublist(1)),
        ),
        bottomNavigationBar: SafeArea(
          minimum: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: RecordHereButton(onPressed: () => context.push('/record')),
        ),
      ),
    );
  }
}

class _Records extends StatelessWidget {
  const _Records({required this.current, required this.past});

  final TripRecord current;
  final List<TripRecord> past;

  static const double _heroHeight = 372;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            children: [
              GestureDetector(
                onTap: () => _openTrip(context, current),
                child: PhotoHero(
                  record: current,
                  height: _heroHeight,
                  child: _HeroText(record: current),
                ),
              ),
              const Positioned(
                top: 0,
                left: 20,
                right: 20,
                child: SafeArea(bottom: false, child: _Header(onPhoto: true)),
              ),
            ],
          ),
          Transform.translate(
            offset: const Offset(0, -HeroSheet.overlap),
            child: HeroSheet(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Timeline(record: current),
                  if (past.isNotEmpty) _PastTrips(records: past),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

void _openTrip(BuildContext context, TripRecord record) =>
    context.push('/trip/${record.trip?.id ?? 'uncategorized'}');

class _Header extends StatelessWidget {
  const _Header({required this.onPhoto});

  final bool onPhoto;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Row(
      children: [
        Expanded(
          child: Text(
            'visit.home_title'.tr(),
            style: Theme.of(context).textTheme.displayMedium?.copyWith(
              fontSize: 32,
              height: 1.3,
              color: onPhoto ? Colors.white : null,
              shadows: onPhoto
                  ? const [Shadow(color: Color(0x99000000), blurRadius: 10)]
                  : null,
            ),
          ),
        ),
        PhotoOverlayButton(
          icon: Icons.place_outlined,
          tooltip: 'visit.open_footprints'.tr(),
          onPressed: () => context.push('/journey'),
        ),
        const SizedBox(width: 10),
        PhotoOverlayButton(
          icon: Icons.person_outline,
          tooltip: 'visit.open_settings'.tr(),
          onPressed: () => context.push('/settings'),
        ),
      ],
    ),
  );
}

class _HeroText extends StatelessWidget {
  const _HeroText({required this.record});

  final TripRecord record;

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(fontSize: 15, height: 1.5, color: Colors.white);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          record.isActive
              ? 'visit.traveling_day'.tr(
                  args: ['${record.dayNumber(DateTime.now())}'],
                )
              : 'visit.latest_trip'.tr(),
          style: style.copyWith(fontWeight: FontWeight.w700),
        ),
        Text(
          record.trip?.name ?? 'trip.uncategorized'.tr(),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.displayLarge?.copyWith(
            fontSize: 36,
            height: 1.3,
            letterSpacing: 0,
            color: Colors.white,
          ),
        ),
        Text(
          'visit.summary'.tr(
            namedArgs: {
              'places': '${record.stops.length}',
              'photos': '${record.keptPhotos.length}',
            },
          ),
          style: style,
        ),
      ],
    );
  }
}

/// 最新的在最上面：剛記下的那一筆，回到首頁馬上看得到。
class _Timeline extends StatelessWidget {
  const _Timeline({required this.record});

  final TripRecord record;

  @override
  Widget build(BuildContext context) {
    if (record.stops.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Text(
          'visit.trip_empty'.tr(),
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      );
    }
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    final days = record.days.reversed.toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (dayIndex, day) in days.indexed) ...[
          if (dayIndex > 0) const SizedBox(height: 26),
          TimelineDayHeader(
            label: day.date == today
                ? 'visit.today'.tr()
                : day.date == yesterday
                ? 'visit.yesterday'.tr()
                : 'visit.day_number'.tr(
                    args: ['${record.dayNumber(day.date)}'],
                  ),
            date: day.date,
          ),
          for (final (index, stop) in day.stops.reversed.indexed)
            _HomeStop(
              key: ValueKey(stop.id),
              stop: stop,
              isNewest: dayIndex == 0 && index == 0,
              isLastOfDay: index == day.stops.length - 1,
            ),
        ],
      ],
    );
  }
}

class _HomeStop extends StatelessWidget {
  const _HomeStop({
    super.key,
    required this.stop,
    required this.isNewest,
    required this.isLastOfDay,
  });

  final RecordStop stop;
  final bool isNewest;
  final bool isLastOfDay;

  @override
  Widget build(BuildContext context) {
    final stop = this.stop;
    final note = Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 15);
    switch (stop) {
      case VisitStop(:final visit):
        void open() => context.push('/visit/${visit.id}');
        return TimelineStop(
          stop: stop,
          onTap: open,
          isFilled: isNewest,
          isLastOfDay: isLastOfDay,
          children: [
            if (visit.keptPhotos.isNotEmpty)
              PhotoStrip(photos: visit.keptPhotos.take(3).toList()),
            if (visit.note.isNotEmpty)
              Text(
                visit.note,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: note,
              ),
            if (visit.needsPhotoReview)
              TimelineAction(
                label: 'visit.picked_for_you'.tr(
                  args: ['${visit.keptPhotos.length}'],
                ),
                action: 'visit.review'.tr(),
                onTap: open,
              ),
          ],
        );
      case StoryStop(:final entry):
        void replay() => replayStory(context, entry);
        return TimelineStop(
          stop: stop,
          onTap: replay,
          isFilled: isNewest,
          isLastOfDay: isLastOfDay,
          children: [
            TimelineAction(
              label: entry.storyHook?.title ?? 'visit.story'.tr(),
              action: 'visit.replay'.tr(),
              onTap: replay,
            ),
          ],
        );
    }
  }
}

class _PastTrips extends StatelessWidget {
  const _PastTrips({required this.records});

  final List<TripRecord> records;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 36),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'visit.past_trips'.tr(),
          style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 19),
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = (constraints.maxWidth - 12) / 2;
            return Wrap(
              spacing: 12,
              runSpacing: 20,
              children: [
                for (final record in records)
                  SizedBox(
                    width: width,
                    child: _PastTrip(record: record),
                  ),
              ],
            );
          },
        ),
      ],
    ),
  );
}

class _PastTrip extends StatelessWidget {
  const _PastTrip({required this.record});

  final TripRecord record;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final start = record.startDate;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: () => _openTrip(context, record),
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
              record.trip?.name ?? 'trip.uncategorized'.tr(),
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
              style: textTheme.bodySmall,
            ),
          ],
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
    final tokens = context.tokens;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _Header(onPhoto: false),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: SizedBox(
                          width: 240,
                          height: 165,
                          child: CustomPaint(
                            painter: _MountainsPainter(tokens.clay),
                          ),
                        ),
                      ),
                      const SizedBox(height: 40),
                      Text(
                        'visit.empty_title'.tr(),
                        style: textTheme.displayLarge?.copyWith(
                          height: 1.3,
                          letterSpacing: 0,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'visit.empty_body'.tr(),
                        style: textTheme.bodyLarge?.copyWith(
                          height: 1.7,
                          color: tokens.ink2,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 兩座山與一條蜿蜒的小路，與 App icon 同一個圖形。
class _MountainsPainter extends CustomPainter {
  const _MountainsPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 320, size.height / 220);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 13
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(
      Path()
        ..moveTo(120, 206)
        ..lineTo(14, 206)
        ..lineTo(100, 62)
        ..lineTo(136, 120)
        ..lineTo(196, 14)
        ..lineTo(306, 206)
        ..lineTo(230, 206),
      paint,
    );
    final trail = Path()
      ..moveTo(140, 130)
      ..cubicTo(196, 142, 208, 176, 146, 206);
    for (final metric in trail.computeMetrics()) {
      for (var start = 0.0; start < metric.length; start += 33) {
        canvas.drawPath(metric.extractPath(start, start + 12), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_MountainsPainter oldDelegate) =>
      oldDelegate.color != color;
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
