import 'package:context_app/features/explore/domain/models/place.dart';
import 'package:context_app/features/explore/domain/models/place_category.dart';
import 'package:context_app/features/explore/domain/models/place_location.dart';
import 'package:context_app/features/visit/domain/models/visit_photo.dart';
import 'package:equatable/equatable.dart';

/// 旅途中記下的一個地點：什麼時候到、拍了哪些照片、寫了什麼。
class Visit extends Equatable {
  const Visit({
    required this.id,
    required this.name,
    required this.visitedAt,
    required this.updatedAt,
    this.tripId,
    this.placeId,
    this.address = '',
    this.location,
    this.note = '',
    this.photos = const [],
    this.photosReviewed = false,
  });

  final String id;
  final String? tripId;

  /// 對得到的景點（Wikipedia 來源）id。使用者自己取名、或附近沒有景點時為
  /// null——那種地點沒有可靠來源，也就不提供故事。
  final String? placeId;

  /// 地點名稱。還沒定位到、也還沒取名時是空字串，由畫面顯示後備文字。
  final String name;
  final String address;

  /// 拿不到定位時為 null。
  final PlaceLocation? location;
  final DateTime visitedAt;
  final DateTime updatedAt;
  final String note;
  final List<VisitPhoto> photos;

  /// 使用者是否已經看過、確認過自動挑選的結果。
  final bool photosReviewed;

  List<VisitPhoto> get keptPhotos =>
      photos.where((photo) => photo.kept).toList();

  /// 有照片，而使用者還沒看過挑選的結果：旅程結束後要整理的就是這些。
  bool get needsPhotoReview => !photosReviewed && photos.isNotEmpty;

  /// 故事頁需要的 [Place]；沒有可靠來源時為 null。
  Place? toPlace() {
    final placeId = this.placeId;
    final location = this.location;
    if (placeId == null || location == null) return null;
    return Place(
      id: placeId,
      name: name,
      address: address,
      location: location,
      tags: const [],
      photos: const [],
      category: PlaceCategory.modernUrban,
    );
  }

  /// 換成另一個地點。名稱、來源、座標必須一起換，所以不放進 [copyWith]。
  Visit withPlace({
    required String name,
    String? placeId,
    String address = '',
    PlaceLocation? location,
  }) => Visit(
    id: id,
    tripId: tripId,
    placeId: placeId,
    name: name,
    address: address,
    location: location,
    visitedAt: visitedAt,
    updatedAt: DateTime.now(),
    note: note,
    photos: photos,
    photosReviewed: photosReviewed,
  );

  /// 移到另一趟旅程；`null` 代表不屬於任何旅程。
  Visit withTripId(String? tripId) => _copy(tripId: tripId);

  /// 補上還沒有的座標。
  Visit withLocation(PlaceLocation location) => withPlace(
    name: name,
    placeId: placeId,
    address: address,
    location: location,
  );

  /// 記下一張照片備份到哪裡。
  ///
  /// 這不是使用者的修改，修改時間只往後推到剛好夠同步出去：推到現在的話，會
  /// 蓋掉使用者稍早在另一台手機離線寫的心得。
  Visit withRemotePath(String photoId, String path) => _copy(
    tripId: tripId,
    updatedAt: updatedAt.add(const Duration(milliseconds: 1)),
    photos: [
      for (final photo in photos)
        photo.id == photoId ? photo.withRemotePath(path) : photo,
    ],
  );

  Visit copyWith({
    String? note,
    List<VisitPhoto>? photos,
    bool? photosReviewed,
    DateTime? visitedAt,
  }) => _copy(
    tripId: tripId,
    visitedAt: visitedAt,
    note: note,
    photos: photos,
    photosReviewed: photosReviewed,
  );

  Visit _copy({
    required String? tripId,
    String? note,
    List<VisitPhoto>? photos,
    bool? photosReviewed,
    DateTime? updatedAt,
    DateTime? visitedAt,
  }) => Visit(
    id: id,
    tripId: tripId,
    placeId: placeId,
    name: name,
    address: address,
    location: location,
    visitedAt: visitedAt ?? this.visitedAt,
    updatedAt: updatedAt ?? DateTime.now(),
    note: note ?? this.note,
    photos: photos ?? this.photos,
    photosReviewed: photosReviewed ?? this.photosReviewed,
  );

  /// 本機儲存與遠端資料列共用同一種格式。時間一律轉成 UTC：不帶時區的字串
  /// 進 timestamptz 會被當成 UTC，讀回來就整個偏掉。
  Map<String, dynamic> toJson() => {
    'id': id,
    'trip_id': tripId,
    'place_id': placeId,
    'place_name': name,
    'place_address': address,
    'latitude': location?.latitude,
    'longitude': location?.longitude,
    'visited_at': visitedAt.toUtc().toIso8601String(),
    'updated_at': updatedAt.toUtc().toIso8601String(),
    'note': note,
    'photos': [for (final photo in photos) photo.toJson()],
    'photos_reviewed': photosReviewed,
  };

  factory Visit.fromJson(Map<String, dynamic> json) {
    final latitude = (json['latitude'] as num?)?.toDouble();
    final longitude = (json['longitude'] as num?)?.toDouble();
    return Visit(
      id: json['id'] as String,
      tripId: json['trip_id'] as String?,
      placeId: json['place_id'] as String?,
      name: json['place_name'] as String? ?? '',
      address: json['place_address'] as String? ?? '',
      location: latitude != null && longitude != null
          ? PlaceLocation(latitude: latitude, longitude: longitude)
          : null,
      visitedAt: DateTime.parse(json['visited_at'] as String).toLocal(),
      updatedAt: DateTime.parse(json['updated_at'] as String).toLocal(),
      note: json['note'] as String? ?? '',
      photos: [
        for (final photo in json['photos'] as List? ?? const [])
          VisitPhoto.fromJson((photo as Map).cast<String, dynamic>()),
      ],
      photosReviewed: json['photos_reviewed'] as bool? ?? false,
    );
  }

  @override
  List<Object?> get props => [
    id,
    tripId,
    placeId,
    name,
    address,
    location,
    visitedAt,
    updatedAt,
    note,
    photos,
    photosReviewed,
  ];
}
