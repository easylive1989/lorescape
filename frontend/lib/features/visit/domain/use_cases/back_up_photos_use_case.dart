import 'dart:typed_data';

import 'package:context_app/features/visit/domain/repositories/visit_repository.dart';
import 'package:context_app/features/visit/domain/services/visit_photo_store.dart';
import 'package:context_app/features/visit/domain/use_cases/visit_recorder.dart';
import 'package:logging/logging.dart';

/// 把留下的照片壓縮後備份。
///
/// 備份過的照片後來被拿掉時，雲端那份留著，刪除整筆紀錄時才一起刪：使用者
/// 可能又把它點回來，而另一台手機上也許只剩雲端這份。
///
/// 傳不上去的先跳過，連續失敗幾張就當作沒有網路停下來，下次有動作或回到 App
/// 時再接著做——該備份哪些完全由紀
/// 錄推得出來，不必另外記進度。
class BackUpPhotosUseCase {
  BackUpPhotosUseCase({
    required this.visits,
    required this.recorder,
    required this.store,
    required this.remote,
  });

  static final _log = Logger('BackUpPhotosUseCase');
  static const int _maxFailures = 3;

  final VisitRepository visits;
  final VisitRecorder recorder;
  final VisitPhotoStore store;

  /// 現在不能備份（沒登入、或剛拍的還沒挑）時回 null。
  final VisitPhotoRemote? Function() remote;

  Future<void>? _running;
  bool _again = false;

  /// 已經在跑時不會疊第二份，但會在結束後再掃一次。
  Future<void> call() {
    final running = _running;
    if (running != null) {
      _again = true;
      return running;
    }
    return _running = _run().whenComplete(() => _running = null);
  }

  Future<void> _run() async {
    do {
      _again = false;
      var failures = 0;
      final remote = this.remote();
      if (remote == null) return;
      try {
        for (final visit in await visits.getAll()) {
          for (final photo in visit.photos) {
            // 換了帳號或又開始拍照就停；之後會再叫一次。
            if (!identical(this.remote(), remote)) return;
            if (!photo.kept || photo.remotePath != null) continue;
            final jpeg = await _compress(photo.id);
            if (jpeg == null) continue;
            final String path;
            try {
              path = await remote.upload(photo.id, jpeg);
            } catch (e, stack) {
              _log.warning('Could not upload photo ${photo.id}', e, stack);
              if (++failures >= _maxFailures) return;
              continue;
            }
            failures = 0;
            await _setRemotePath(visit.id, photo.id, path);
          }
        }
      } catch (e, stack) {
        _log.warning('Photo backup stopped', e, stack);
        return;
      }
    } while (_again);
  }

  /// 壓不了的照片（檔案壞掉）跳過，不能讓它擋住後面所有的照片。
  Future<Uint8List?> _compress(String photoId) async {
    try {
      return await store.compressed(photoId);
    } catch (e, stack) {
      _log.warning('Could not compress photo $photoId', e, stack);
      return null;
    }
  }

  Future<void> _setRemotePath(String visitId, String photoId, String path) =>
      recorder.edit(visitId, (visit) => visit.withRemotePath(photoId, path));
}
