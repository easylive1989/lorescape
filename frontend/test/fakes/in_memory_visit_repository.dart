import 'package:context_app/features/visit/domain/models/visit.dart';
import 'package:context_app/features/visit/domain/repositories/visit_repository.dart';

class InMemoryVisitRepository implements VisitRepository {
  InMemoryVisitRepository([List<Visit> seed = const []])
    : _visits = {for (final visit in seed) visit.id: visit};

  final Map<String, Visit> _visits;

  /// 設了之後 [save] 會拋出它。
  Object? saveError;

  @override
  Future<List<Visit>> getAll() async =>
      _visits.values.toList()
        ..sort((a, b) => b.visitedAt.compareTo(a.visitedAt));

  @override
  Future<Visit?> getById(String id) async => _visits[id];

  @override
  Future<void> save(Visit visit) async {
    if (saveError case final error?) throw error;
    _visits[visit.id] = visit;
  }

  @override
  Future<void> delete(String id) async => _visits.remove(id);
}
