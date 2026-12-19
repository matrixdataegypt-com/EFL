import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/efl_colors.dart';
import '../../providers/app_providers.dart';

class EflShell extends ConsumerWidget {
  const EflShell({super.key, required this.navigationShell});
  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appSettingsProvider).strings;
    final width = MediaQuery.sizeOf(context).width;
    final isTablet = width >= 600;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (isTablet) {
      return Scaffold(
        body: SafeArea(
          child: Row(
            children: [
              NavigationRail(
                selectedIndex: navigationShell.currentIndex,
                onDestinationSelected: (index) => navigationShell.goBranch(
                  index,
                  initialLocation: index == navigationShell.currentIndex,
                ),
                labelType: NavigationRailLabelType.all,
                backgroundColor: isDark ? EflColors.darkSurface : EflColors.lightSurface,
                selectedIconTheme: IconThemeData(color: isDark ? EflColors.gold : EflColors.red),
                selectedLabelTextStyle: TextStyle(
                  color: isDark ? EflColors.gold : EflColors.red,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
                destinations: [
                  NavigationRailDestination(
                    icon: const Icon(Icons.home_outlined),
                    selectedIcon: const Icon(Icons.home),
                    label: Text(s.navHome),
                  ),
                  NavigationRailDestination(
                    icon: const Icon(Icons.stadium_outlined),
                    selectedIcon: const Icon(Icons.stadium),
                    label: Text(s.navMyTeam),
                  ),
                  NavigationRailDestination(
                    icon: const Icon(Icons.swap_horiz),
                    label: Text(s.navTransfers),
                  ),
                  NavigationRailDestination(
                    icon: const Icon(Icons.leaderboard_outlined),
                    selectedIcon: const Icon(Icons.leaderboard),
                    label: Text(s.navLeagues),
                  ),
                  NavigationRailDestination(
                    icon: const Icon(Icons.person_outline),
                    selectedIcon: const Icon(Icons.person),
                    label: Text(s.navProfile),
                  ),
                ],
              ),
              const VerticalDivider(width: 1),
              Expanded(child: navigationShell),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: Theme.of(context).colorScheme.outline,
              width: 0.8,
            ),
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: navigationShell.currentIndex,
          type: BottomNavigationBarType.fixed,
          selectedFontSize: width < 360 ? 10.5 : 12,
          unselectedFontSize: width < 360 ? 10 : 11,
          onTap: (index) => navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          ),
          items: [
            BottomNavigationBarItem(
              icon: const Icon(Icons.home_outlined),
              activeIcon: const Icon(Icons.home),
              label: s.navHome,
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.stadium_outlined),
              activeIcon: const Icon(Icons.stadium),
              label: s.navMyTeam,
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.swap_horiz),
              label: s.navTransfers,
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.leaderboard_outlined),
              activeIcon: const Icon(Icons.leaderboard),
              label: s.navLeagues,
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.person_outline),
              activeIcon: const Icon(Icons.person),
              label: s.navProfile,
            ),
          ],
        ),
      ),
    );
  }
}
