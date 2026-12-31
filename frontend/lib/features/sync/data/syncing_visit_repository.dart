import 'package:context_app/features/sync/domain/services/sync_engine.dart';
import 'package:context_app/features/sync/domain/services/sync_session.dart';
import 'package:context_app/features/sync/domain/services/upload_queue.dart';
import 'package:context_app/features/visit/domain/models/visit.dart';
import 'package:context_app/features/visit/domain/repositories/visit_repository.dart';

/// 本機存完就算完成，上傳在背景做（見 [UploadQueue]）。
class SyncingVisitRepository implements VisitRepository {
  SyncingVisitRepository({
    required this.local,
    required this.engine,
    required SyncSession Function() session,
  }) : _uploads = UploadQueue(session);

  final VisitRepository local;
  final SyncEngine<Visit> engine;
  final UploadQueue _uploads;

  @override
  Future<List<Visit>> getAll() => local.getAll();

  @override
  Future<Visit?> getById(String id) => local.getById(id);

  @override
  Future<void> save(Visit visit) async {
    await local.save(visit);
    _uploads.add(() => engine.push(visit));
  }

  @override
  Future<void> delete(String id) async {
    await local.delete(id);
    _uploads.add(() => engine.deleteRemote(id));
  }
}
