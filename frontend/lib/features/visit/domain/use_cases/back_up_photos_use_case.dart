import 'package:context_app/features/visit/domain/models/visit_photo.dart';
import 'package:context_app/features/visit/domain/repositories/visit_repository.dart';
import 'package:context_app/features/visit/domain/services/visit_photo_store.dart';
import 'package:context_app/features/visit/domain/use_cases/visit_recorder.dart';
import 'package:logging/logging.dart';

/// 把留下的照片壓縮後備份，並把後來拿掉的從雲端移除。
///
/// 失敗就停在那一張，下次有動作或重開 App 時再接著做——該備份哪些完全由紀
/// 錄推得出來，不必另外記進度。
class BackUpPhotosUseCase {
  BackUpPhotosUseCase({
    required this.visits,
    required this.recorder,
    required this.store,
    required this.remote,
  });

  static final _log = Logger('BackUpPhotosUseCase');

  final VisitRepository visits;
  final VisitRecorder recorder;
  final VisitPhotoStore store;

  /// 不能備份（沒登入）時回 null。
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
      final remote = this.remote();
      if (remote == null) return;
      try {
        for (final visit in await visits.getAll()) {
          for (final photo in visit.photos) {
            await _sync(remote, visit.id, photo);
          }
        }
      } catch (e, stack) {
        _log.warning('Photo backup stopped', e, stack);
        return;
      }
    } while (_again);
  }

  Future<void> _sync(
    VisitPhotoRemote remote,
    String visitId,
    VisitPhoto photo,
  ) async {
    final remotePath = photo.remotePath;
    if (photo.kept && remotePath == null) {
      final jpeg = await store.compressed(photo.id);
      if (jpeg == null) return;
      final uploaded = await remote.upload(photo.id, jpeg);
      await _setRemotePath(visitId, photo.id, uploaded);
    } else if (!photo.kept && remotePath != null) {
      // 這台手機沒有檔案的話，雲端那份就是唯一的一份，不能刪。
      if (await store.localFile(photo.id) == null) return;
      await remote.delete([remotePath]);
      await _setRemotePath(visitId, photo.id, null);
    }
  }

  Future<void> _setRemotePath(
    String visitId,
    String photoId,
    String? remotePath,
  ) => recorder.edit(
    visitId,
    (visit) => visit.copyWith(
      photos: [
        for (final photo in visit.photos)
          photo.id == photoId ? photo.withRemotePath(remotePath) : photo,
      ],
    ),
  );
}
