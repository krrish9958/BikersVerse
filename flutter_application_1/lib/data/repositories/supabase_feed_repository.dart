import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseFeedRepository {
  const SupabaseFeedRepository();

  SupabaseClient get _client => Supabase.instance.client;

  Future<List<Map<String, dynamic>>> loadPosts() async {
    final data = await _client
        .from('posts')
        .select(
          'id, content, image_url, created_at, user_id, profiles(username, avatar_url)',
        )
        .order('created_at', ascending: false)
        .limit(40)
        .timeout(const Duration(seconds: 15));
    return List<Map<String, dynamic>>.from(data as List);
  }

  Future<void> createPost(String content, {String? imageUrl}) async {
    final userId = _client.auth.currentUser!.id;
    await _client
        .from('posts')
        .insert({
          'user_id': userId,
          'content': content,
          if (imageUrl != null) 'image_url': imageUrl,
        })
        .timeout(const Duration(seconds: 15));
  }
}
