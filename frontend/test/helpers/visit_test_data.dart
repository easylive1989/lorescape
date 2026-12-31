import 'package:context_app/features/explore/domain/models/place_location.dart';
import 'package:context_app/features/visit/domain/models/visit.dart';
import 'package:context_app/features/visit/domain/models/visit_photo.dart';

/// Builds a [Visit] with sensible defaults.
Visit buildVisit({
  String id = 'visit-1',
  String? tripId = 'trip-1',
  String? placeId,
  String name = 'Old Street',
  PlaceLocation? location,
  DateTime? visitedAt,
  String note = '',
  List<VisitPhoto> photos = const [],
  bool photosReviewed = false,
}) {
  final time = visitedAt ?? DateTime(2024, 1, 2, 10);
  return Visit(
    id: id,
    tripId: tripId,
    placeId: placeId,
    name: name,
    location: location,
    visitedAt: time,
    updatedAt: time,
    note: note,
    photos: photos,
    photosReviewed: photosReviewed,
  );
}

VisitPhoto buildPhoto(
  String id, {
  bool kept = true,
  DateTime? takenAt,
  String? remotePath,
}) => VisitPhoto(
  id: id,
  takenAt: takenAt ?? DateTime(2024, 1, 2, 10),
  kept: kept,
  remotePath: remotePath,
);
