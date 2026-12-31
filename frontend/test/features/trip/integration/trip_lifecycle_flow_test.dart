// Edit-mode save mutates the existing trip in place — does not create a
// second one and does not lose the original id / createdAt.

import 'package:context_app/features/trip/presentation/screens/trip_edit_screen.dart';
import 'package:context_app/features/trip/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../../fakes/in_memory_trip_repository.dart';
import '../../../helpers/pump_app.dart';
import '../../../helpers/test_data.dart';

void main() {
  setUpAll(() async {
    await initTestEnvironment();
  });

  group('Trip edit save', () {
    testWidgets(
      'given an existing trip, when the user changes the name and saves, '
      'then the trip is mutated in place — id and createdAt unchanged '
      'and no new trip row appears',
      (tester) async {
        final repo = InMemoryTripRepository();
        final original = buildTrip(
          id: 'kyoto',
          name: 'Kyoto Original',
          createdAt: DateTime(2024, 1, 1),
        );
        await repo.save(original);

        await _pumpTripEdit(tester, tripId: 'kyoto', tripRepo: repo);

        await tester.enterText(find.byType(TextFormField), 'Kyoto Renamed');
        await tester.pump();
        await tester.tap(find.text('trip.save_changes'));
        await tester.pumpAndSettle();

        final all = await repo.getAll();
        expect(all, hasLength(1), reason: 'must not create a duplicate trip');
        final updated = all.single;
        expect(updated.id, 'kyoto');
        expect(updated.name, 'Kyoto Renamed');
        expect(
          updated.createdAt,
          original.createdAt,
          reason: 'createdAt should survive an edit',
        );
      },
    );
  });
}

Future<void> _pumpTripEdit(
  WidgetTester tester, {
  required String tripId,
  required InMemoryTripRepository tripRepo,
}) async {
  // TripEditScreen calls context.pop() after save. Start at `/`
  // and push onto the stack so pop has somewhere to go — the
  // existing trip-edit test follows the same pattern.
  await pumpRouterApp(
    tester,
    routes: [
      GoRoute(
        path: '/',
        builder: (_, __) => const Scaffold(body: Text('home-stub')),
      ),
      GoRoute(
        path: '/trip/edit/:id',
        builder: (_, state) =>
            TripEditScreen(tripId: state.pathParameters['id']!),
      ),
    ],
    overrides: [tripRepositoryProvider.overrideWithValue(tripRepo)],
  );
  await tester.pump();
  final context = tester.element(find.text('home-stub'));
  GoRouter.of(context).push('/trip/edit/$tripId');
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}
