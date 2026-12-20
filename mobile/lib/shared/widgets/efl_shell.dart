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
    final isTablet = width >= 700;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final destinations = <NavigationDestination>[
      NavigationDestination(icon: const Icon(Icons.home_outlined), selectedIcon: const Icon(Icons.home_rounded), label: s.navHome),
      NavigationDestination(icon: const Icon(Icons.stadium_outlined), selectedIcon: const Icon(Icons.stadium_rounded), label: s.tr('Fantasy', 'الفانتازي')),
      NavigationDestination(icon: const Icon(Icons.bolt_outlined), selectedIcon: const Icon(Icons.bolt_rounded), label: s.tr('Arena', 'الأرينا')),
      NavigationDestination(icon: const Icon(Icons.sports_soccer_outlined), selectedIcon: const Icon(Icons.sports_soccer), label: s.tr('Matches', 'المباريات')),
      NavigationDestination(icon: const Icon(Icons.person_outline), selectedIcon: const Icon(Icons.person), label: s.navProfile),
    ];

    if (isTablet) {
      return Scaffold(
        body: SafeArea(
          child: Row(children: [
            NavigationRail(
              selectedIndex: navigationShell.currentIndex,
              onDestinationSelected: (index) => navigationShell.goBranch(index, initialLocation: index == navigationShell.currentIndex),
              labelType: NavigationRailLabelType.all,
              groupAlignment: -0.72,
              useIndicator: true,
              indicatorColor: (isDark ? EflColors.gold : EflColors.red).withValues(alpha: 0.14),
              destinations: destinations.map((d) => NavigationRailDestination(
                icon: d.icon, selectedIcon: d.selectedIcon, label: Text(d.label),
              )).toList(),
            ),
            VerticalDivider(width: 1, color: Theme.of(context).colorScheme.outline),
            Expanded(child: navigationShell),
          ]),
        ),
      );
    }

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          decoration: BoxDecoration(
            color: isDark ? EflColors.navyDark : EflColors.lightSurface,
            border: Border(top: BorderSide(color: Theme.of(context).colorScheme.outline)),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: isDark ? 0.18 : 0.05), blurRadius: 16, offset: const Offset(0, -4))],
          ),
          child: NavigationBar(
            height: 66,
            backgroundColor: Colors.transparent,
            elevation: 0,
            selectedIndex: navigationShell.currentIndex,
            onDestinationSelected: (index) => navigationShell.goBranch(index, initialLocation: index == navigationShell.currentIndex),
            indicatorColor: (isDark ? EflColors.gold : EflColors.red).withValues(alpha: 0.14),
            destinations: destinations,
          ),
        ),
      ),
    );
  }
}
