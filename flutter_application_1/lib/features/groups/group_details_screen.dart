import 'package:flutter/material.dart';
import 'package:flutter_application_1/data/repositories/supabase_groups_repository.dart';
import 'package:flutter_application_1/data/repositories/supabase_rides_repository.dart';
import 'package:flutter_application_1/features/rides/create_ride_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';

class GroupDetailsScreen extends StatefulWidget {
  const GroupDetailsScreen({super.key, required this.group});
  final Map<String, dynamic> group;

  @override
  State<GroupDetailsScreen> createState() => _GroupDetailsScreenState();
}

class _GroupDetailsScreenState extends State<GroupDetailsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _messageController = TextEditingController();
  final _repo = const SupabaseGroupsRepository();
  final _ridesRepo = const SupabaseRidesRepository();
  final _userId = Supabase.instance.client.auth.currentUser?.id;

  List<Map<String, dynamic>> _groupRides = [];
  bool _ridesLoading = true;
  final Set<String> _joinedRideIds = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadRides();
  }

  Future<void> _loadRides() async {
    setState(() => _ridesLoading = true);
    try {
      final rides = await _ridesRepo.loadGroupRides(widget.group['id']);
      if (mounted) {
        setState(() {
          _groupRides = rides;
          _ridesLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading group rides: $e');
      if (mounted) setState(() => _ridesLoading = false);
    }
  }

  Future<void> _joinRide(String rideId) async {
    try {
      await _ridesRepo.joinRide(rideId);
      setState(() => _joinedRideIds.add(rideId));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Joined the group ride! 🏍️')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not join ride: $e')));
      }
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  bool get _isAdmin => widget.group['creator_id'] == _userId;

  Future<void> _deleteGroup() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Group?'),
        content: const Text(
          'This action cannot be undone. All messages and ride history will be deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _repo.deleteGroup(widget.group['id']);
        if (mounted) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Group "${widget.group['name']}" deleted')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Failed to delete group: $e')));
        }
      }
    }
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    final content = text;
    _messageController.clear();

    try {
      await _repo.sendMessage(widget.group['id'], content);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to send message: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final groupName = widget.group['name'] as String? ?? 'Group';
    final city = widget.group['city'] as String? ?? '';
    final category = widget.group['category'] as String? ?? '';
    final memberCount = widget.group['member_count'] ?? 0;

    return Scaffold(
      backgroundColor: const Color(0xFFF2EFE8),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Colors.black,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          groupName,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          if (_isAdmin)
            IconButton(
              icon: const Icon(
                Icons.delete_outline_rounded,
                color: Colors.redAccent,
              ),
              onPressed: _deleteGroup,
            ),
        ],
      ),
      body: Column(
        children: [
          // Group Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        category,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (city.isNotEmpty)
                      Text(
                        '📍 $city',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.black54,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '$memberCount Members · Created by ${_isAdmin ? "You" : "Admin"}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.black54,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          TabBar(
            controller: _tabController,
            indicatorColor: const Color(0xFF1F1F1F),
            labelColor: const Color(0xFF1F1F1F),
            unselectedLabelColor: Colors.black38,
            tabs: const [
              Tab(text: 'Chat'),
              Tab(text: 'Rides'),
            ],
          ),

          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // Chat Tab
                _buildChatTab(),
                // Rides Tab
                _buildRidesTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChatTab() {
    return Column(
      children: [
        Expanded(
          child: StreamBuilder<List<Map<String, dynamic>>>(
            stream: _repo.streamMessages(widget.group['id']),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(child: Text('Error: ${snapshot.error}'));
              }
              final messages = snapshot.data ?? [];
              if (messages.isEmpty) {
                return const Center(child: Text('No messages yet. Say hi! 👋'));
              }
              return ListView.builder(
                padding: const EdgeInsets.all(16),
                reverse: false, // We want newest at bottom
                itemCount: messages.length,
                itemBuilder: (context, index) {
                  final msg = messages[index];
                  final isMe = msg['user_id'] == _userId;
                  return _ChatBubble(message: msg, isMe: isMe);
                },
              );
            },
          ),
        ),
        _buildMessageInput(),
      ],
    );
  }

  Widget _buildMessageInput() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFFF2EFE8),
                borderRadius: BorderRadius.circular(24),
              ),
              child: TextField(
                controller: _messageController,
                decoration: const InputDecoration(
                  hintText: 'Type a message...',
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                ),
                onSubmitted: (_) => _sendMessage(),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            onPressed: _sendMessage,
            icon: const Icon(Icons.send_rounded),
            style: IconButton.styleFrom(
              backgroundColor: const Color(0xFF1F1F1F),
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRidesTab() {
    if (_ridesLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_groupRides.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.route_rounded, size: 64, color: Colors.black12),
            const SizedBox(height: 16),
            const Text('No group rides planned yet'),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () async {
                final success = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        CreateRideScreen(groupId: widget.group['id']),
                  ),
                );
                if (success == true) _loadRides();
              },
              icon: const Icon(Icons.add),
              label: const Text('Schedule a Ride'),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF1F1F1F),
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(24),
      itemCount: _groupRides.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Upcoming Rides',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                TextButton.icon(
                  onPressed: () async {
                    final success = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            CreateRideScreen(groupId: widget.group['id']),
                      ),
                    );
                    if (success == true) _loadRides();
                  },
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Schedule'),
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF1F1F1F),
                  ),
                ),
              ],
            ),
          );
        }

        final ride = _groupRides[index - 1];
        final id = ride['id'] as String;
        final title = ride['title'] as String? ?? 'Untitled Ride';
        final route = ride['route'] as String? ?? '';
        final dateTimeStr = ride['date_time'] as String? ?? '';
        final maxRiders = ride['max_riders'] as int? ?? 20;

        final participants = ride['ride_participants'] as List? ?? [];
        final joinedCount = participants.isNotEmpty
            ? (participants[0]['count'] as int? ?? 0)
            : 0;

        final date = DateTime.tryParse(dateTimeStr) ?? DateTime.now();
        final formattedDate = DateFormat('EEE, MMM d · h:mm a').format(date);

        final meta =
            '$route  ·  $joinedCount/$maxRiders riders  ·  $formattedDate';

        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _GroupRideTile(
            title: title,
            meta: meta,
            onJoin: _joinedRideIds.contains(id) ? null : () => _joinRide(id),
          ),
        );
      },
    );
  }
}

