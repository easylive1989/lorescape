import 'dart:convert';

import 'package:context_app/features/sync/data/local_ownership.dart';
import 'package:context_app/features/visit/domain/models/visit.dart';
import 'package:context_app/features/visit/domain/repositories/visit_repository.dart';
import 'package:hive/hive.dart';
import 'package:logging/logging.dart';

/// Hive-based local implementation of [VisitRepository].
///
/// 一筆一個 JSON 字串，key 是 visit id，並標上擁有的帳號（見
/// `local_ownership.dart`）。
class HiveVisitRepository implements VisitRepository, LocalOwnershipStore {
  HiveVisitRepository({
    required String? Function() currentUserId,
    Future<void> Function()? onCleared,
  }) : _currentUserId = currentUserId,
       _onCleared = onCleared;

  static const String _boxName = 'visits';
  static final _log = Logger('HiveVisitRepository');

  final String? Function() _currentUserId;

  /// 清空本機資料時一併清掉照片檔案。
  final Future<void> Function()? _onCleared;

  Future<Box<dynamic>> _getBox() => Hive.openBox<dynamic>(_boxName);

  @override
  Future<List<Visit>> getAll() async {
    final box = await _getBox();
    final userId = _currentUserId();
    final visits = <Visit>[];
    for (final raw in box.values) {
      try {
        final json = jsonDecode(raw as String) as Map<String, dynamic>;
        if (!isVisibleTo(ownerIdOf(json), userId)) continue;
        visits.add(Visit.fromJson(json));
      } catch (e, stack) {
        // 一筆壞掉不該讓整個旅程看起來是空的。
        _log.warning('Skipped an unreadable visit', e, stack);
      }
    }
    return visits..sort((a, b) => b.visitedAt.compareTo(a.visitedAt));
  }

  @override
  Future<Visit?> getById(String id) async {
    for (final visit in await getAll()) {
      if (visit.id == id) return visit;
    }
    return null;
  }

  @override
  Future<void> save(Visit visit) async {
    final box = await _getBox();
    await box.put(
      visit.id,
      jsonEncode(withOwner(visit.toJson(), _currentUserId())),
    );
  }

  @override
  Future<void> delete(String id) async {
    final box = await _getBox();
    await box.delete(id);
  }

  @override
  Future<int> claimUnowned(String userId) async {
    final box = await _getBox();
    var claimed = 0;
    for (final key in box.keys.toList()) {
      final raw = box.get(key);
      if (raw is! String) continue;
      final json = jsonDecode(raw) as Map<String, dynamic>;
      if (ownerIdOf(json) != null) continue;
      await box.put(key, jsonEncode(withOwner(json, userId)));
      claimed++;
    }
    return claimed;
  }

  @override
  Future<void> clearAll() async {
    final box = await _getBox();
    await box.clear();
    await _onCleared?.call();
  }
}
