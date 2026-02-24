import 'package:flutter/material.dart';
import 'package:flutter_application_1/app/supabase_bootstrap.dart';
import 'package:flutter_application_1/app/supabase_profile_bootstrap.dart';
import 'package:flutter_application_1/features/auth/auth_screen.dart';
import 'package:flutter_application_1/features/shell/base_home_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AppEntry extends StatelessWidget {
  const AppEntry({super.key});

  @override
  Widget build(BuildContext context) {
    if (!SupabaseBootstrap.isConfigured) {
      return const BaseHomeScreen();
    }

    final client = Supabase.instance.client;
    return StreamBuilder<AuthState>(
      stream: client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        final session = snapshot.data?.session ?? client.auth.currentSession;

        if (session == null) {
          return const AuthScreen();
        }

        return ProfileBootstrapper(
          user: session.user,
          child: const BaseHomeScreen(),
        );
      },
    );
  }
}
