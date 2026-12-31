import 'dart:async';
import 'dart:io';

import 'package:context_app/features/journey/domain/models/journey_entry.dart';
import 'package:context_app/features/journey/providers.dart';
import 'package:context_app/features/settings/providers.dart';
import 'package:context_app/features/sync/providers.dart';
import 'package:context_app/features/trip/domain/models/trip.dart';
import 'package:context_app/features/trip/providers.dart';
import 'package:context_app/features/visit/data/device_camera_session.dart';
import 'package:context_app/features/visit/data/device_network_monitor.dart';
import 'package:context_app/features/visit/data/device_photo_gallery.dart';
import 'package:context_app/features/visit/data/file_visit_photo_store.dart';
import 'package:context_app/features/visit/data/notification_photo_reminder.dart';
import 'package:context_app/features/visit/data/supabase_visit_photo_remote.dart';
import 'package:context_app/features/visit/data/ui_photo_analyzer.dart';
import 'package:context_app/features/visit/domain/models/trip_record.dart';
import 'package:context_app/features/visit/domain/models/visit.dart';
import 'package:context_app/features/visit/domain/models/visit_photo.dart';
import 'package:context_app/features/visit/domain/repositories/visit_repository.dart';
import 'package:context_app/features/visit/domain/services/camera_session.dart';
import 'package:context_app/features/visit/domain/services/network_monitor.dart';
import 'package:context_app/features/visit/domain/services/photo_gallery.dart';
import 'package:context_app/features/visit/domain/services/photo_picker.dart';
import 'package:context_app/features/visit/domain/services/photo_reminder.dart';
import 'package:context_app/features/visit/domain/services/visit_photo_store.dart';
import 'package:context_app/features/visit/domain/use_cases/back_up_photos_use_case.dart';
import 'package:context_app/features/visit/domain/use_cases/cull_photos_use_case.dart';
import 'package:context_app/features/visit/domain/use_cases/import_photos_use_case.dart';
import 'package:context_app/features/visit/domain/use_cases/visit_recorder.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';
import 'package:uuid/uuid.dart';

final _log = Logger('visit');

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

final photoGalleryProvider = Provider<PhotoGallery>(
  (ref) => DevicePhotoGallery(),
);

final cullPhotosProvider = Provider<CullPhotosUseCase>(
  (ref) => CullPhotosUseCase(
    recorder: ref.watch(visitRecorderProvider),
    analyzer: ref.watch(photoAnalyzerProvider),
  ),
);

final importPhotosProvider = Provider<ImportPhotosUseCase>(
  (ref) => ImportPhotosUseCase(
    recorder: ref.watch(visitRecorderProvider),
    store: ref.watch(visitPhotoStoreProvider),
    cull: ref.watch(cullPhotosProvider),
    newId: () => const Uuid().v4(),
  ),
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

/// 存下新的或改過的旅程，並讓「現在這趟」跟著日期走：
///
/// - 結束日期改到今天以前，就是結束了；
/// - 開始了、還沒結束的（新開的、或把結束日期延後的）就接著記到這一趟。
final saveTripProvider = Provider<Future<void> Function(Trip trip)>(
  (ref) => (trip) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final trips = ref.read(tripRepositoryProvider);
    final isNew = await trips.getById(trip.id) == null;
    await trips.save(trip);
    final current = ref.read(currentTripIdProvider.notifier);
    await current.loaded;
    final isCurrent = ref.read(currentTripIdProvider) == trip.id;
    final start = trip.startDate;
    final end = trip.endDate;
    final isStarted = start == null || !start.isAfter(now);
    if (end != null && end.isBefore(today)) {
      if (isCurrent) await current.clear();
    } else if (isStarted && !isCurrent && (isNew || end != null)) {
      await current.setCurrentTripId(trip.id);
    }
    ref.invalidate(tripsProvider);
    ref.invalidate(tripByIdProvider);
  },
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
    ref.invalidate(myJourneyProvider);
  },
);

