import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' show ImageDescriptor, ImmutableBuffer;

import 'package:context_app/features/visit/domain/models/visit_photo.dart';
import 'package:context_app/features/visit/domain/services/visit_photo_store.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:logging/logging.dart';
import 'package:path_provider/path_provider.dart';

/// 照片存在 App 自己的文件目錄，檔名就是照片 id。
class FileVisitPhotoStore implements VisitPhotoStore {
  FileVisitPhotoStore({required this.remote, this.root});

  static final _log = Logger('FileVisitPhotoStore');

  /// 備份版的短邊（4:3 的照片就是 2048×1536）與畫質，手機上放大看仍清楚。
  static const int _backupShortEdge = 1536;
  static const int _backupQuality = 80;

  /// 不能連到備份（沒登入）時回 null。
  final VisitPhotoRemote? Function() remote;

  /// 測試用；null 時用 App 的文件目錄。
  final Directory? root;

  final Map<String, Future<File?>> _downloads = {};

  Future<Directory> _directory() async {
    final base = root ?? await getApplicationDocumentsDirectory();
    return Directory('${base.path}/visit_photos').create(recursive: true);
  }

  Future<File> _file(String photoId) async =>
      File('${(await _directory()).path}/$photoId.jpg');

  @override
  Future<void> import(String photoId, String sourcePath) async {
    final source = File(sourcePath);
    await source.copy((await _file(photoId)).path);
    try {
      await source.delete();
    } on FileSystemException {
      // 相機暫存檔刪不掉沒關係，系統自己會清。
    }
  }

  @override
  Future<File?> localFile(String photoId) async {
    final file = await _file(photoId);
    return await file.exists() ? file : null;
  }

  @override
  Future<File?> fileFor(VisitPhoto photo) async {
    final local = await localFile(photo.id);
    if (local != null) return local;
    final remotePath = photo.remotePath;
    final remote = this.remote();
    if (remotePath == null || remote == null) return null;
    return _downloads[photo.id] ??= _download(
      remote,
      photo.id,
      remotePath,
    ).whenComplete(() => _downloads.remove(photo.id));
  }

  Future<File?> _download(
    VisitPhotoRemote remote,
    String photoId,
    String remotePath,
  ) async {
    try {
      final bytes = await remote.download(remotePath);
      final file = await _file(photoId);
      // 先寫暫存再改名：寫到一半被中斷，不會留下一張壞掉的照片。
      final part = File('${file.path}.part');
      await part.writeAsBytes(bytes, flush: true);
      return part.rename(file.path);
    } catch (e, stack) {
      _log.warning('Failed to download photo $photoId', e, stack);
      return null;
    }
  }

  @override
  Future<Uint8List?> compressed(String photoId) async {
    final file = await localFile(photoId);
    if (file == null) return null;
    // 外掛的 minWidth / minHeight 是「縮到兩邊都不小於」，所以給的是短邊。
    // EXIF 預設不保留，照片裡的座標不會跟著上傳。
    return FlutterImageCompress.compressWithFile(
      file.path,
      minWidth: _backupShortEdge,
      minHeight: _backupShortEdge,
      quality: _backupQuality,
      inSampleSize: await _sampleSize(file.path),
    );
  }

  /// Android 解碼時先縮小的倍數（2 的次方），縮完短邊仍不小於備份的尺寸。
  /// 五千萬畫素的照片整張攤開要兩百 MB，直接解碼會讓 App 記憶體不足。
  Future<int> _sampleSize(String path) async {
    final buffer = await ImmutableBuffer.fromFilePath(path);
    final descriptor = await ImageDescriptor.encoded(buffer);
    final shortEdge = min(descriptor.width, descriptor.height);
    descriptor.dispose();
    buffer.dispose();
    var size = 1;
    while (shortEdge ~/ (size * 2) >= _backupShortEdge) {
      size *= 2;
    }
    return size;
  }

  @override
  Future<void> delete(String photoId) async {
    final file = await localFile(photoId);
    if (file != null) await file.delete();
  }

  @override
  Future<void> deleteAll() async {
    await (await _directory()).delete(recursive: true);
  }
}
