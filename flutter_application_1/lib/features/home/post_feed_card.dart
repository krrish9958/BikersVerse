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
      final posts = await _repo.loadPosts();
      if (mounted) {
        setState(() {
          _posts = posts;
          _error = null;
        });
      }
    } catch (e) {
      debugPrint('Feed load error: $e');
      if (mounted) {
        setState(() => _error = e.toString());
      }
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
            const LoadingIndicator()
          else if (_error != null)
            ErrorRetryWidget(message: 'Feed Error: $_error', onRetry: _load)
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
    final username = (profile?['username'] as String?) ?? 'Rider';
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
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
        color: Colors.white.withValues(alpha: 0.65),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _PostAvatar(
                username: username,
                avatarUrl: profile?['avatar_url'],
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      username,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      timeLabel.isEmpty ? 'Just now' : '$timeLabel ago',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontSize: 11,
                        color: Colors.black45,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () {},
                icon: const Icon(Icons.more_horiz_rounded, size: 20),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          if (content.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              content,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(fontSize: 14, height: 1.4),
            ),
          ],
          if (imageUrl != null && imageUrl.isNotEmpty) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                imageUrl,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  height: 100,
                  color: Colors.black12,
                  child: const Center(child: Icon(Icons.broken_image_rounded)),
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              _SocialAction(
                icon: Icons.favorite_border_rounded,
                label: '12',
                onTap: () {},
              ),
              const SizedBox(width: 16),
              _SocialAction(
                icon: Icons.chat_bubble_outline_rounded,
                label: '4',
                onTap: () {},
              ),
              const Spacer(),
              _SocialAction(icon: Icons.share_outlined, onTap: () {}),
            ],
          ),
        ],
      ),
    );
  }
}

class _SocialAction extends StatelessWidget {
  const _SocialAction({required this.icon, this.label, required this.onTap});
  final IconData icon;
  final String? label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: Colors.black54),
          if (label != null) ...[
            const SizedBox(width: 4),
            Text(
              label!,
              style: const TextStyle(fontSize: 12, color: Colors.black54),
            ),
          ],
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
