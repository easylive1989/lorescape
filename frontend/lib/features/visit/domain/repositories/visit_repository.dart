import 'package:context_app/features/visit/domain/models/visit.dart';

abstract class VisitRepository {
  Future<List<Visit>> getAll();
  Future<Visit?> getById(String id);
  Future<void> save(Visit visit);
  Future<void> delete(String id);
}
