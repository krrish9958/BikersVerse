import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseGroupsRepository {
  const SupabaseGroupsRepository();

  SupabaseClient get _client => Supabase.instance.client;

  Future<List<Map<String, dynamic>>> loadGroups() async {
    try {
      final data = await _client
          .from('groups')
          .select('*, group_members(count)')
          .order('created_at', ascending: false);

      return (data as List).map((g) {
        final group = g as Map<String, dynamic>;
        final membersList = group['group_members'] as List?;
        final membersCount = (membersList != null && membersList.isNotEmpty)
            ? membersList[0]['count']
            : 0;
        return {...group, 'member_count': membersCount};
      }).toList();
    } catch (e) {
      debugPrint('[SupabaseGroupsRepository] loadGroups error: $e');
      rethrow;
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
          .maybeSingle();
      return data != null;
    } catch (e) {
      debugPrint('[SupabaseGroupsRepository] hasJoined error: $e');
      return false;
    }
  }

  Future<void> joinGroup(String groupId) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return;

    await _client.from('group_members').insert({
      'group_id': groupId,
      'user_id': userId,
    });
  }

  Future<void> createGroup({
    required String name,
    required String description,
    required String city,
    required String category,
  }) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null)
      throw Exception('User must be logged in to create a group');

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
        .single();

    await joinGroup(group['id']);
  }

  Future<void> deleteGroup(String groupId) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw Exception('Must be logged in to delete a group');

    await _client
        .from('groups')
        .delete()
        .eq('id', groupId)
        .eq('creator_id', userId);
  }

  Future<List<Map<String, dynamic>>> getMessages(String groupId) async {
    final data = await _client
        .from('group_messages')
        .select('*, profiles(full_name, avatar_url)')
        .eq('group_id', groupId)
        .order('created_at', ascending: true);

    return data;
  }

  Future<void> sendMessage(String groupId, String content) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw Exception('Must be logged in to send messages');

    await _client.from('group_messages').insert({
      'group_id': groupId,
      'user_id': userId,
      'content': content,
    });
  }

  Stream<List<Map<String, dynamic>>> streamMessages(String groupId) {
    return _client
        .from('group_messages')
        .stream(primaryKey: ['id'])
        .eq('group_id', groupId)
        .order('created_at', ascending: true)
        .map((data) => data);
  }
}
