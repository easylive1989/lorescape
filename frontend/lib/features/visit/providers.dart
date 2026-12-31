import 'dart:async';
import 'dart:io';

import 'package:context_app/features/journey/providers.dart';
import 'package:context_app/features/sync/providers.dart';
import 'package:context_app/features/trip/providers.dart';
import 'package:context_app/features/visit/data/device_camera_session.dart';
import 'package:context_app/features/visit/data/file_visit_photo_store.dart';
import 'package:context_app/features/visit/data/supabase_visit_photo_remote.dart';
import 'package:context_app/features/visit/data/ui_photo_analyzer.dart';
import 'package:context_app/features/visit/domain/models/trip_record.dart';
import 'package:context_app/features/visit/domain/models/visit.dart';
import 'package:context_app/features/visit/domain/models/visit_photo.dart';
import 'package:context_app/features/visit/domain/repositories/visit_repository.dart';
import 'package:context_app/features/visit/domain/services/camera_session.dart';
import 'package:context_app/features/visit/domain/services/photo_picker.dart';
import 'package:context_app/features/visit/domain/services/visit_photo_store.dart';
import 'package:context_app/features/visit/domain/use_cases/back_up_photos_use_case.dart';
import 'package:context_app/features/visit/domain/use_cases/visit_recorder.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

final visitRepositoryProvider = Provider<VisitRepository>(
  (ref) => ref.watch(syncingVisitRepositoryProvider),
);

/// 照片備份的遠端。沒登入正式帳號時為 null：照片只留在手機上，跟紀錄本身
/// 的同步規則一致（見 `syncSessionProvider`）。
final visitPhotoRemoteProvider = Provider<VisitPhotoRemote?>((ref) {
  final session = ref.watch(syncSessionProvider);
  if (!session.isActive) return null;
  return SupabaseVisitPhotoRemote(
    ref.watch(supabaseClientProvider),
    userId: session.userId!,
  );
});

final visitPhotoStoreProvider = Provider<VisitPhotoStore>(
  (ref) =>
      FileVisitPhotoStore(remote: () => ref.read(visitPhotoRemoteProvider)),
);

final photoAnalyzerProvider = Provider<PhotoAnalyzer>(
  (ref) => UiPhotoAnalyzer(ref.watch(visitPhotoStoreProvider)),
);

/// 每次進相機頁開一個新的 session，由相機頁負責關閉。
final cameraSessionFactoryProvider = Provider<CameraSession Function()>(
  (ref) => DeviceCameraSession.new,
);

/// 每寫入一次紀錄就加一；紀錄清單與照片備份靠它知道該重新來過。
///
/// 不讓 recorder 直接去叫備份：備份本身要用 recorder 寫回路徑，會繞成一圈。
final visitChangesProvider = StateProvider<int>((ref) => 0);

final visitRecorderProvider = Provider<VisitRecorder>(
  (ref) => VisitRecorder(
    visits: ref.watch(visitRepositoryProvider),
    trips: ref.watch(tripRepositoryProvider),
    photos: ref.watch(visitPhotoStoreProvider),
    queue: ref.watch(visitWriteQueueProvider),
    storyTimes: (tripId) async => [
      for (final entry in await ref.read(journeyRepositoryProvider).getAll())
        if (entry.tripId == tripId) entry.createdAt,
    ],
    photoRemote: () => ref.read(visitPhotoRemoteProvider),
    currentTrip: () async {
      final current = ref.read(currentTripIdProvider.notifier);
      await current.loaded;
      final id = ref.read(currentTripIdProvider);
      return id == null ? null : (id: id, since: current.since);
    },
    setCurrentTripId: (id) =>
        ref.read(currentTripIdProvider.notifier).setCurrentTripId(id),
    newId: () => const Uuid().v4(),
    onChanged: () {
      ref.read(visitChangesProvider.notifier).state++;
      ref.invalidate(tripsProvider);
      ref.invalidate(tripByIdProvider);
    },
  ),
);

