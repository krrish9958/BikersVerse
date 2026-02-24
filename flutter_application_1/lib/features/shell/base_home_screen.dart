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
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      switchInCurve: Curves.easeOut,
                      switchOutCurve: Curves.easeIn,
                      child: _TabContent(
                        key: ValueKey(_currentTab),
                        tabIndex: _currentTab,
                        contentBottomPadding: contentBottomPadding,
                      ),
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

class _TabContent extends StatelessWidget {
  const _TabContent({
    super.key,
    required this.tabIndex,
    required this.contentBottomPadding,
  });

  final int tabIndex;
  final double contentBottomPadding;

  @override
  Widget build(BuildContext context) {
    switch (tabIndex) {
      case 1:
        return GroupsTabContent(contentBottomPadding: contentBottomPadding);
      case 2:
        return RidesTabContent(contentBottomPadding: contentBottomPadding);
      case 3:
        return ProfileTabContent(contentBottomPadding: contentBottomPadding);
      default:
        return HomeTabContent(contentBottomPadding: contentBottomPadding);
    }
  }
}