/// 把地點與聽過的故事移到另一趟旅程；`tripId` 為 null 代表不放進任何旅程。
final moveToTripProvider =
    Provider<
      Future<void> Function({
        required Iterable<Visit> visits,
        required Iterable<JourneyEntry> stories,
        required String? tripId,
      })
    >(
      (ref) => ({required visits, required stories, required tripId}) async {
        final recorder = ref.read(visitRecorderProvider);
        for (final visit in visits) {
          await recorder.edit(visit.id, (visit) => visit.withTripId(tripId));
        }
        final journeys = ref.read(journeyRepositoryProvider);
        for (final story in stories) {
          await journeys.save(story.copyWithTripId(tripId));
        }
        ref.invalidate(myJourneyProvider);
      },
    );

/// 剛拍的照片還沒挑過。這段時間先不備份，不然馬上要被拿掉的也會上傳。
final photosAwaitingPickProvider = StateProvider<bool>((ref) => false);

final networkMonitorProvider = Provider<NetworkMonitor>(
  (ref) => DeviceNetworkMonitor(),
);

final isOnWifiProvider = StreamProvider<bool>(
  (ref) => ref.watch(networkMonitorProvider).onWifi,
);

/// 現在能不能傳照片：剛拍的都挑過了，而且不會用到使用者想省的行動網路。
final _canUploadPhotosProvider = Provider<bool>(
  (ref) =>
      !ref.watch(photosAwaitingPickProvider) &&
      (!ref.watch(wifiOnlyUploadProvider) ||
          (ref.watch(isOnWifiProvider).valueOrNull ?? false)),
);

final photoBackupProvider = Provider<BackUpPhotosUseCase>(
  (ref) => BackUpPhotosUseCase(
    visits: ref.watch(visitRepositoryProvider),
    recorder: ref.watch(visitRecorderProvider),
    store: ref.watch(visitPhotoStoreProvider),
    remote: () => ref.read(_canUploadPhotosProvider)
        ? ref.read(visitPhotoRemoteProvider)
        : null,
  ),
);

/// 紀錄有變動、或同步完成後，備份還沒上傳的照片；同步完成時也重讀畫面上的
/// 資料。
/// watch 它只是為了讓它活著（與 `syncBootstrapProvider` 同一個慣例）。
final visitSyncBootstrapProvider = Provider<void>((ref) {
  ref.listen(visitChangesProvider, (_, _) {
    unawaited(ref.read(photoBackupProvider)());
  });
  ref.listen(_canUploadPhotosProvider, (_, canUpload) {
    if (canUpload) unawaited(ref.read(photoBackupProvider)());
  });
  ref.listen(syncStatusProvider, (_, status) {
    if (status == null) return;
    ref.invalidate(visitsProvider);
    ref.invalidate(tripsProvider);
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

/// 首頁一出現就要接著做的事，例如第一次打開時直接進相機。
enum HomeRequest { record, reviewPhotos }

/// 從首頁以外的地方請首頁做事；首頁做了就清掉。
final homeRequestProvider = StateProvider<HomeRequest?>((ref) => null);

final photoReminderProvider = Provider<PhotoReminder>(
  (ref) => NotificationPhotoReminder(),
);

/// 讓晚上的提醒跟著今天的照片走：拍了就排，都看過了就取消。點了提醒就請首頁
/// 打開要看的照片。
/// watch 它只是為了讓它活著（與 `syncBootstrapProvider` 同一個慣例）。
final photoReminderBootstrapProvider = Provider<void>((ref) {
  final reminder = ref.watch(photoReminderProvider);
  if (!ref.watch(photoReminderEnabledProvider)) {
    unawaited(_quietly(reminder.cancel));
    return;
  }
  ref.listen(visitsProvider, fireImmediately: true, (_, visits) {
    final all = visits.valueOrNull;
    if (all == null) return;
    final at = nextPhotoReminder(all, now: DateTime.now());
    unawaited(
      _quietly(
        () => at == null
            ? reminder.cancel()
            : reminder.schedule(
                at,
                title: 'visit.reminder_title'.tr(),
                body: 'visit.reminder_body'.tr(),
              ),
      ),
    );
  });
  final opened = reminder.onOpened.listen(
    (_) =>
        ref.read(homeRequestProvider.notifier).state = HomeRequest.reviewPhotos,
    onError: (Object e, StackTrace stack) =>
        _log.warning('Reminder is unavailable', e, stack),
  );
  ref.onDispose(opened.cancel);
});

/// 提醒排不成不該影響記錄。
Future<void> _quietly(Future<void> Function() action) async {
  try {
    await action();
  } catch (e, stack) {
    _log.warning('Could not update the reminder', e, stack);
  }
}
