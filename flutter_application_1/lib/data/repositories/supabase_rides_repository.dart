import 'package:flutter_application_1/data/models/ride_item.dart';
import 'package:flutter_application_1/data/repositories/mock_repositories.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseRidesRepository implements RidesRepository {
  const SupabaseRidesRepository();

  SupabaseClient get _client => Supabase.instance.client;

  @override
  List<RideItem> rideRequests() => const [];

  Future<List<Map<String, dynamic>>> loadRides() async {
    final data = await _client
        .from('rides')
        .select('*, ride_participants(count)')
        .order('date_time', ascending: true);
    return List<Map<String, dynamic>>.from(data as List);
  }

  Future<List<Map<String, dynamic>>> loadGroupRides(String groupId) async {
    final data = await _client
        .from('rides')
        .select('*, ride_participants(count)')
        .eq('group_id', groupId)
        .order('date_time', ascending: true);
    return List<Map<String, dynamic>>.from(data as List);
  }

  Future<void> createRide({
    required String title,
    required String route,
    required String meetingPoint,
    required DateTime dateTime,
    required int maxRiders,
    String? groupId,
  }) async {
    final userId = _client.auth.currentUser!.id;
    await _client.from('rides').insert({
      'creator_id': userId,
      'title': title,
      'route': route,
      'meeting_point': meetingPoint,
      'date_time': dateTime.toUtc().toIso8601String(),
      'max_riders': maxRiders,
      if (groupId != null) 'group_id': groupId,
    });
  }

  Future<void> joinRide(String rideId) async {
    final userId = _client.auth.currentUser!.id;
    await _client
        .from('ride_participants')
        .upsert({
          'ride_id': rideId,
          'user_id': userId,
        }, onConflict: 'ride_id,user_id')
        .timeout(const Duration(seconds: 15));
  }

  Future<bool> hasJoined(String rideId) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return false;
    try {
      final data = await _client
          .from('ride_participants')
          .select('ride_id')
          .eq('ride_id', rideId)
          .eq('user_id', userId)
          .maybeSingle()
          .timeout(const Duration(seconds: 15));
      return data != null;
    } catch (_) {
      return false;
    }
  }
}
