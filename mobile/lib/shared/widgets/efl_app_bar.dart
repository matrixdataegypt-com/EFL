import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/efl_colors.dart';
import '../../providers/app_providers.dart';

class EflEmblem extends StatelessWidget {
  const EflEmblem({super.key, this.size = 36});
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [EflColors.red, EflColors.navyDark],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(size * 0.25),
      border: Border.all(color: EflColors.gold, width: 1.4),
      boxShadow: [BoxShadow(color: EflColors.gold.withValues(alpha: 0.16), blurRadius: 10)],
    ),
    child: Center(child: Icon(Icons.sports_soccer_rounded, color: Colors.white, size: size * 0.56)),
  );
}

class EflAppBar extends ConsumerWidget implements PreferredSizeWidget {
  const EflAppBar({
    super.key,
    this.title,
    this.subtitle,
    this.showBack = false,
    this.showBell = true,
    this.extraAction,
  });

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
    final bg = settings.isDark ? EflColors.navyDark : EflColors.navy;

    return AppBar(
      backgroundColor: bg,
      automaticallyImplyLeading: false,
      titleSpacing: showBack ? 0 : 14,
      leading: showBack
          ? IconButton(
              icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
              onPressed: () => context.canPop() ? context.pop() : context.go('/home'),
            )
          : null,
      title: Row(
        children: [
          if (!showBack) ...[
            const EflEmblem(size: 38),
            const SizedBox(width: 11),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title ?? s.appTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900, letterSpacing: 0.1),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Container(width: 6, height: 6, decoration: const BoxDecoration(color: EflColors.red, shape: BoxShape.circle)),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        subtitle ?? s.seasonTag,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: EflColors.gold, fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: 0.25),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        if (extraAction != null) extraAction!,
        _HeaderAction(
          label: s.langToggle,
          onTap: () => ref.read(appSettingsProvider.notifier).toggleLanguage(),
        ),
        IconButton(
          tooltip: settings.isDark ? 'Light mode' : 'Dark mode',
          icon: Icon(settings.isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined, color: Colors.white, size: 20),
          onPressed: () => ref.read(appSettingsProvider.notifier).toggleTheme(),
        ),
        if (showBell)
          IconButton(
            tooltip: s.notificationsCenter,
            icon: const Icon(Icons.notifications_none_rounded, color: Colors.white, size: 22),
            onPressed: () => context.push('/notifications'),
          ),
        const SizedBox(width: 4),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(3),
        child: Container(
          height: 3,
          decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [EflColors.red, EflColors.gold, EflColors.red]),
          ),
        ),
      ),
    );
  }
}

class _HeaderAction extends StatelessWidget {
  const _HeaderAction({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Center(
    child: InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
        child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
      ),
    ),
  );
}
