import 'package:context_app/features/sync/domain/services/remote_sync_data_source.dart';
import 'package:context_app/features/visit/domain/models/visit.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseVisitRemoteDataSource implements RemoteSyncDataSource<Visit> {
  SupabaseVisitRemoteDataSource(this._client);

  static const _table = 'visits';
  final SupabaseClient _client;

  String get _userId {
    final id = _client.auth.currentUser?.id;
    if (id == null) {
      throw StateError('SupabaseVisitRemoteDataSource called without auth');
    }
    return id;
  }

  @override
  Future<List<Visit>> fetchAll() async {
    final rows = await _client.from(_table).select().eq('user_id', _userId);
    return rows.map(Visit.fromJson).toList();
  }

  @override
  Future<void> upsert(Visit item) async {
    await _client.from(_table).upsert({...item.toJson(), 'user_id': _userId});
  }

  @override
  Future<void> delete(String id) async {
    await _client.from(_table).delete().eq('user_id', _userId).eq('id', id);
  }
}
