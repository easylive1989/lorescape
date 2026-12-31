import 'package:equatable/equatable.dart';

/// 一張照片。檔案本身由 `VisitPhotoStore` 依 [id] 存放，這裡只記狀態。
///
/// 不記本機路徑：iOS 每次更新 App，沙盒的絕對路徑都會變。
class VisitPhoto extends Equatable {
  const VisitPhoto({
    required this.id,
    required this.takenAt,
    this.kept = true,
    this.remotePath,
  });

  final String id;
  final DateTime takenAt;

  /// 要不要留在紀錄裡。沒留下的照片仍在手機上，隨時可以點回來。
  final bool kept;

  /// 壓縮版在 Supabase Storage 的路徑；還沒備份時為 null。
  final String? remotePath;

  VisitPhoto withKept(bool kept) =>
      VisitPhoto(id: id, takenAt: takenAt, kept: kept, remotePath: remotePath);

  VisitPhoto withRemotePath(String? remotePath) =>
      VisitPhoto(id: id, takenAt: takenAt, kept: kept, remotePath: remotePath);

  Map<String, dynamic> toJson() => {
    'id': id,
    'taken_at': takenAt.toUtc().toIso8601String(),
    'kept': kept,
    'remote_path': remotePath,
  };

  factory VisitPhoto.fromJson(Map<String, dynamic> json) => VisitPhoto(
    id: json['id'] as String,
    takenAt: DateTime.parse(json['taken_at'] as String).toLocal(),
    kept: json['kept'] as bool? ?? true,
    remotePath: json['remote_path'] as String?,
  );

  @override
  List<Object?> get props => [id, takenAt, kept, remotePath];
}
