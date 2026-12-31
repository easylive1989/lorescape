import 'dart:async';

import 'package:context_app/features/sync/domain/services/sync_engine.dart';
import 'package:context_app/features/sync/domain/services/sync_session.dart';
import 'package:context_app/features/visit/domain/models/visit.dart';
import 'package:context_app/features/visit/domain/repositories/visit_repository.dart';

/// 本機存完就算完成，上傳在背景做。
///
/// 與 trip / journey 的版本不同，這裡不等上傳：旅途中常常沒訊號，等網路逾
/// 時會讓快門跟著卡住。沒傳成功的下次 full sync 會補上。
class SyncingVisitRepository implements VisitRepository {
  SyncingVisitRepository({
    required this.local,
    required this.engine,
    required this.session,
  });

  final VisitRepository local;
  final SyncEngine<Visit> engine;
  final SyncSession Function() session;

  /// 同一條佇列依序送出，較舊的一份才不會後到而蓋掉新的。
  Future<void> _uploads = Future.value();

  @override
  Future<List<Visit>> getAll() => local.getAll();

  @override
  Future<Visit?> getById(String id) => local.getById(id);

  @override
  Future<void> save(Visit visit) async {
    await local.save(visit);
    _upload(() => engine.push(visit));
  }

  @override
  Future<void> delete(String id) async {
    await local.delete(id);
    _upload(() => engine.deleteRemote(id));
  }

  void _upload(Future<void> Function() action) {
    if (!session().isActive) return;
    // SyncEngine 自己吞掉並記錄錯誤，這條佇列不會因此斷掉。
    _uploads = _uploads.then((_) => action());
  }
}
