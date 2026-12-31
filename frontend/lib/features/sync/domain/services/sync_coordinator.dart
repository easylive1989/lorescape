import 'dart:async';

import 'package:context_app/features/journey/domain/models/journey_entry.dart';
import 'package:context_app/features/sync/domain/models/sync_status.dart';
import 'package:context_app/features/sync/domain/services/sync_engine.dart';
import 'package:context_app/features/trip/domain/models/trip.dart';
import 'package:context_app/features/visit/domain/models/visit.dart';
import 'package:logging/logging.dart';

/// Top-level driver that runs a full sync for every entity type.
class SyncCoordinator {
  SyncCoordinator({
    required this.journey,
    required this.trip,
    required this.visit,
  });

  static final _log = Logger('SyncCoordinator');

  final SyncEngine<JourneyEntry> journey;
  final SyncEngine<Trip> trip;
  final SyncEngine<Visit> visit;

  bool _running = false;
  bool _again = false;

  /// Runs full sync for all entity types in parallel.
  ///
  /// Re-entry is guarded so toggling on/off rapidly does not pile up
  /// concurrent passes. 回傳這次的結果（含錯誤）——呼叫端把它記進
  /// SyncStatus，失敗才有痕跡可看。已在進行中時回 null。
  Future<SyncStatus?> runFullSync() async {
    if (_running) {
      // 進行中的那次可能是上一個帳號的，結束後要再跑一次。
      _log.info('Full sync already in progress, will run again after it');
      _again = true;
      return null;
    }
    _running = true;
    try {
      SyncStatus status;
      do {
        _again = false;
        status = await _run();
      } while (_again);
      return status;
    } finally {
      _running = false;
    }
  }

  Future<SyncStatus> _run() async {
    try {
      final results = await Future.wait([
        journey.fullSync(),
        trip.fullSync(),
        visit.fullSync(),
      ]);
      return SyncStatus(
        finishedAt: DateTime.now(),
        pushed: results.fold(0, (sum, r) => sum + r.pushed),
        pulled: results.fold(0, (sum, r) => sum + r.pulled),
        errors: {for (final r in results) ...r.errors}.toList(),
      );
    } catch (e, stack) {
      _log.warning('Full sync failed', e, stack);
      return SyncStatus(
        finishedAt: DateTime.now(),
        pushed: 0,
        pulled: 0,
        errors: ['$e'],
      );
    }
  }
}
