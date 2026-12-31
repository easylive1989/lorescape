import 'dart:io';
import 'dart:typed_data';

import 'package:context_app/features/visit/domain/models/visit_photo.dart';

/// 照片檔案在這台手機上的存放處。
abstract class VisitPhotoStore {
  /// 把相機剛拍好的檔案收進來。
  Future<void> import(String photoId, String sourcePath);

  /// 取得可以顯示的檔案。這台手機沒有、但有備份時會下載回來；都沒有則
  /// 回 null。
  Future<File?> fileFor(VisitPhoto photo);

  /// 只看這台手機上有沒有，不會去下載。
  Future<File?> localFile(String photoId);

  /// 上傳用的壓縮版。這台手機沒有原檔時回 null。
  Future<Uint8List?> compressed(String photoId);

  Future<void> delete(String photoId);

  Future<void> deleteAll();
}

/// 照片的雲端備份。
abstract class VisitPhotoRemote {
  /// 上傳並回傳之後用來下載的路徑。
  Future<String> upload(String photoId, Uint8List jpeg);

  Future<Uint8List> download(String remotePath);

  Future<void> delete(List<String> remotePaths);
}
