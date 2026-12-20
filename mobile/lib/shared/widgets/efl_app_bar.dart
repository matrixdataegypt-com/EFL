import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/efl_colors.dart';
import '../../providers/app_providers.dart';

class EflEmblem extends StatelessWidget {
  const EflEmblem({super.key, this.size = 38});
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size, height: size,
    decoration: BoxDecoration(
      gradient: const LinearGradient(colors: [EflColors.red, EflColors.navyDark], begin: Alignment.topLeft, end: Alignment.bottomRight),
      borderRadius: BorderRadius.circular(size * 0.28),
      border: Border.all(color: EflColors.gold, width: 1.4),
      boxShadow: [BoxShadow(color: EflColors.gold.withValues(alpha: 0.16), blurRadius: 10)],
    ),
    child: Center(child: Icon(Icons.sports_soccer_rounded, color: Colors.white, size: size * 0.56)),
  );
}

class EflAppBar extends ConsumerWidget implements PreferredSizeWidget {
  const EflAppBar({super.key, this.title, this.subtitle, this.showBack = false, this.showBell = true, this.extraAction});
  final String? title;
  final String? subtitle;
  final bool showBack;
  final bool showBell;
  final Widget? extraAction;

  @override
  Size get preferredSize => const Size.fromHeight(68);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    final s = settings.strings;
    return AppBar(
      toolbarHeight: 68,
      backgroundColor: settings.isDark ? EflColors.navyDark : EflColors.navy,
      automaticallyImplyLeading: false,
      titleSpacing: showBack ? 0 : 14,
      leading: showBack ? IconButton(
        icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
        onPressed: () { if (context.canPop()) { context.pop(); } else { context.go('/home'); } },
      ) : null,
      title: Row(children: [
        if (!showBack) ...[const EflEmblem(), const SizedBox(width: 11)],
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title ?? s.appTitle, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white, fontSize: 15.5, fontWeight: FontWeight.w900, letterSpacing: 0.2)),
            const SizedBox(height: 3),
            Row(children: [
              Container(width: 6, height: 6, decoration: const BoxDecoration(color: EflColors.gold, shape: BoxShape.circle)),
              const SizedBox(width: 6),
              Flexible(child: Text(subtitle ?? s.seasonTag, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: EflColors.gold, fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: 0.35))),
            ]),
          ],
        )),
      ]),
      actions: [
        if (extraAction != null) extraAction!,
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => ref.read(appSettingsProvider.notifier).toggleLanguage(),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white24)),
              child: Text(s.langToggle, style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w800)),
            ),
          ),
        ),
        IconButton(
          tooltip: settings.isDark ? 'Light mode' : 'Dark mode',
          icon: Icon(settings.isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined, color: Colors.white, size: 20),
          onPressed: () => ref.read(appSettingsProvider.notifier).toggleTheme(),
        ),
        if (showBell) IconButton(
          icon: const Icon(Icons.notifications_none_rounded, color: Colors.white, size: 22),
          onPressed: () => context.push('/notifications'),
        ),
        const SizedBox(width: 4),
      ],
    );
  }
}
