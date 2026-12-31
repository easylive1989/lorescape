import 'package:equatable/equatable.dart';

/// 使用者建立的旅程（Trip）。
///
/// [description] 目前沒有畫面會用到，保留在 model 中以減少後續資料遷移成本。
class Trip extends Equatable {
  final String id;
  final String name;
  final DateTime? startDate;
  final DateTime? endDate;

  /// 封面照片的 id；沒選過時為 null，由畫面自己挑一張。
  final String? coverPhotoId;
  final String? description;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Trip({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
    this.startDate,
    this.endDate,
    this.coverPhotoId,
    this.description,
  });

  Trip copyWith({
    String? name,
    DateTime? startDate,
    DateTime? endDate,
    String? coverPhotoId,
    String? description,
  }) {
    return Trip(
      id: id,
      name: name ?? this.name,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      coverPhotoId: coverPhotoId ?? this.coverPhotoId,
      description: description ?? this.description,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'start_date': startDate?.toIso8601String(),
    'end_date': endDate?.toIso8601String(),
    // 鍵名與資料庫欄位一致，存的是照片 id。
    'cover_image_url': coverPhotoId,
    'description': description,
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt.toIso8601String(),
  };

  factory Trip.fromJson(Map<String, dynamic> json) {
    DateTime? parseDate(Object? v) =>
        v is String && v.isNotEmpty ? DateTime.parse(v) : null;

    final createdAt = DateTime.parse(json['created_at'] as String);
    final updatedAtRaw = json['updated_at'] as String?;
    final updatedAt = updatedAtRaw != null
        ? DateTime.parse(updatedAtRaw)
        : createdAt;

    return Trip(
      id: json['id'] as String,
      name: json['name'] as String,
      startDate: parseDate(json['start_date']),
      endDate: parseDate(json['end_date']),
      coverPhotoId: json['cover_image_url'] as String?,
      description: json['description'] as String?,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  @override
  List<Object?> get props => [
    id,
    name,
    startDate,
    endDate,
    coverPhotoId,
    description,
    createdAt,
    updatedAt,
  ];
}
