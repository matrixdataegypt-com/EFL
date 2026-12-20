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
    final navColor = isDark ? EflColors.navyDark : EflColors.lightSurface;
    final selected = isDark ? EflColors.gold : EflColors.red;

    void selectTab(int index) => navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );

    final destinations = [
      (Icons.home_outlined, Icons.home_rounded, s.navHome),
      (Icons.stadium_outlined, Icons.stadium_rounded, s.tr('Fantasy', 'الفانتازي')),
      (Icons.bolt_outlined, Icons.bolt_rounded, s.tr('Arena', 'الأرينا')),
      (Icons.sports_soccer_outlined, Icons.sports_soccer, s.tr('Matches', 'المباريات')),
      (Icons.person_outline_rounded, Icons.person_rounded, s.navProfile),
    ];

    if (isTablet) {
      return Scaffold(
        body: SafeArea(
          child: Row(
            children: [
              Container(
                width: 92,
                decoration: BoxDecoration(
                  color: navColor,
                  border: Border(right: BorderSide(color: Theme.of(context).colorScheme.outline)),
                ),
                child: Column(
                  children: [
                    const SizedBox(height: 18),
                    const _NavBrand(),
                    const SizedBox(height: 24),
                    for (var i = 0; i < destinations.length; i++)
                      _RailItem(
                        icon: navigationShell.currentIndex == i ? destinations[i].$2 : destinations[i].$1,
                        label: destinations[i].$3,
                        selected: navigationShell.currentIndex == i,
                        color: selected,
                        onTap: () => selectTab(i),
                      ),
                    const Spacer(),
                    const Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: Icon(Icons.sports_soccer, color: EflColors.gold, size: 22),
                    ),
                  ],
                ),
              ),
              Expanded(child: navigationShell),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
          padding: const EdgeInsets.symmetric(vertical: 7),
          decoration: BoxDecoration(
            color: navColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Theme.of(context).colorScheme.outline),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.18 : 0.07),
                blurRadius: 18,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            children: List.generate(destinations.length, (index) {
              final active = navigationShell.currentIndex == index;
              return Expanded(
                child: Semantics(
                  button: true,
                  selected: active,
                  label: destinations[index].$3,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => selectTab(index),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 5),
                            decoration: BoxDecoration(
                              color: active ? selected.withValues(alpha: 0.13) : Colors.transparent,
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: Icon(
                              active ? destinations[index].$2 : destinations[index].$1,
                              color: active ? selected : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.58),
                              size: 21,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            destinations[index].$3,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: active ? selected : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.58),
                              fontSize: width < 360 ? 9 : 10,
                              fontWeight: active ? FontWeight.w900 : FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _NavBrand extends StatelessWidget {
  const _NavBrand();

  @override
  Widget build(BuildContext context) => Container(
    width: 42,
    height: 42,
    decoration: BoxDecoration(
      gradient: const LinearGradient(colors: [EflColors.red, EflColors.navy]),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: EflColors.gold, width: 1.2),
    ),
    child: const Icon(Icons.sports_soccer, color: Colors.white, size: 23),
  );
}

class _RailItem extends StatelessWidget {
  const _RailItem({required this.icon, required this.label, required this.selected, required this.color, required this.onTap});
  final IconData icon;
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
    child: InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        width: 78,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 3),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Icon(icon, color: selected ? color : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.55)),
            const SizedBox(height: 5),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10, fontWeight: selected ? FontWeight.w800 : FontWeight.w600, color: selected ? color : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.65))),
          ],
        ),
      ),
    ),
  );
}
