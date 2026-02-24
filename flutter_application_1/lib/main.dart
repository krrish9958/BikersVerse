import 'package:flutter/material.dart';
import 'package:flutter_application_1/app/app_entry.dart';
import 'package:flutter_application_1/app/supabase_bootstrap.dart';
import 'package:flutter_application_1/app/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseBootstrap.initialize();
  runApp(const BikerApp());
}

class BikerApp extends StatelessWidget {
  const BikerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Biker Social',
      theme: AppTheme.theme,
      home: const AppEntry(),
    );
  }
}
