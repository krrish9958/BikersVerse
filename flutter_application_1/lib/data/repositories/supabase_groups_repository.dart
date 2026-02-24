import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseGroupsRepository {
  const SupabaseGroupsRepository();

  SupabaseClient get _client => Supabase.instance.client;

  Future<List<Map<String, dynamic>>> loadGroups() async {
    try {
      final data = await _client
          .from('groups')
          .select('*, group_members(count)')
          .order('created_at', ascending: false)
          .timeout(const Duration(seconds: 8));

      // Flatten the count from the join
      return (data as List).map((g) {
        final group = g as Map<String, dynamic>;
        final membersCount = (group['group_members'] as List).isNotEmpty
            ? group['group_members'][0]['count']
            : 0;
        return {...group, 'member_count': membersCount};
      }).toList();
    } catch (_) {
      return [];
    }
  }

  Future<bool> hasJoined(String groupId) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return false;

    try {
      final data = await _client
          .from('group_members')
          .select('group_id')
          .eq('group_id', groupId)
          .eq('user_id', userId)
          .maybeSingle()
          .timeout(const Duration(seconds: 8));
      return data != null;
    } catch (_) {
      return false;
    }
  }

  Future<void> joinGroup(String groupId) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return;

    await _client
        .from('group_members')
        .insert({'group_id': groupId, 'user_id': userId})
        .timeout(const Duration(seconds: 8));
  }

  Future<void> createGroup({
    required String name,
    required String description,
    required String city,
    required String category,
  }) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return;

    final group = await _client
        .from('groups')
        .insert({
          'creator_id': userId,
          'name': name,
          'description': description,
          'city': city,
          'category': category,
        })
        .select()
        .single()
        .timeout(const Duration(seconds: 8));

    // Also join the group you created
    await joinGroup(group['id']);
  }
}
