import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ProfileBootstrapper extends StatefulWidget {
  const ProfileBootstrapper({
    super.key,
    required this.user,
    required this.child,
  });

  final User user;
  final Widget child;

  @override
  State<ProfileBootstrapper> createState() => _ProfileBootstrapperState();
}

class _ProfileBootstrapperState extends State<ProfileBootstrapper> {
  @override
  void initState() {
    super.initState();
    _ensureProfile();
  }

  @override
  void didUpdateWidget(covariant ProfileBootstrapper oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.user.id != widget.user.id) {
      _ensureProfile();
    }
  }

  Future<void> _ensureProfile() async {
    final client = Supabase.instance.client;
    final email = widget.user.email ?? '';
    final username = email.contains('@') ? email.split('@').first : 'rider';

    try {
      await client.from('profiles').upsert(
        {
          'id': widget.user.id,
          'username': username,
          'city': 'Unknown',
          'riding_style': 'Touring',
        },
        onConflict: 'id',
      );
    } catch (_) {
      // Keep app usable if schema is not created yet.
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
