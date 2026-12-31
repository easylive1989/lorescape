import 'package:context_app/features/settings/providers.dart';
import 'package:context_app/features/visit/domain/services/photo_reminder.dart';
import 'package:context_app/features/visit/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../fakes/fake_device_services.dart';
import '../../fakes/in_memory_visit_repository.dart';
import '../../helpers/visit_test_data.dart';

void main() {
  group('nextPhotoReminder', () {
    final photos = [buildPhoto('a')];
    final now = DateTime(2024, 5, 1, 15);

    test('given photos taken today, when it is still daytime, '
        'then it is due at nine tonight', () {
      expect(
        nextPhotoReminder([
          buildVisit(visitedAt: DateTime(2024, 5, 1, 9), photos: photos),
        ], now: now),
        DateTime(2024, 5, 1, 21),
      );
    });

    test('given it is past nine, when photos are waiting, '
        'then nothing is due', () {
      expect(
        nextPhotoReminder([
          buildVisit(visitedAt: DateTime(2024, 5, 1, 9), photos: photos),
        ], now: DateTime(2024, 5, 1, 21)),
        isNull,
      );
    });

    test('given only old, looked at or photoless records, '
        'when it is checked, then nothing is due', () {
      expect(
        nextPhotoReminder([
          buildVisit(visitedAt: DateTime(2024, 4, 30, 9), photos: photos),
          buildVisit(
            visitedAt: DateTime(2024, 5, 1, 9),
            photos: photos,
            photosReviewed: true,
          ),
          buildVisit(visitedAt: DateTime(2024, 5, 1, 9)),
        ], now: now),
        isNull,
      );
    });
  });

  group('photoReminderBootstrapProvider', () {
    late FakePhotoReminder reminder;

    Future<ProviderContainer> start({required bool isOn}) async {
      TestWidgetsFlutterBinding.ensureInitialized();
      SharedPreferences.setMockInitialValues({'photo_reminder': isOn});
      reminder = FakePhotoReminder()..scheduledAt = DateTime(2024);
      final container = ProviderContainer(
        overrides: [
          photoReminderProvider.overrideWithValue(reminder),
          visitRepositoryProvider.overrideWithValue(InMemoryVisitRepository()),
        ],
      );
      addTearDown(container.dispose);
      container.listen(photoReminderBootstrapProvider, (_, _) {});
      await pumpEventQueue();
      return container;
    }

    test('given the reminder is on, when no photos are waiting, '
        'then an earlier reminder is taken back', () async {
      await start(isOn: true);

      expect(reminder.scheduledAt, isNull);
    });

    test('given the user turns it off, when one was scheduled, '
        'then it is taken back', () async {
      final container = await start(isOn: true);
      reminder.scheduledAt = DateTime(2024);

      await container.read(photoReminderEnabledProvider.notifier).set(false);
      await pumpEventQueue();

      expect(reminder.scheduledAt, isNull);
    });

    test('given the reminder is tapped, when the app opens, '
        'then home is asked to open the photos', () async {
      final container = await start(isOn: true);

      reminder.open();
      await pumpEventQueue();

      expect(container.read(homeRequestProvider), HomeRequest.reviewPhotos);
    });
  });
}
