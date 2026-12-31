import 'package:context_app/features/sync/providers.dart';
import 'package:context_app/features/trip/domain/models/trip.dart';
import 'package:context_app/features/trip/domain/repositories/trip_repository.dart';
import 'package:context_app/features/trip/presentation/controllers/current_trip_notifier.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final tripRepositoryProvider = Provider<TripRepository>((ref) {
  return ref.watch(syncingTripRepositoryProvider);
});

/// All trips, newest first. autoDispose so callers don't keep stale lists.
final tripsProvider = FutureProvider.autoDispose<List<Trip>>((ref) {
  return ref.watch(tripRepositoryProvider).getAll();
});

/// Lookup a single trip by id. Returns null if the trip is missing.
final tripByIdProvider = FutureProvider.autoDispose.family<Trip?, String>((
  ref,
  id,
) {
  return ref.watch(tripRepositoryProvider).getById(id);
});

/// 當前「進行中」的旅程 id（持久化到 SharedPreferences）。
///
/// 新建立的 narration 條目會自動帶上此 id；若為 `null` 則條目屬於
/// 「未分類」。
final currentTripIdProvider = NotifierProvider<CurrentTripIdNotifier, String?>(
  CurrentTripIdNotifier.new,
);