class _GroupRideTile extends StatelessWidget {
  const _GroupRideTile({required this.title, required this.meta, this.onJoin});
  final String title;
  final String meta;
  final VoidCallback? onJoin;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(
            meta,
            style: const TextStyle(color: Colors.black54, fontSize: 12),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: onJoin == null
                ? OutlinedButton(onPressed: null, child: const Text('Joined ✓'))
                : FilledButton(
                    onPressed: onJoin,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF1F1F1F),
                    ),
                    child: const Text('Join Ride'),
                  ),
          ),
        ],
      ),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({required this.message, required this.isMe});
  final Map<String, dynamic> message;
  final bool isMe;

  @override
  Widget build(BuildContext context) {
    final content = message['content'] as String? ?? '';
    final createdAt = message['created_at'] != null
        ? DateTime.parse(message['created_at'])
        : DateTime.now();
    final timeStr = DateFormat('h:mm a').format(createdAt);

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isMe ? const Color(0xFF1F1F1F) : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isMe ? 16 : 0),
            bottomRight: Radius.circular(isMe ? 0 : 16),
          ),
          boxShadow: [
            if (!isMe)
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
          ],
        ),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              content,
              style: TextStyle(
                color: isMe ? Colors.white : Colors.black87,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              timeStr,
              style: TextStyle(
                color: isMe ? Colors.white70 : Colors.black38,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
