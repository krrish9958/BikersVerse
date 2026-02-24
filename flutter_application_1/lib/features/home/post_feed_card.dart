import 'package:flutter/material.dart';
import 'package:flutter_application_1/data/repositories/supabase_feed_repository.dart';
import 'package:flutter_application_1/shared/widgets/app_widgets.dart';

/// Live post feed card backed by Supabase.
class PostFeedCard extends StatefulWidget {
  const PostFeedCard({super.key});

  @override
  State<PostFeedCard> createState() => PostFeedCardState();
}

class PostFeedCardState extends State<PostFeedCard> {
  final _repo = const SupabaseFeedRepository();
  List<Map<String, dynamic>> _posts = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final posts = await _repo.loadPosts();
      if (mounted) setState(() => _posts = posts);
    } catch (_) {
      // keep empty list on error
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Called externally after a new post is created to refresh.
  void refresh() => _load();

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(title: 'Rider Feed'),
          const SizedBox(height: 12),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else if (_posts.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'No posts yet. Be the first to share something!',
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: Colors.black54),
              ),
            )
          else
            ...List.generate(_posts.length, (i) {
              final post = _posts[i];
              return Padding(
                padding: EdgeInsets.only(
                  bottom: i == _posts.length - 1 ? 0 : 12,
                ),
                child: _PostTile(post: post),
              );
            }),
        ],
      ),
    );
  }
}

class _PostTile extends StatelessWidget {
  const _PostTile({required this.post});
  final Map<String, dynamic> post;

  @override
  Widget build(BuildContext context) {
    final profile = post['profiles'] as Map<String, dynamic>?;
    final username = (profile?['username'] as String?) ?? 'rider';
    final content = post['content'] as String? ?? '';
    final imageUrl = post['image_url'] as String?;
    final createdAt = post['created_at'] as String? ?? '';

    // Relative time formatting
    String timeLabel = '';
    try {
      final date = DateTime.parse(createdAt);
      final diff = DateTime.now().difference(date);
      if (diff.inMinutes < 60) {
        timeLabel = '${diff.inMinutes}m';
      } else if (diff.inHours < 24) {
        timeLabel = '${diff.inHours}h';
      } else {
        timeLabel = '${diff.inDays}d';
      }
    } catch (_) {}

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.black.withValues(alpha: 0.08)),
        color: const Color(0xFFF7F4EE).withValues(alpha: 0.82),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _PostAvatar(username: username, avatarUrl: profile?['avatar_url']),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      username,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      timeLabel,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontSize: 11,
                        color: Colors.black38,
                      ),
                    ),
                  ],
                ),
                if (content.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(content, style: Theme.of(context).textTheme.bodyMedium),
                ],
                if (imageUrl != null && imageUrl.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.network(
                      imageUrl,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PostAvatar extends StatelessWidget {
  const _PostAvatar({required this.username, this.avatarUrl});
  final String username;
  final String? avatarUrl;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: const Color(0xFF1F1F1F),
        shape: BoxShape.circle,
        image: (avatarUrl != null && avatarUrl!.isNotEmpty)
            ? DecorationImage(
                image: NetworkImage(avatarUrl!),
                fit: BoxFit.cover,
              )
            : null,
      ),
      alignment: Alignment.center,
      child: (avatarUrl == null || avatarUrl!.isEmpty)
          ? Text(
              username.isNotEmpty ? username[0].toUpperCase() : 'R',
              style: const TextStyle(
                color: Color(0xFFF2EFE8),
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            )
          : null,
    );
  }
}
