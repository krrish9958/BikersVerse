import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_application_1/app/supabase_bootstrap.dart';
import 'package:flutter_application_1/data/repositories/mock_repositories.dart';
import 'package:flutter_application_1/data/repositories/supabase_garage_repository.dart';
import 'package:flutter_application_1/data/repositories/supabase_storage_repository.dart';
import 'package:flutter_application_1/features/profile/add_bike_sheet.dart';
import 'package:flutter_application_1/shared/widgets/app_widgets.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ProfileTabContent extends StatefulWidget {
  const ProfileTabContent({
    super.key,
    required this.contentBottomPadding,
    this.repository = const MockProfileRepository(),
  });

  final double contentBottomPadding;
  final ProfileRepository repository;

  @override
  State<ProfileTabContent> createState() => _ProfileTabContentState();
}

class _ProfileTabContentState extends State<ProfileTabContent>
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
                ? const _SupabaseProfileCard()
                : GlassCard(
                    child: _MockProfileDisplay(repository: widget.repository),
                  ),
            const SizedBox(height: 18),
            SupabaseBootstrap.isConfigured
                ? const _SupabaseGarageCard()
                : GlassCard(
                    child: _MockGarageCard(repository: widget.repository),
                  ),
          ],
        ),
      ),
    );
  }
}

// ── Supabase Profile Card (View + Edit modes) ────────────────────────────────

class _SupabaseProfileCard extends StatefulWidget {
  const _SupabaseProfileCard();

  @override
  State<_SupabaseProfileCard> createState() => _SupabaseProfileCardState();
}

class _SupabaseProfileCardState extends State<_SupabaseProfileCard> {
  final _usernameController = TextEditingController();
  final _cityController = TextEditingController();
  final _styleController = TextEditingController();
  final _bioController = TextEditingController();

  bool _loading = true;
  bool _saving = false;
  bool _editing = false;
  String? _error;
  String _displayUsername = '';
  String _displayCity = '';
  String _displayStyle = '';
  String _displayBio = '';
  String? _avatarUrl;

  // Stats
  int _ridesCount = 0;
  int _groupsCount = 0;
  int _postsCount = 0;

  final _storageRepo = const SupabaseStorageRepository();

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _cityController.dispose();
    _styleController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final client = Supabase.instance.client;
      final user = client.auth.currentUser;
      if (user == null) {
        setState(() => _error = 'No user logged in');
        return;
      }

      final profileFuture = client
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle()
          .timeout(const Duration(seconds: 15));

      final ridesFuture = client
          .from('rides')
          .select('id')
          .eq('creator_id', user.id)
          .count(CountOption.exact)
          .timeout(const Duration(seconds: 15));

      final groupsFuture = client
          .from('group_members')
          .select('group_id')
          .eq('user_id', user.id)
          .count(CountOption.exact)
          .timeout(const Duration(seconds: 15));

      final postsFuture = client
          .from('posts')
          .select('id')
          .eq('user_id', user.id)
          .count(CountOption.exact)
          .timeout(const Duration(seconds: 15));

      final results = await Future.wait([
        profileFuture,
        ridesFuture,
        groupsFuture,
        postsFuture,
      ]);

      final data = results[0] as Map<String, dynamic>?;
      final username =
          (data?['username'] as String?) ??
          (user.email?.split('@').first ?? 'rider');
      final city = (data?['city'] as String?) ?? '';
      final style = (data?['riding_style'] as String?) ?? '';
      final bio = (data?['bio'] as String?) ?? '';
      final avatarUrl = data?['avatar_url'] as String?;

      _usernameController.text = username;
      _cityController.text = city;
      _styleController.text = style;
      _bioController.text = bio;

