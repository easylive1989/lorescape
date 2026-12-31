import 'dart:math';

import 'package:context_app/app/config/lorescape_tokens.dart';
import 'package:context_app/features/journey/domain/globe/world_outline.dart';
import 'package:context_app/features/journey/providers.dart';
import 'package:context_app/features/visit/domain/models/trip_record.dart';
import 'package:context_app/features/visit/presentation/widgets/record_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 走過的地方：每趟旅程一個照片圓點，範圍自動框到剛好看得完。
class FootprintMap extends ConsumerWidget {
  const FootprintMap({super.key, required this.trips, required this.onOpen});

  /// 新的在前；位置太近放不下時，新的先放照片，舊的只留一個點。
  final List<TripRecord> trips;
  final ValueChanged<TripRecord> onOpen;

  /// 上面留給返回鍵，下面留給內容區的圓角。
  static const EdgeInsets _padding = EdgeInsets.fromLTRB(44, 130, 44, 70);
  static const double _photo = 52;
  static const double _pinWidth = 84;
  static const double _pinHeight = _photo + 2 + _dot + 20;
  static const double _dot = 10;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final outline = ref.watch(worldOutlineProvider).valueOrNull;
    final located = [
      for (final record in trips)
        if (record.stops.map((stop) => stop.coordinates).nonNulls.firstOrNull
            case final coordinates?)
          (record: record, coordinates: coordinates),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final view = _MapView.fit(constraints.biggest, _padding, [
          for (final trip in located) trip.coordinates,
        ]);
        final photoPins = <Offset>[];
        final pins = <Widget>[];
        for (final (:record, :coordinates) in located) {
          final point = view.project(coordinates.$1, coordinates.$2);
          final isFree = photoPins.every(
            (other) =>
                (other.dx - point.dx).abs() > _pinWidth - 12 ||
                (other.dy - point.dy).abs() > _pinHeight,
          );
          if (isFree) photoPins.add(point);
          pins.add(
            Positioned(
              left: point.dx - _pinWidth / 2,
              // 照片在點的上方，點落在實際的位置。
              top: isFree
                  ? point.dy - _photo - 2 - _dot / 2
                  : point.dy - _dot / 2,
              width: _pinWidth,
              child: isFree
                  ? _PhotoPin(record: record, onTap: () => onOpen(record))
                  : const Center(child: _Dot()),
            ),
          );
        }
        return ColoredBox(
          color: tokens.paperSunk,
          child: Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              if (outline != null)
                Positioned.fill(
                  child: ExcludeSemantics(
                    child: CustomPaint(
                      painter: _LandPainter(
                        outline: outline,
                        view: view,
                        land: tokens.paperRaised,
                        shore: tokens.line,
                      ),
                    ),
                  ),
                ),
              ...pins.reversed,
            ],
          ),
        );
      },
    );
  }
}

/// 經緯度到畫面的換算：等距圓柱投影，縮放與位移依釘點決定。
class _MapView {
  const _MapView({
    required this.scale,
    required this.center,
    required this.size,
    required this.focus,
  });

  /// 框住所有 [points]，但不會放大到只剩一小塊海岸線。
  factory _MapView.fit(
    Size size,
    EdgeInsets padding,
    List<(double, double)> points,
  ) {
    final area = padding.deflateSize(size);
    final focus = padding.deflateRect(Offset.zero & size).center;
    if (points.isEmpty) {
      return _MapView(
        scale: size.width / 360,
        center: const Offset(0, 15),
        size: size,
        focus: focus,
      );
    }
    final latitudes = [for (final point in points) point.$1];
    final longitudes = [for (final point in points) point.$2];
    final north = latitudes.reduce(max), south = latitudes.reduce(min);
    final east = longitudes.reduce(max), west = longitudes.reduce(min);
    return _MapView(
      scale: [
        area.width / max(east - west, _minSpan),
        area.height / max((north - south) * _stretch, 1),
      ].reduce(min),
      center: Offset((east + west) / 2, (north + south) / 2),
      size: size,
      focus: focus,
    );
  }

  /// 至少看得到這麼寬（經度），才認得出是哪裡。
  static const double _minSpan = 36;

  /// 緯度方向稍微拉長，中緯度的國家看起來才不會扁。
  static const double _stretch = 1.2;

  /// 一度經度等於幾個像素。
  final double scale;

  /// 畫面焦點對到的（經度, 緯度）。
  final Offset center;
  final Size size;
  final Offset focus;

  Offset project(double latitude, double longitude) => Offset(
    focus.dx + (longitude - center.dx) * scale,
    focus.dy - (latitude - center.dy) * scale * _stretch,
  );

  @override
  bool operator ==(Object other) =>
      other is _MapView &&
      other.scale == scale &&
      other.center == center &&
      other.size == size;

  @override
  int get hashCode => Object.hash(scale, center, size);
}

class _LandPainter extends CustomPainter {
  const _LandPainter({
    required this.outline,
    required this.view,
    required this.land,
    required this.shore,
  });

  final WorldOutline outline;
  final _MapView view;
  final Color land;
  final Color shore;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    for (final ring in outline.rings) {
      for (final (index, point) in ring.indexed) {
        final offset = view.project(point.latitude, point.longitude);
        index == 0
            ? path.moveTo(offset.dx, offset.dy)
            : path.lineTo(offset.dx, offset.dy);
      }
      path.close();
    }
    canvas
      ..clipRect(Offset.zero & size)
      ..drawPath(path, Paint()..color = land)
      ..drawPath(
        path,
        Paint()
          ..color = shore
          ..style = PaintingStyle.stroke,
      );
  }

  @override
  bool shouldRepaint(_LandPainter oldDelegate) =>
      oldDelegate.view != view ||
      oldDelegate.outline != outline ||
      oldDelegate.land != land;
}

class _Dot extends StatelessWidget {
  const _Dot();

  @override
  Widget build(BuildContext context) => Container(
    width: FootprintMap._dot,
    height: FootprintMap._dot,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: context.tokens.clay,
    ),
  );
}

class _PhotoPin extends StatelessWidget {
  const _PhotoPin({required this.record, required this.onTap});

  final TripRecord record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: FootprintMap._photo,
              height: FootprintMap._photo,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: tokens.paper,
              ),
              child: ClipOval(child: TripCover(record: record)),
            ),
            const SizedBox(height: 2),
            const _Dot(),
            Text(
              tripLabel(record),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                fontSize: 14,
                height: 1.4,
                fontWeight: FontWeight.w700,
                color: tokens.ink,
                shadows: [Shadow(color: tokens.paperSunk, blurRadius: 4)],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
