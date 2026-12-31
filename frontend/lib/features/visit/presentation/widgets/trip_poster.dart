import 'package:context_app/app/config/lorescape_tokens.dart';
import 'package:context_app/app/config/theme_config.dart';
import 'package:context_app/features/visit/domain/models/trip_record.dart';
import 'package:context_app/features/visit/domain/models/visit_photo.dart';
import 'package:context_app/features/visit/presentation/widgets/record_widgets.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

/// 長圖照這個寬度排版，輸出時再放大。
const double posterWidth = 390;

/// 長圖裡的一張。旅程很長時會分成好幾張，字才不會縮到看不見。
class PosterPage {
  const PosterPage({required this.stops, required this.isFirst});

  final List<RecordStop> stops;
  final bool isFirst;
}

const int _stopsPerPage = 8;

List<PosterPage> posterPages(TripRecord record) => [
  for (var i = 0; i < record.stops.length; i += _stopsPerPage)
    PosterPage(
      stops: record.stops.skip(i).take(_stopsPerPage).toList(),
      isFirst: i == 0,
    ),
];

/// 每個地點最多放三張。
List<VisitPhoto> posterPhotos(RecordStop stop) => switch (stop) {
  VisitStop(:final visit) => visit.keptPhotos.take(3).toList(),
  StoryStop() => const [],
};

/// 圖片一律用淺色：傳到別的地方時，底色不該跟著使用者的手機設定變。
const LorescapeTokens _tokens = LorescapeTokens.light;

class TripPoster extends StatelessWidget {
  const TripPoster({
    super.key,
    required this.record,
    required this.page,
    required this.images,
    required this.hasNotes,
  });

  final TripRecord record;
  final PosterPage page;
  final Map<String, ImageProvider> images;
  final bool hasNotes;

  @override
  Widget build(BuildContext context) => _Paper(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (page.isFirst)
          SizedBox(
            height: 372,
            child: _Cover(record: record, images: images),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final stop in page.stops)
                _Stop(stop: stop, images: images, hasNotes: hasNotes),
              Text(
                'visit.shared_with'.tr(),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: _tokens.ink3),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// 只有封面：直式 4:5，貼到社群剛好。
class CoverPoster extends StatelessWidget {
  const CoverPoster({super.key, required this.record, required this.images});

  final TripRecord record;
  final Map<String, ImageProvider> images;

  @override
  Widget build(BuildContext context) => _Paper(
    child: AspectRatio(
      aspectRatio: 4 / 5,
      child: _Cover(record: record, images: images, hasBrand: true),
    ),
  );
}

class _Paper extends StatelessWidget {
  const _Paper({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: _tokens.paper,
    child: SizedBox(width: posterWidth, child: child),
  );
}

class _Cover extends StatelessWidget {
  const _Cover({
    required this.record,
    required this.images,
    this.hasBrand = false,
  });

  final TripRecord record;
  final Map<String, ImageProvider> images;
  final bool hasBrand;

  @override
  Widget build(BuildContext context) {
    final image = images[record.cover?.id];
    return Stack(
      fit: StackFit.expand,
      children: [
        if (image != null)
          Image(image: image, fit: BoxFit.cover)
        else
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [_tokens.inkBg3, _tokens.clay],
              ),
            ),
          ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x000A0A1C), Color(0xD90A0A1C)],
              stops: [0.4, 1],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tripLabel(record),
                style: const TextStyle(
                  fontSize: 36,
                  height: 1.3,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      dateRangeLabel(record),
                      style: numeralStyle(fontSize: 17, color: Colors.white),
                    ),
                  ),
                  if (hasBrand)
                    Text(
                      'app.name'.tr(),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Stop extends StatelessWidget {
  const _Stop({
    required this.stop,
    required this.images,
    required this.hasNotes,
  });

  final RecordStop stop;
  final Map<String, ImageProvider> images;
  final bool hasNotes;

  @override
  Widget build(BuildContext context) {
    final photos = [for (final photo in posterPhotos(stop)) ?images[photo.id]];
    final note = switch (stop) {
      VisitStop(:final visit) => visit.note,
      StoryStop() => '',
    };
    final time = stop.time;
    return Padding(
      padding: const EdgeInsets.only(bottom: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Text(
                  placeLabel(stop.name),
                  style: TextStyle(
                    fontSize: 21,
                    height: 1.4,
                    fontWeight: FontWeight.w700,
                    color: _tokens.ink,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '${time.month}/${time.day}',
                style: numeralStyle(fontSize: 15, color: _tokens.ink2),
              ),
            ],
          ),
          if (hasNotes && note.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              note,
              style: TextStyle(fontSize: 16, height: 1.7, color: _tokens.ink),
            ),
          ],
          if (photos.isNotEmpty) ...[
            const SizedBox(height: 10),
            _photo(photos.first, 230),
            if (photos.length > 1) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  for (final (index, photo) in photos.skip(1).indexed) ...[
                    if (index > 0) const SizedBox(width: 6),
                    Expanded(child: _photo(photo, 130)),
                  ],
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }

  static Widget _photo(ImageProvider image, double height) => ClipRRect(
    borderRadius: BorderRadius.circular(_tokens.rImg),
    child: Image(
      image: image,
      height: height,
      width: double.infinity,
      fit: BoxFit.cover,
    ),
  );
}
