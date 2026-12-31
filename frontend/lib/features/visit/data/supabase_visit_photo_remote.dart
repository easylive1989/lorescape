import 'dart:typed_data';

import 'package:context_app/features/visit/domain/services/visit_photo_store.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// 照片備份在私有 bucket `visit-photos`，路徑第一層是使用者 id——Storage 的
/// policy 靠這一層擋掉別人的照片。
class SupabaseVisitPhotoRemote implements VisitPhotoRemote {
  SupabaseVisitPhotoRemote(this._client);

  static const String _bucket = 'visit-photos';

  final SupabaseClient _client;

  StorageFileApi get _files => _client.storage.from(_bucket);

  @override
  Future<String> upload(String photoId, Uint8List jpeg) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw StateError('Photo upload requires a user');
    final path = '$userId/$photoId.jpg';
    await _files.uploadBinary(
      path,
      jpeg,
      // upsert：上次傳完但還沒記下路徑就被中斷時，重傳要能蓋過去。
      fileOptions: const FileOptions(contentType: 'image/jpeg', upsert: true),
    );
    return path;
  }

  @override
  Future<Uint8List> download(String remotePath) => _files.download(remotePath);

  @override
  Future<void> delete(List<String> remotePaths) => _files.remove(remotePaths);
}
