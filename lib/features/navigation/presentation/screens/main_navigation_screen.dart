import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../demo/data/demo_data_service.dart';
import '../../../guide/presentation/screens/guide_screen.dart';
import '../../../history/presentation/screens/history_screen.dart';
import '../../../progress/presentation/screens/progress_screen.dart';
import '../../../settings/presentation/screens/settings_screen.dart';
import '../../../today/presentation/screens/today_screen.dart';

/// Main navigation shell connecting the 5 primary tabs:
/// Today, History, Progress, Guide and Settings via a clean light navigation bar.
class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen>
    with SingleTickerProviderStateMixin {
  int _currentIndex = 0;

  /// Drives the fade + rise played whenever the visible tab changes.
  late final AnimationController _tabAnimation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 280),
    value: 1,
  );
  late final Animation<double> _tabCurve = CurvedAnimation(
    parent: _tabAnimation,
    curve: Curves.easeOutCubic,
  );

  @override
  void dispose() {
    _tabAnimation.dispose();
    super.dispose();
  }

  // Fresh (non-const) instances so every rebuild — e.g. switching tabs after
  // completing a workout — re-runs each tab's build with current data.
  // Deliberately not const: identical const widgets would skip rebuilding.
  List<Widget> get _screens => [
    // ignore: prefer_const_constructors
    TodayScreen(),
    // ignore: prefer_const_constructors
    HistoryScreen(),
    // ignore: prefer_const_constructors
    ProgressScreen(),
    // ignore: prefer_const_constructors
    GuideScreen(),
    // ignore: prefer_const_constructors
    SettingsScreen(),
  ];

  void _onDestinationSelected(int index) {
    if (index == _currentIndex) return;
    setState(() {
      _currentIndex = index;
    });
    _tabAnimation.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Tabs stay alive in the IndexedStack, so rebuild them from scratch
      // whenever app data is replaced (e.g. backup restored or data cleared in Settings).
      body: ValueListenableBuilder<int>(
        valueListenable: DemoDataService.instance.dataVersion,
        builder: (context, version, _) => FadeTransition(
          opacity: _tabCurve,
          child: SlideTransition(
            position: Tween(
              begin: const Offset(0, 0.015),
              end: Offset.zero,
            ).animate(_tabCurve),
            child: IndexedStack(
              index: _currentIndex,
              children: [
                for (var i = 0; i < _screens.length; i++)
                  KeyedSubtree(
                    key: ValueKey('tab-$i-data-$version'),
                    child: _screens[i],
                  ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border(
            top: BorderSide(color: AppColors.borderSubtle, width: 1),
          ),
          boxShadow: AppTokens.navBarShadow,
        ),
        child: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: _onDestinationSelected,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.fitness_center_outlined),
              selectedIcon: Icon(Icons.fitness_center_rounded),
              label: 'Today',
            ),
            NavigationDestination(
              icon: Icon(Icons.calendar_month_outlined),
              selectedIcon: Icon(Icons.calendar_month_rounded),
              label: 'History',
            ),
            NavigationDestination(
              icon: Icon(Icons.trending_up_outlined),
              selectedIcon: Icon(Icons.trending_up_rounded),
              label: 'Progress',
            ),
            NavigationDestination(
              icon: Icon(Icons.menu_book_outlined),
              selectedIcon: Icon(Icons.menu_book_rounded),
              label: 'Guide',
            ),
            NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings_rounded),
              label: 'Settings',
            ),
          ],
        ),
      ),
    );
  }
}