/// 刪除旅程。裡面的紀錄與故事都留著，只是不再屬於任何旅程。
final deleteTripProvider = Provider<Future<void> Function(String tripId)>(
  (ref) => (tripId) async {
    final journeys = ref.read(journeyRepositoryProvider);
    for (final entry in await journeys.getAll()) {
      if (entry.tripId == tripId) {
        await journeys.save(entry.copyWithTripId(null));
      }
    }
    await ref.read(visitRecorderProvider).detachFromTrip(tripId);
    await ref.read(tripRepositoryProvider).delete(tripId);
    if (ref.read(currentTripIdProvider) == tripId) {
      await ref.read(currentTripIdProvider.notifier).clear();
    }
    ref.invalidate(tripsProvider);
    ref.invalidate(tripByIdProvider);
    ref.invalidate(allJourneyItemsProvider);
    ref.invalidate(myJourneyProvider);
  },
);

/// 剛拍的照片還沒挑過。這段時間先不備份，不然馬上要被拿掉的也會上傳。
final photosAwaitingPickProvider = StateProvider<bool>((ref) => false);

final photoBackupProvider = Provider<BackUpPhotosUseCase>(
  (ref) => BackUpPhotosUseCase(
    visits: ref.watch(visitRepositoryProvider),
    recorder: ref.watch(visitRecorderProvider),
    store: ref.watch(visitPhotoStoreProvider),
    remote: () => ref.read(photosAwaitingPickProvider)
        ? null
        : ref.read(visitPhotoRemoteProvider),
  ),
);

/// 紀錄有變動、或同步完成後，備份還沒上傳的照片；同步完成時也重讀畫面上的
/// 資料。
/// watch 它只是為了讓它活著（與 `syncBootstrapProvider` 同一個慣例）。
final visitSyncBootstrapProvider = Provider<void>((ref) {
  ref.listen(visitChangesProvider, (_, _) {
    unawaited(ref.read(photoBackupProvider)());
  });
  ref.listen(photosAwaitingPickProvider, (_, waiting) {
    if (!waiting) unawaited(ref.read(photoBackupProvider)());
  });
  ref.listen(syncStatusProvider, (_, status) {
    if (status == null) return;
    ref.invalidate(visitsProvider);
    ref.invalidate(tripsProvider);
    ref.invalidate(allJourneyItemsProvider);
    ref.invalidate(myJourneyProvider);
    unawaited(ref.read(photoBackupProvider)());
  });
});

/// 所有紀錄，新的在前。
final visitsProvider = FutureProvider.autoDispose<List<Visit>>((ref) {
  ref.watch(visitChangesProvider);
  return ref.watch(visitRepositoryProvider).getAll();
});

/// 每趟旅程連同裡面的紀錄與聽過的故事，最近有動靜的在前。
final tripRecordsProvider = FutureProvider.autoDispose<List<TripRecord>>((
  ref,
) async {
  final trips = ref.watch(tripsProvider.future);
  final visits = ref.watch(visitsProvider.future);
  final stories = ref.watch(myJourneyProvider.future);
  final currentTripId = ref.watch(currentTripIdProvider);
  return buildTripRecords(
    trips: await trips,
    visits: await visits,
    stories: await stories,
    currentTripId: currentTripId,
    currentSince: ref.read(currentTripIdProvider.notifier).since,
    now: DateTime.now(),
  );
});

/// 照片檔案。留不留的變動不會重新載入；有了備份路徑才會再找一次。
final visitPhotoFileProvider = FutureProvider.autoDispose
    .family<File?, ({String id, String? remotePath})>(
      (ref, key) => ref
          .watch(visitPhotoStoreProvider)
          .fileFor(
            VisitPhoto(
              id: key.id,
              takenAt: DateTime.fromMillisecondsSinceEpoch(0),
              remotePath: key.remotePath,
            ),
          ),
    );
