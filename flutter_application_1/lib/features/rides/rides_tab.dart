import 'package:flutter/material.dart';
import 'package:flutter_application_1/app/supabase_bootstrap.dart';
import 'package:flutter_application_1/data/repositories/mock_repositories.dart';
import 'package:flutter_application_1/data/repositories/supabase_rides_repository.dart';
import 'package:flutter_application_1/features/rides/create_ride_screen.dart';
import 'package:flutter_application_1/shared/widgets/app_widgets.dart';

class RidesTabContent extends StatefulWidget {
  const RidesTabContent({
    super.key,
    required this.contentBottomPadding,
    this.mockRepository = const MockRidesRepository(),
  });

  final double contentBottomPadding;
  final RidesRepository mockRepository;

  @override
  State<RidesTabContent> createState() => _RidesTabContentState();
}

class _RidesTabContentState extends State<RidesTabContent>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  final _supaRepo = const SupabaseRidesRepository();
  List<Map<String, dynamic>> _rides = [];
  bool _loading = true;
  String? _error;
  // track which ride ids the user has joined
  final Set<String> _joinedIds = {};

  @override
  void initState() {
    super.initState();
    if (SupabaseBootstrap.isConfigured) _loadRides();
  }

  Future<void> _loadRides() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final rides = await _supaRepo.loadRides();
      if (mounted) {
        setState(() {
          _rides = rides;
          _error = null;
        });
      }
    } catch (e) {
      debugPrint('Rides load error: $e');
      if (mounted) {
        setState(() => _error = e.toString());
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _joinRide(String rideId) async {
    try {
      await _supaRepo.joinRide(rideId);
      setState(() => _joinedIds.add(rideId));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('You joined the ride! 🏍️')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not join: $e')));
      }
    }
  }

  void _openCreateRide() async {
    final result = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => const CreateRideScreen()));
    if (result == true) _loadRides();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return SingleChildScrollView(
      child: Padding(
        padding: EdgeInsets.only(bottom: widget.contentBottomPadding),
        child: Column(
          children: [
            GlassCard(child: _PlanRideCard(onTap: _openCreateRide)),
            const SizedBox(height: 18),
            GlassCard(
              child: SupabaseBootstrap.isConfigured
                  ? _SupabaseRidesSection(
                      rides: _rides,
                      loading: _loading,
                      error: _error,
                      joinedIds: _joinedIds,
                      onJoin: _joinRide,
                      onRetry: _loadRides,
                    )
                  : _MockRidesSection(repository: widget.mockRepository),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Create Ride CTA ────────────────────────────────────────────────────────────

class _PlanRideCard extends StatelessWidget {
  const _PlanRideCard({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Plan A Ride'),
        const SizedBox(height: 8),
        Text(
          'Create a ride in under a minute: route, time, pace, and rider limit.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF1F1F1F),
              foregroundColor: const Color(0xFFF2EFE8),
              minimumSize: const Size.fromHeight(44),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: onTap,
            child: const Text('Create Ride Event'),
          ),
        ),
      ],
    );
  }
}

// ── Live Supabase rides list ───────────────────────────────────────────────────

class _SupabaseRidesSection extends StatelessWidget {
  const _SupabaseRidesSection({
    required this.rides,
    required this.loading,
    required this.error,
    required this.joinedIds,
    required this.onJoin,
    required this.onRetry,
  });

  final List<Map<String, dynamic>> rides;
  final bool loading;
  final String? error;
  final Set<String> joinedIds;
  final void Function(String rideId) onJoin;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Upcoming Rides'),
        const SizedBox(height: 12),
        if (loading)
          const LoadingIndicator()
        else if (error != null)
          ErrorRetryWidget(message: 'Rides Error: $error', onRetry: onRetry)
        else if (rides.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              'No rides yet. Create the first one!',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: Colors.black54),
            ),
          )
        else
          ...List.generate(rides.length, (i) {
            final ride = rides[i];
            final id = ride['id'] as String;
            final title = ride['title'] as String? ?? 'Untitled Ride';
            final route = ride['route'] as String? ?? '';
            final meeting = ride['meeting_point'] as String? ?? '';
            final dateTime = ride['date_time'] as String? ?? '';
            final maxRiders = ride['max_riders'] as int? ?? 20;

            // count from nested aggregate
            final participantsList =
                ride['ride_participants'] as List<dynamic>? ?? [];
            final joined = participantsList.isNotEmpty
                ? (participantsList[0]['count'] as int? ?? 0)
                : 0;

            final dateLabel = dateTime.length >= 10
                ? dateTime.substring(0, 10)
                : dateTime;
            final metaParts = [
              if (route.isNotEmpty) route,
              if (meeting.isNotEmpty) '📍 $meeting',
              '$joined/$maxRiders riders',
              dateLabel,
            ];
            final meta = metaParts.join('  ·  ');
            final hasJoined = joinedIds.contains(id);

            return Padding(
              padding: EdgeInsets.only(bottom: i == rides.length - 1 ? 0 : 12),
              child: _RideTileWithJoin(
                title: title,
                meta: meta,
                hasJoined: hasJoined,
                onJoin: hasJoined ? null : () => onJoin(id),
              ),
            );
          }),
      ],
    );
  }
}

class _RideTileWithJoin extends StatelessWidget {
  const _RideTileWithJoin({
    required this.title,
    required this.meta,
    required this.hasJoined,
    required this.onJoin,
  });

  final String title;
  final String meta;
  final bool hasJoined;
  final VoidCallback? onJoin;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.black.withValues(alpha: 0.08)),
        color: const Color(0xFFF7F4EE).withValues(alpha: 0.82),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CircleAvatar(
                radius: 16,
                backgroundColor: Color(0xFF1F1F1F),
                child: Icon(
                  Icons.route_rounded,
                  color: Color(0xFFF2EFE8),
                  size: 16,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.bodyMedium),
                    const SizedBox(height: 2),
                    Text(
                      meta,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Colors.black54,
                        fontSize: 12,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: hasJoined
                ? OutlinedButton(onPressed: null, child: const Text('Joined ✓'))
                : FilledButton(
                    onPressed: onJoin,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF1F1F1F),
                      foregroundColor: const Color(0xFFF2EFE8),
                      minimumSize: const Size.fromHeight(36),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Join Ride'),
                  ),
          ),
        ],
      ),
    );
  }
}

// ── Mock rides fallback ──────────────────────────────────────────────────────

class _MockRidesSection extends StatelessWidget {
  const _MockRidesSection({required this.repository});
  final RidesRepository repository;

  @override
  Widget build(BuildContext context) {
    final requests = repository.rideRequests();
    return Column(
      children: [
        const SectionHeader(title: 'Upcoming Requests'),
        const SizedBox(height: 12),
        ...List.generate(requests.length, (index) {
          final request = requests[index];
          return Padding(
            padding: EdgeInsets.only(
              bottom: index == requests.length - 1 ? 0 : 10,
            ),
            child: RideTile(title: request.title, meta: request.meta),
          );
        }),
      ],
    );
  }
}
