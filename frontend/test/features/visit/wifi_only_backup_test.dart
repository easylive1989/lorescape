import 'package:context_app/features/settings/providers.dart';
import 'package:context_app/features/sync/providers.dart';
import 'package:context_app/features/trip/providers.dart';
import 'package:context_app/features/visit/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../fakes/fake_device_services.dart';
import '../../fakes/fake_visit_photo_store.dart';
import '../../fakes/in_memory_trip_repository.dart';
import '../../fakes/in_memory_visit_repository.dart';
import '../../helpers/visit_test_data.dart';

void main() {
  late FakeVisitPhotoRemote remote;
  late FakeNetworkMonitor network;

  Future<ProviderContainer> start({required bool onWifi}) async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    remote = FakeVisitPhotoRemote();
    network = FakeNetworkMonitor(onWifi: onWifi);
    final visits = InMemoryVisitRepository();
    await visits.save(buildVisit(photos: [buildPhoto('a')]));
    final container = ProviderContainer(
      overrides: [
        visitRepositoryProvider.overrideWithValue(visits),
        tripRepositoryProvider.overrideWithValue(InMemoryTripRepository()),
        syncStatusProvider.overrideWith((_) => null),
        visitPhotoStoreProvider.overrideWithValue(FakeVisitPhotoStore(['a'])),
        visitPhotoRemoteProvider.overrideWithValue(remote),
        networkMonitorProvider.overrideWithValue(network),
      ],
    );
    addTearDown(container.dispose);
    container.listen(visitSyncBootstrapProvider, (_, _) {});
    await pumpEventQueue();
    return container;
  }

  test('given mobile data, when Wi-Fi comes back, '
      'then the waiting photos are uploaded only then', () async {
    final container = await start(onWifi: false);
    await container.read(photoBackupProvider)();
    expect(remote.paths, isEmpty);

    network.change(onWifi: true);
    await pumpEventQueue();

    expect(remote.paths, hasLength(1));
  });

  test('given mobile data, when the user allows it for photos, '
      'then they are uploaded right away', () async {
    final container = await start(onWifi: false);

    await container.read(wifiOnlyUploadProvider.notifier).set(false);
    await pumpEventQueue();

    expect(remote.paths, hasLength(1));
  });
}
