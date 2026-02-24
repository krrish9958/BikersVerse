import 'package:flutter/material.dart';
import 'package:flutter_application_1/app/supabase_bootstrap.dart';
import 'package:flutter_application_1/data/repositories/mock_repositories.dart';
import 'package:flutter_application_1/data/repositories/supabase_rides_repository.dart';
import 'package:flutter_application_1/features/home/create_post_sheet.dart';
import 'package:flutter_application_1/features/home/post_feed_card.dart';
import 'package:flutter_application_1/features/rides/create_ride_screen.dart';
import 'package:flutter_application_1/shared/widgets/app_widgets.dart';
import 'package:intl/intl.dart';

class HomeTabContent extends StatefulWidget {
  const HomeTabContent({
    super.key,
    required this.contentBottomPadding,
    this.repository = const MockHomeRepository(),
  });

  final double contentBottomPadding;
  final HomeRepository repository;

  @override
  State<HomeTabContent> createState() => _HomeTabContentState();
}

class _HomeTabContentState extends State<HomeTabContent> {
  final _feedKey = GlobalKey<PostFeedCardState>();
  final _upcomingRideKey = GlobalKey<_SupabaseUpcomingRideCardState>();

  void _openCreatePost() {
    if (!SupabaseBootstrap.isConfigured) return;
    showCreatePostSheet(
      context,
      onPosted: () => _feedKey.currentState?.refresh(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Padding(
        padding: EdgeInsets.only(bottom: widget.contentBottomPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Find riders.\nBuild your crew.',
              style: Theme.of(
                context,
              ).textTheme.headlineMedium?.copyWith(fontSize: 40),
            ),
            const SizedBox(height: 12),
            Text(
              'Connect with local riders, plan group rides, and share your journey.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 22),
            GlassCard(
              child: _QuickActions(
                onPostBike: _openCreatePost,
                upcomingRideKey: _upcomingRideKey,
              ),
            ),
            const SizedBox(height: 18),
            SupabaseBootstrap.isConfigured
                ? _SupabaseUpcomingRideCard(key: _upcomingRideKey)
                : GlassCard(
                    child: UpcomingRideCard(repository: widget.repository),
                  ),
            const SizedBox(height: 18),
            GlassCard(child: CommunityPreview(repository: widget.repository)),
            if (SupabaseBootstrap.isConfigured) ...[
              const SizedBox(height: 18),
              PostFeedCard(key: _feedKey),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Quick Actions ────────────────────────────────────────────────────────────

class _QuickActions extends StatelessWidget {
  const _QuickActions({
    required this.onPostBike,
    required this.upcomingRideKey,
  });

  final VoidCallback onPostBike;
  final GlobalKey<_SupabaseUpcomingRideCardState> upcomingRideKey;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Quick Actions'),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 10,
          children: [
            GestureDetector(
              onTap: onPostBike,
              child: const ChipButton(
                label: 'Post Bike',
                icon: Icons.add_a_photo_rounded,
              ),
            ),
            const ChipButton(label: 'Find Riders', icon: Icons.near_me_rounded),
            GestureDetector(
              onTap: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const CreateRideScreen()),
                );
                // Refresh the upcoming ride card in case a closer ride was created
                upcomingRideKey.currentState?.refresh();
              },
              child: const ChipButton(
                label: 'Create Ride',
                icon: Icons.route_rounded,
              ),
            ),
            const ChipButton(
              label: 'Ask About Parts',
              icon: Icons.build_rounded,
            ),
          ],
        ),
      ],
    );
  }
}

// ── Supabase Upcoming Ride Card ──────────────────────────────────────────────

class _SupabaseUpcomingRideCard extends StatefulWidget {
  const _SupabaseUpcomingRideCard({super.key});

  @override
  State<_SupabaseUpcomingRideCard> createState() =>
      _SupabaseUpcomingRideCardState();
}

class _SupabaseUpcomingRideCardState extends State<_SupabaseUpcomingRideCard> {
  final _rideRepo = const SupabaseRidesRepository();
  Map<String, dynamic>? _nextRide;
  bool _loading = true;
  bool _joined = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void refresh() => _load();

  Future<void> _load() async {
    if (!mounted) return;
    setState(() => _loading = true);
    try {
      final rides = await _rideRepo.loadRides();
      if (rides.isNotEmpty) {
        _nextRide = rides.first;
        _joined = await _rideRepo.hasJoined(_nextRide!['id']);
      } else {
        _nextRide = null;
        _joined = false;
      }
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _toggleJoin() async {
    if (_nextRide == null || _joined) return;
    setState(() => _loading = true);
    try {
      await _rideRepo.joinRide(_nextRide!['id']);
      _joined = true;
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _nextRide == null) {
      return const GlassCard(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 24),
          child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
        ),
      );
    }

    if (_nextRide == null) {
      return const GlassCard(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 20),
          child: Text('No upcoming rides planned yet! 🏍️'),
        ),
      );
    }

    final date = DateTime.parse(_nextRide!['date_time']);
    final formattedDate = DateFormat('EEE, h:mm a').format(date);
    final title = _nextRide!['title'] as String;
    final route = _nextRide!['route'] as String? ?? 'Open route';
    final location = _nextRide!['meeting_point'] as String? ?? 'TBD';

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Upcoming Ride',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const Spacer(),
              Text(
                formattedDate,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: Colors.black54),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Text(
            '$route · 📍 $location',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: _joined
                    ? const Color(0xFFE2DED5)
                    : const Color(0xFF1F1F1F),
                foregroundColor: _joined
                    ? Colors.black87
                    : const Color(0xFFF2EFE8),
                minimumSize: const Size.fromHeight(44),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: _loading ? null : _toggleJoin,
              child: Text(_joined ? 'Joined ✓' : 'Join Ride'),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Mock Upcoming Ride Card ──────────────────────────────────────────────────

class UpcomingRideCard extends StatelessWidget {
  const UpcomingRideCard({super.key, required this.repository});
  final HomeRepository repository;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Upcoming Ride',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const Spacer(),
            Text(
              'Fri, 6:30 AM',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: Colors.black54),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(repository.upcomingRideTitle()),
        const SizedBox(height: 6),
        Text(
          repository.upcomingRideMeta(),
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
            onPressed: () {},
            child: const Text('Join Ride'),
          ),
        ),
      ],
    );
  }
}

// ── Community Preview ────────────────────────────────────────────────────────

class CommunityPreview extends StatelessWidget {
  const CommunityPreview({super.key, required this.repository});
  final HomeRepository repository;

  @override
  Widget build(BuildContext context) {
    final communities = repository.trendingCommunities();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(
          title: 'Trending Communities',
          actionText: 'See all',
        ),
        const SizedBox(height: 12),
        ...List.generate(communities.length, (index) {
          final community = communities[index];
          return Padding(
            padding: EdgeInsets.only(
              bottom: index == communities.length - 1 ? 0 : 10,
            ),
            child: CommunityTile(
              name: community.name,
              members: community.membersLabel,
            ),
          );
        }),
      ],
    );
  }
}
