import 'package:context_app/features/sync/domain/services/sync_engine.dart';
import 'package:context_app/features/sync/domain/services/sync_session.dart';
import 'package:context_app/features/sync/domain/services/upload_queue.dart';
import 'package:context_app/features/trip/domain/models/trip.dart';
import 'package:context_app/features/trip/domain/repositories/trip_repository.dart';

/// 本機存完就算完成，上傳在背景做（見 [UploadQueue]）。記第一個地點時會順便
/// 開一趟旅程，那時不能等網路。
class SyncingTripRepository implements TripRepository {
  SyncingTripRepository({
    required this.local,
    required this.engine,
    required SyncSession Function() session,
  }) : _uploads = UploadQueue(session);

  final TripRepository local;
  final SyncEngine<Trip> engine;
  final UploadQueue _uploads;

  @override
  Future<List<Trip>> getAll() => local.getAll();

  @override
  Future<Trip?> getById(String id) => local.getById(id);

  @override
  Future<void> save(Trip trip) async {
    await local.save(trip);
    _uploads.add(() => engine.push(trip));
  }

  @override
  Future<void> delete(String id) async {
    await local.delete(id);
    _uploads.add(() => engine.deleteRemote(id));
  }
}