      if (mounted) {
        setState(() {
          _displayUsername = username;
          _displayCity = city;
          _displayStyle = style;
          _displayBio = bio;
          _avatarUrl = avatarUrl;
          _ridesCount = (results[1] as PostgrestResponse).count;
          _groupsCount = (results[2] as PostgrestResponse).count;
          _postsCount = (results[3] as PostgrestResponse).count;
          _error = null;
        });
      }
    } catch (e) {
      debugPrint('Profile load error: $e');
      if (mounted) {
        setState(() => _error = e.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _showAvatarPickerSource() async {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFFF2EFE8),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_rounded),
              title: const Text('Pick from Gallery'),
              onTap: () {
                Navigator.pop(context);
                _pickAndUploadAvatar(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_rounded),
              title: const Text('Take a Photo'),
              onTap: () {
                Navigator.pop(context);
                _pickAndUploadAvatar(ImageSource.camera);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickAndUploadAvatar(ImageSource source) async {
    final picker = ImagePicker();
    final XFile? image = await picker.pickImage(
      source: source,
      maxWidth: 400,
      imageQuality: 70,
    );
    if (image == null) return;

    setState(() => _saving = true);
    try {
      final url = await _storageRepo.uploadImage(
        file: File(image.path),
        bucket: 'avatars',
      );

      final client = Supabase.instance.client;
      final user = client.auth.currentUser;
      await client
          .from('profiles')
          .update({'avatar_url': url})
          .eq('id', user!.id);

      if (mounted) {
        setState(() => _avatarUrl = url);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Avatar updated!')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Upload failed: $e')));
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _saveProfile() async {
    FocusScope.of(context).unfocus();
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) return;

    setState(() => _saving = true);
    try {
      await client
          .from('profiles')
          .upsert({
            'id': user.id,
            'username': _usernameController.text.trim(),
            'city': _cityController.text.trim(),
            'riding_style': _styleController.text.trim(),
            'bio': _bioController.text.trim(),
          }, onConflict: 'id')
          .timeout(const Duration(seconds: 15));

      if (mounted) {
        setState(() {
          _displayUsername = _usernameController.text.trim();
          _displayCity = _cityController.text.trim();
          _displayStyle = _styleController.text.trim();
          _displayBio = _bioController.text.trim();
          _editing = false;
        });
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Profile saved ✓')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Save failed: $e')));
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const GlassCard(child: LoadingIndicator());
    }

    if (_error != null) {
      return GlassCard(
        child: ErrorRetryWidget(
          message: 'Profile Error: $_error',
          onRetry: _loadProfile,
        ),
      );
    }

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: _saving ? null : _showAvatarPickerSource,
                child: Stack(
                  children: [
                    _AvatarCircle(
                      name: _displayUsername,
                      avatarUrl: _avatarUrl,
                    ),
                    if (_saving)
                      const Positioned.fill(
                        child: Center(
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: const BoxDecoration(
                          color: Color(0xFF1F1F1F),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.camera_alt,
                          size: 12,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _displayUsername.isEmpty ? 'Rider' : _displayUsername,
                      style: Theme.of(
                        context,
                      ).textTheme.titleMedium?.copyWith(fontSize: 18),
                    ),
                    if (_displayCity.isNotEmpty || _displayStyle.isNotEmpty)
                      Text(
                        [
                          _displayCity,
                          _displayStyle,
                        ].where((s) => s.isNotEmpty).join(' · '),
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.black54,
                          fontSize: 13,
                        ),
                      ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () => setState(() => _editing = !_editing),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF7F4EE),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Colors.black.withValues(alpha: 0.12),
                    ),
                  ),
                  child: Text(
                    _editing ? 'Cancel' : 'Edit',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (!_editing && _displayBio.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF1F1F1F).withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.black.withValues(alpha: 0.05)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.format_quote_rounded,
                    color: Colors.black26,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _displayBio,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontStyle: FontStyle.italic,
                        height: 1.4,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (!_editing) ...[
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                StatPill(label: 'Rides', value: '$_ridesCount'),
                StatPill(label: 'Groups', value: '$_groupsCount'),
                StatPill(label: 'Posts', value: '$_postsCount'),
              ],
            ),
          ],
          if (!_editing && _displayStyle.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                if (_displayCity.isNotEmpty) MetaPill(text: '📍 $_displayCity'),
                MetaPill(text: '🏍️ $_displayStyle'),
              ],
            ),
          ],
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            child: _editing
                ? Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Column(
                      children: [
                        _field(_usernameController, 'Username'),
                        const SizedBox(height: 10),
                        _field(_cityController, 'City'),
                        const SizedBox(height: 10),
                        _field(
                          _styleController,
                          'Riding Style',
                          hint: 'Touring, Sports, Off-road...',
                        ),
                        const SizedBox(height: 10),
                        _field(
                          _bioController,
                          'Bio',
                          hint: 'Tell your story...',
                          maxLines: 3,
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: _saving ? null : _saveProfile,
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF1F1F1F),
                              foregroundColor: const Color(0xFFF2EFE8),
                              minimumSize: const Size.fromHeight(44),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: Text(_saving ? 'Saving...' : 'Save Profile'),
                          ),
                        ),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () async {
                await Supabase.instance.client.auth.signOut();
              },
              child: const Text('Sign Out'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _field(
    TextEditingController ctrl,
    String label, {
    String? hint,
    int maxLines = 1,
  }) {
    return TextField(
      controller: ctrl,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        border: const OutlineInputBorder(),
      ),
    );
  }
}

