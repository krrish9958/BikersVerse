import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseGarageRepository {
  const SupabaseGarageRepository();

  SupabaseClient get _client => Supabase.instance.client;

  Future<List<Map<String, dynamic>>> loadBikes() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return [];
    final data = await _client
        .from('garage_bikes')
        .select('id, name, year, cc, mods')
        .eq('user_id', userId)
        .order('created_at', ascending: true)
        .timeout(const Duration(seconds: 8));
    return List<Map<String, dynamic>>.from(data as List);
  }

  Future<void> addBike({
    required String name,
    int? year,
    int? cc,
    String? mods,
  }) async {
    final userId = _client.auth.currentUser!.id;
    await _client
        .from('garage_bikes')
        .insert({
          'user_id': userId,
          'name': name,
          if (year != null) 'year': year,
          if (cc != null) 'cc': cc,
          if (mods != null && mods.isNotEmpty) 'mods': mods,
        })
        .timeout(const Duration(seconds: 8));
  }
}
