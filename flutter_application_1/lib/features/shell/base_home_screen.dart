import 'package:flutter/material.dart';
import 'package:flutter_application_1/features/groups/groups_tab.dart';
import 'package:flutter_application_1/features/home/home_tab.dart';
import 'package:flutter_application_1/features/profile/profile_tab.dart';
import 'package:flutter_application_1/features/rides/rides_tab.dart';
import 'package:flutter_application_1/shared/widgets/app_widgets.dart';

class BaseHomeScreen extends StatefulWidget {
  const BaseHomeScreen({super.key});

  @override
  State<BaseHomeScreen> createState() => _BaseHomeScreenState();
}

class _BaseHomeScreenState extends State<BaseHomeScreen> {
  int _currentTab = 0;

  final _tabTitles = const ['Home', 'Groups', 'Plan Ride', 'Profile'];

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;
    final contentBottomPadding = bottomInset + 112;

    return Scaffold(
      body: Stack(
        children: [
          const BackdropPattern(),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              child: Column(
                children: [
                  TopBar(title: _tabTitles[_currentTab]),
                  const SizedBox(height: 20),
                  Expanded(
                    child: IndexedStack(
                      index: _currentTab,
                      children: [
                        HomeTabContent(
                          contentBottomPadding: contentBottomPadding,
                        ),
                        GroupsTabContent(
                          contentBottomPadding: contentBottomPadding,
                        ),
                        RidesTabContent(
                          contentBottomPadding: contentBottomPadding,
                        ),
                        ProfileTabContent(
                          contentBottomPadding: contentBottomPadding,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: SafeArea(
              top: false,
              minimum: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: BottomNavBar(
                currentIndex: _currentTab,
                onTap: (index) => setState(() => _currentTab = index),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
