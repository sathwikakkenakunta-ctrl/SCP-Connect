import 'package:flutter/material.dart';

import '../core/services/update_checker.dart';
import '../features/analytics/analytics_screen.dart';
import '../features/calendar/screens/personal_calendar_screen.dart';
import '../features/dashboard/screens/dashboard_screen.dart';
import '../features/updates/screens/updates_screen.dart';
import 'bottom_nav_bar.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation>
    with UpdateCheckerMixin {
  int currentIndex = 0;

  late final List<Widget> pages = [
    const DashboardScreen(),
    const PersonalCalendarScreen(),
    const AnalyticsScreen(),
    const UpdatesScreen(),
  ];

  void _selectTab(int index) {
    setState(() {
      currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: currentIndex, children: pages),
      bottomNavigationBar: BottomNavBar(
        currentIndex: currentIndex,
        onTap: _selectTab,
      ),
    );
  }
}
