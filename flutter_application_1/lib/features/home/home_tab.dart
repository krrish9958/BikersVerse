import 'package:flutter/material.dart';
import 'package:flutter_application_1/app/supabase_bootstrap.dart';
import 'package:flutter_application_1/data/repositories/mock_repositories.dart';
import 'package:flutter_application_1/data/repositories/supabase_groups_repository.dart';
import 'package:flutter_application_1/data/repositories/supabase_rides_repository.dart';
import 'package:flutter_application_1/features/home/create_post_sheet.dart';
import 'package:flutter_application_1/features/home/post_feed_card.dart';
import 'package:flutter_application_1/features/rides/create_ride_screen.dart';
import 'package:flutter_application_1/shared/widgets/app_widgets.dart';
import 'package:flutter_application_1/features/groups/create_group_sheet.dart';
import 'package:flutter_application_1/features/groups/group_details_screen.dart';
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

class _HomeTabContentState extends State<HomeTabContent>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  final _feedKey = GlobalKey<PostFeedCardState>();
  final _upcomingRideKey = GlobalKey<_SupabaseUpcomingRideCardState>();
  final _communityKey = GlobalKey<_SupabaseCommunityPreviewState>();

  void _openCreatePost() {
    if (!SupabaseBootstrap.isConfigured) return;
    showCreatePostSheet(
      context,
      onPosted: () => _feedKey.currentState?.refresh(),
    );
  }

  void _openCreateGroup() {
    if (!SupabaseBootstrap.isConfigured) return;
    showCreateGroupSheet(
      context,
      onCreated: () => _communityKey.currentState?.refresh(),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return RefreshIndicator(
      onRefresh: () async {
        _feedKey.currentState?.refresh();
        _upcomingRideKey.currentState?.refresh();
        _communityKey.currentState?.refresh();
        // Small delay to make it feel better
        await Future.delayed(const Duration(milliseconds: 500));
      },
      color: const Color(0xFF1F1F1F),
      backgroundColor: const Color(0xFFF2EFE8),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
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
                  onStartGroup: _openCreateGroup,
                  upcomingRideKey: _upcomingRideKey,
                ),
              ),
              if (SupabaseBootstrap.isConfigured) ...[
                const SizedBox(height: 18),
                PostFeedCard(key: _feedKey),
              ],
              const SizedBox(height: 18),
              SupabaseBootstrap.isConfigured
                  ? _SupabaseUpcomingRideCard(key: _upcomingRideKey)
                  : GlassCard(
                      child: UpcomingRideCard(repository: widget.repository),
                    ),
              const SizedBox(height: 18),
              SupabaseBootstrap.isConfigured
                  ? _SupabaseCommunityPreview(key: _communityKey)
                  : GlassCard(
                      child: CommunityPreview(repository: widget.repository),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Quick Actions ────────────────────────────────────────────────────────────

class _QuickActions extends StatelessWidget {
  const _QuickActions({
    required this.onPostBike,
    required this.onStartGroup,
    required this.upcomingRideKey,
  });

  final VoidCallback onPostBike;
  final VoidCallback onStartGroup;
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
            GestureDetector(
              onTap: onStartGroup,
              child: const ChipButton(
                label: 'Start Group',
                icon: Icons.groups_rounded,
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
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void refresh() => _load();

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final rides = await _rideRepo.loadRides();
      if (rides.isNotEmpty) {
        _nextRide = rides.first;
        _joined = await _rideRepo.hasJoined(_nextRide!['id']);
      } else {
        _nextRide = null;
        _joined = false;
      }
      _error = null;
    } catch (e) {
      debugPrint('Upcoming ride load error: $e');
      if (mounted) {
        setState(() => _error = e.toString());
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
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
      return const GlassCard(child: LoadingIndicator());
    }

    if (_error != null && _nextRide == null) {
      return GlassCard(
        child: ErrorRetryWidget(
          message: 'Upcoming Ride Error: $_error',
          onRetry: _load,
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

// ── Supabase Community Preview ─────────────────────────────────────────────

class _SupabaseCommunityPreview extends StatefulWidget {
  const _SupabaseCommunityPreview({super.key});

  @override
  State<_SupabaseCommunityPreview> createState() =>
      _SupabaseCommunityPreviewState();
}

class _SupabaseCommunityPreviewState extends State<_SupabaseCommunityPreview> {
  final _groupRepo = const SupabaseGroupsRepository();
  List<Map<String, dynamic>> _groups = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void refresh() => _load();

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final groups = await _groupRepo.loadGroups();
      if (mounted) {
        setState(() {
          // just show top 2 on home
          _groups = groups.take(2).toList();
          _error = null;
        });
      }
    } catch (e) {
      debugPrint('Community preview load error: $e');
      if (mounted) {
        setState(() => _error = e.toString());
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _groups.isEmpty) {
      return const GlassCard(child: LoadingIndicator());
    }

    if (_error != null && _groups.isEmpty) {
      return GlassCard(
        child: ErrorRetryWidget(
          message: 'Communities Error: $_error',
          onRetry: _load,
        ),
      );
    }

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: 'Trending Communities',
            actionText: 'See all',
          ),
          const SizedBox(height: 12),
          if (_groups.isEmpty)
            const Text('No groups found. Start your own! 🏁')
          else
            ...List.generate(_groups.length, (index) {
              final group = _groups[index];
              final name = group['name'] as String? ?? 'Group';
              final members = group['member_count'] ?? 0;
              final city = group['city'] ?? '';
              final meta = [
                '$members members',
                if (city.isNotEmpty) '📍 $city',
              ].join(' · ');

              return Padding(
                padding: EdgeInsets.only(
                  bottom: index == _groups.length - 1 ? 0 : 10,
                ),
                child: CommunityTile(
                  name: name,
                  members: meta,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => GroupDetailsScreen(group: group),
                      ),
                    ).then((_) => _load());
                  },
                ),
              );
            }),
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
