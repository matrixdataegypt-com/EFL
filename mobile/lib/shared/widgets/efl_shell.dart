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
                    label: Text(s.tr('Fantasy', 'الفانتازي')),
                  ),
                  NavigationRailDestination(
                    icon: const Icon(Icons.bolt_outlined, color: EflColors.gold),
                    selectedIcon: const Icon(Icons.bolt, color: EflColors.gold),
                    label: Text(s.tr('Arena', 'الأرينا')),
                  ),
                  NavigationRailDestination(
                    icon: const Icon(Icons.sports_soccer_outlined),
                    selectedIcon: const Icon(Icons.sports_soccer),
                    label: Text(s.tr('Matches', 'المباريات')),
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
              label: s.tr('Fantasy', 'الفانتازي'),
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.bolt, color: EflColors.gold),
              activeIcon: const Icon(Icons.bolt, color: EflColors.red),
              label: s.tr('Arena', 'الأرينا'),
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.sports_soccer_outlined),
              activeIcon: const Icon(Icons.sports_soccer),
              label: s.tr('Matches', 'المباريات'),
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
