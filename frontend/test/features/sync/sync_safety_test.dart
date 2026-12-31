// 同步期間使用者還在用 App：不能用舊資料蓋掉新的，也不能把資料送到別人帳號。

import 'dart:async';

import 'package:context_app/features/journey/domain/models/journey_entry.dart';
import 'package:context_app/features/sync/domain/services/remote_sync_data_source.dart';
import 'package:context_app/features/sync/domain/services/sync_coordinator.dart';
import 'package:context_app/features/sync/domain/services/sync_engine.dart';
import 'package:context_app/features/sync/domain/services/sync_session.dart';
import 'package:context_app/features/sync/domain/services/upload_queue.dart';
import 'package:context_app/features/trip/domain/models/trip.dart';
import 'package:context_app/features/visit/domain/models/visit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../fakes/in_memory_visit_repository.dart';
import '../../helpers/visit_test_data.dart';

class _Remote<T> implements RemoteSyncDataSource<T> {
  _Remote([this.items = const []]);

  List<T> items;
  int fetches = 0;
  final upserts = <T>[];

  /// 下載途中發生的事。
  Future<void> Function()? duringFetch;

  @override
  Future<List<T>> fetchAll() async {
    fetches++;
    await duringFetch?.call();
    return items;
  }

  @override
  Future<void> upsert(T item) async => upserts.add(item);

  @override
  Future<void> delete(String id) async {}
}

SyncEngine<Visit> _engine(
  InMemoryVisitRepository local,
  _Remote<Visit> remote, {
  String? Function()? accountId,
}) => SyncEngine<Visit>(
  descriptor: SyncEntityDescriptor<Visit>(
    name: 'visit',
    idOf: (visit) => visit.id,
    updatedAtOf: (visit) => visit.updatedAt,
  ),
  remote: remote,
  loadLocal: local.getAll,
  saveLocal: local.save,
  findLocal: local.getById,
  accountId: accountId,
);

SyncEngine<T> _idle<T>() => SyncEngine<T>(
  descriptor: SyncEntityDescriptor<T>(
    name: 'idle',
    idOf: (_) => '',
    updatedAtOf: (_) => DateTime(2024),
  ),
  remote: _Remote<T>(),
  loadLocal: () async => [],
  saveLocal: (_) async {},
);

void main() {
  test('given a record is edited while syncing, when it is pushed, '
      'then the newest version is sent', () async {
    final local = InMemoryVisitRepository([buildVisit()]);
    final remote = _Remote<Visit>();
    remote.duringFetch = () => local.save(buildVisit(note: 'just added'));

    await _engine(local, remote).fullSync();

    expect(remote.upserts.single.note, 'just added');
  });

  test('given a record is edited while the cloud copy downloads, when the '
      'copy is older than the edit, then the edit stays', () async {
    final local = InMemoryVisitRepository([buildVisit()]);
    final cloud = buildVisit(note: 'cloud').copyWith(note: 'cloud');
    final remote = _Remote<Visit>([cloud]);
    remote.duringFetch = () async {
      await Future<void>.delayed(const Duration(milliseconds: 5));
      await local.save(buildVisit().copyWith(note: 'just typed'));
    };

    await _engine(local, remote).fullSync();

    expect((await local.getAll()).single.note, 'just typed');
  });

  test('given a record is deleted while syncing, when pushing, '
      'then it is not sent back', () async {
    final local = InMemoryVisitRepository([buildVisit()]);
    final remote = _Remote<Visit>();
    remote.duringFetch = () => local.delete('visit-1');

    await _engine(local, remote).fullSync();

    expect(remote.upserts, isEmpty);
  });

  test('given the account changes while syncing, when the download ends, '
      'then nothing crosses between the accounts', () async {
    final local = InMemoryVisitRepository([buildVisit(id: 'mine')]);
    final remote = _Remote<Visit>([buildVisit(id: 'theirs')]);
    var account = 'a';
    remote.duringFetch = () async => account = 'b';

    await _engine(local, remote, accountId: () => account).fullSync();

    expect(remote.upserts, isEmpty);
    expect((await local.getAll()).map((visit) => visit.id), ['mine']);
  });

  test('given a sync is running, when another is asked for, '
      'then it runs once more afterwards', () async {
    final remote = _Remote<Visit>();
    final coordinator = SyncCoordinator(
      journey: _idle<JourneyEntry>(),
      trip: _idle<Trip>(),
      visit: _engine(InMemoryVisitRepository(), remote),
    );

    final first = coordinator.runFullSync();
    expect(await coordinator.runFullSync(), isNull);
    await first;

    expect(remote.fetches, 2);
  });

  test('given uploads are queued, when the account changes before their turn, '
      'then the waiting ones are dropped', () async {
    var session = const SyncSession(enabled: true, userId: 'a');
    final queue = UploadQueue(() => session);
    final gate = Completer<void>();
    final sent = <int>[];
    queue
      ..add(() async {
        sent.add(1);
        await gate.future;
      })
      ..add(() async => sent.add(2));
    await pumpEventQueue();

    session = const SyncSession(enabled: true, userId: 'b');
    queue.add(() async => sent.add(3));
    gate.complete();
    await pumpEventQueue();

    expect(sent, [1, 3]);
  });
}
