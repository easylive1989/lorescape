import 'dart:io';
import 'dart:typed_data';

import 'package:context_app/features/visit/domain/models/visit_photo.dart';
import 'package:context_app/features/visit/domain/services/photo_picker.dart';
import 'package:context_app/features/visit/domain/services/visit_photo_store.dart';

/// 只記得有哪些照片，不碰檔案系統。
class FakeVisitPhotoStore implements VisitPhotoStore {
  FakeVisitPhotoStore([Iterable<String> ids = const []]) : ids = {...ids};

  final Set<String> ids;

  /// 壓縮時會拋錯的照片。
  final Set<String> broken = {};

  /// 照片 id 對應的檔案；沒設定的都沒有檔案可顯示。
  final Map<String, File> files = {};

  @override
  Future<void> import(String photoId, String sourcePath) async =>
      ids.add(photoId);

  @override
  Future<File?> fileFor(VisitPhoto photo) async => files[photo.id];

  @override
  Future<File?> localFile(String photoId) async =>
      ids.contains(photoId) ? files[photoId] ?? File('/fake/$photoId') : null;

  @override
  Future<Uint8List?> compressed(String photoId) async {
    if (broken.contains(photoId)) throw StateError('broken photo');
    return ids.contains(photoId) ? Uint8List.fromList([1]) : null;
  }

  @override
  Future<void> delete(String photoId) async => ids.remove(photoId);

  @override
  Future<void> deleteAll() async => ids.clear();
}

class FakeVisitPhotoRemote implements VisitPhotoRemote {
  final Set<String> paths = {};
  Object? uploadError;

  /// 上傳一定失敗的照片。
  final Set<String> refused = {};

  /// 每次上傳成功後呼叫。
  void Function()? onUpload;

  @override
  Future<String> upload(String photoId, Uint8List jpeg) async {
    if (uploadError case final error?) throw error;
    if (refused.contains(photoId)) throw StateError('refused');
    final path = 'user/$photoId.jpg';
    paths.add(path);
    onUpload?.call();
    return path;
  }

  @override
  Future<Uint8List> download(String remotePath) async =>
      Uint8List.fromList([1]);

  @override
  Future<void> delete(List<String> remotePaths) async =>
      paths.removeAll(remotePaths);
}

/// 依拍攝順序回傳預先排好的畫質。
class FakePhotoAnalyzer implements PhotoAnalyzer {
  FakePhotoAnalyzer([this.qualities = const []]);

  final List<PhotoQuality> qualities;
  int _next = 0;

  @override
  Future<PhotoQuality?> analyze(String photoId) async =>
      _next < qualities.length ? qualities[_next++] : null;
}
