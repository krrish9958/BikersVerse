import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:path/path.dart' as p;

class SupabaseStorageRepository {
  const SupabaseStorageRepository();

  SupabaseClient get _client => Supabase.instance.client;

  /// Uploads an image to the specified bucket and returns the public URL.
  Future<String> uploadImage({
    required File file,
    required String bucket,
  }) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw Exception('User not authenticated');

    final extension = p.extension(file.path);
    final fileName = '${DateTime.now().millisecondsSinceEpoch}$extension';
    final path = '$userId/$fileName';

    await _client.storage
        .from(bucket)
        .upload(
          path,
          file,
          fileOptions: const FileOptions(cacheControl: '3600', upsert: false),
        )
        .timeout(const Duration(seconds: 15));

    return _client.storage.from(bucket).getPublicUrl(path);
  }
}