class _AvatarCircle extends StatelessWidget {
  const _AvatarCircle({required this.name, this.avatarUrl});
  final String name;
  final String? avatarUrl;

  String get _initials {
    final parts = name.trim().split(' ');
    if (parts.isEmpty || parts.first.isEmpty) return 'R';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: avatarUrl == null
            ? const LinearGradient(
                colors: [Color(0xFF1A1A1A), Color(0xFF3A3A3A)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        image: avatarUrl != null
            ? DecorationImage(
                image: NetworkImage(avatarUrl!),
                fit: BoxFit.cover,
              )
            : null,
      ),
      alignment: Alignment.center,
      child: avatarUrl == null
          ? Text(
              _initials,
              style: const TextStyle(
                color: Color(0xFFF2EFE8),
                fontSize: 20,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
              ),
            )
          : null,
    );
  }
}

class _SupabaseGarageCard extends StatefulWidget {
  const _SupabaseGarageCard();

  @override
  State<_SupabaseGarageCard> createState() => _SupabaseGarageCardState();
}

class _SupabaseGarageCardState extends State<_SupabaseGarageCard> {
  final _repo = const SupabaseGarageRepository();
  List<Map<String, dynamic>> _bikes = [];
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
      final bikes = await _repo.loadBikes();
      if (mounted) {
        setState(() {
          _bikes = bikes;
          _error = null;
        });
      }
    } catch (e) {
      debugPrint('Garage load error: $e');
      if (mounted) {
        setState(() => _error = e.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'My Garage',
            actionText: '+ Add bike',
            onAction: () => showAddBikeSheet(context, onAdded: _load),
          ),
          const SizedBox(height: 12),
          if (_loading)
            const LoadingIndicator()
          else if (_error != null)
            ErrorRetryWidget(message: 'Garage Error: $_error', onRetry: _load)
          else if (_bikes.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'No bikes yet. Add your first ride! 🏍️',
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: Colors.black54),
              ),
            )
          else
            ...List.generate(_bikes.length, (i) {
              final bike = _bikes[i];
              final name = bike['name'] as String? ?? '';
              final year = bike['year'] as int?;
              final cc = bike['cc'] as int?;
              final mods = bike['mods'] as String?;
              final parts = [
                if (year != null) '$year',
                if (cc != null) '${cc}cc',
                if (mods != null && mods.isNotEmpty) mods,
              ];
              final meta = parts.isEmpty ? 'No details' : parts.join(' · ');
              return Padding(
                padding: EdgeInsets.only(
                  bottom: i == _bikes.length - 1 ? 0 : 10,
                ),
                child: RideTile(title: name, meta: meta),
              );
            }),
        ],
      ),
    );
  }
}

class _MockProfileDisplay extends StatelessWidget {
  const _MockProfileDisplay({required this.repository});
  final ProfileRepository repository;

  @override
  Widget build(BuildContext context) {
    final profile = repository.profile();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _AvatarCircle(name: profile.name),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    profile.name,
                    style: Theme.of(
                      context,
                    ).textTheme.titleMedium?.copyWith(fontSize: 18),
                  ),
                  Text(
                    profile.locationStyle,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.black54,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            StatPill(label: 'Rides', value: '${profile.ridesCount}'),
            StatPill(label: 'Groups', value: '${profile.groupsCount}'),
            StatPill(label: 'Posts', value: '${profile.postsCount}'),
          ],
        ),
      ],
    );
  }
}

class _MockGarageCard extends StatelessWidget {
  const _MockGarageCard({required this.repository});
  final ProfileRepository repository;

  @override
  Widget build(BuildContext context) {
    final bikes = repository.garage();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'My Garage', actionText: '+ Add bike'),
        const SizedBox(height: 12),
        ...bikes.map(
          (bike) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: RideTile(title: bike.name, meta: bike.meta),
          ),
        ),
      ],
    );
  }
}
