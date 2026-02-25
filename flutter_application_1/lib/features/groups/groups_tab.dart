import 'package:flutter/material.dart';
import 'package:flutter_application_1/app/supabase_bootstrap.dart';
import 'package:flutter_application_1/data/repositories/mock_repositories.dart';
import 'package:flutter_application_1/data/repositories/supabase_groups_repository.dart';
import 'package:flutter_application_1/features/groups/create_group_sheet.dart';
import 'package:flutter_application_1/features/groups/group_details_screen.dart';
import 'package:flutter_application_1/shared/widgets/app_widgets.dart';

class GroupsTabContent extends StatefulWidget {
  const GroupsTabContent({
    super.key,
    required this.contentBottomPadding,
    this.repository = const MockGroupsRepository(),
  });

  final double contentBottomPadding;
  final GroupsRepository repository;

  @override
  State<GroupsTabContent> createState() => _GroupsTabContentState();
}

class _GroupsTabContentState extends State<GroupsTabContent>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return SingleChildScrollView(
      child: Padding(
        padding: EdgeInsets.only(bottom: widget.contentBottomPadding),
        child: Column(
          children: [
            SupabaseBootstrap.isConfigured
                ? const _SupabaseGroupsHighlights()
                : GlassCard(
                    child: GroupsHighlightsCard(repository: widget.repository),
                  ),
            const SizedBox(height: 18),
            SupabaseBootstrap.isConfigured
                ? const _SupabaseGroupsList()
                : GlassCard(
                    child: GroupsListCard(repository: widget.repository),
                  ),
          ],
        ),
      ),
    );
  }
}

// ── Supabase Groups Highlights (Categories) ───────────────────────────────────

class _SupabaseGroupsHighlights extends StatelessWidget {
  const _SupabaseGroupsHighlights();

  @override
  Widget build(BuildContext context) {
    final tags = ['Touring', 'Sports', 'Off-road', 'City', 'Vintage'];
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(title: 'Discover Groups'),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: tags.map((tag) => MetaPill(text: tag)).toList(),
          ),
        ],
      ),
    );
  }
}

// ── Supabase Groups List ──────────────────────────────────────────────────────

class _SupabaseGroupsList extends StatefulWidget {
  const _SupabaseGroupsList();

  @override
  State<_SupabaseGroupsList> createState() => _SupabaseGroupsListState();
}

class _SupabaseGroupsListState extends State<_SupabaseGroupsList> {
  final _repo = const SupabaseGroupsRepository();
  List<Map<String, dynamic>> _groups = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final groups = await _repo.loadGroups();
      if (mounted) {
        setState(() {
          _groups = groups;
          _error = null;
        });
      }
    } catch (e) {
      debugPrint('Groups load error: $e');
      if (mounted) {
        setState(() => _error = e.toString());
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Column(
        children: [
          SectionHeader(
            title: 'Popular Near You',
            actionText: '+ Start Group',
            onAction: () => showCreateGroupSheet(context, onCreated: _load),
          ),
          const SizedBox(height: 12),
          if (_loading)
            const LoadingIndicator()
          else if (_error != null)
            ErrorRetryWidget(message: 'Groups Error: $_error', onRetry: _load)
          else if (_groups.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Text('No groups found yet. Be the first to start one! 🏁'),
            )
          else
            ...List.generate(_groups.length, (index) {
              final group = _groups[index];
              final members = group['member_count'] ?? 0;
              final category = group['category'] ?? 'General';
              final city = group['city'] ?? '';
              final meta = [
                '$members members',
                if (city.isNotEmpty) '📍 $city',
                category,
              ].join(' · ');

              return Padding(
                padding: EdgeInsets.only(
                  bottom: index == _groups.length - 1 ? 0 : 10,
                ),
                child: CommunityTile(
                  name: group['name'] as String,
                  members: meta,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => GroupDetailsScreen(group: group),
                      ),
                    ).then(
                      (_) => _load(),
                    ); // Refresh on return in case of deletion
                  },
                ),
              );
            }),
        ],
      ),
    );
  }
}

// ── Mock Fallbacks ────────────────────────────────────────────────────────────

class GroupsHighlightsCard extends StatelessWidget {
  const GroupsHighlightsCard({super.key, required this.repository});
  final GroupsRepository repository;

  @override
  Widget build(BuildContext context) {
    final tags = repository.discoverTags();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Discover Groups'),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: tags.map((tag) => MetaPill(text: tag)).toList(),
        ),
      ],
    );
  }
}

class GroupsListCard extends StatelessWidget {
  const GroupsListCard({super.key, required this.repository});
  final GroupsRepository repository;

  @override
  Widget build(BuildContext context) {
    final groups = repository.popularGroups();
    return Column(
      children: [
        const SectionHeader(title: 'Popular Near You', actionText: 'See all'),
        const SizedBox(height: 12),
        ...List.generate(groups.length, (index) {
          final group = groups[index];
          return Padding(
            padding: EdgeInsets.only(
              bottom: index == groups.length - 1 ? 0 : 10,
            ),
            child: CommunityTile(name: group.name, members: group.membersLabel),
          );
        }),
      ],
    );
  }
}
