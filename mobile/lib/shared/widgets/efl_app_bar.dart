import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/efl_colors.dart';
import '../../providers/app_providers.dart';

class EflEmblem extends StatelessWidget {
  const EflEmblem({super.key, this.size = 36});
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [EflColors.navyDark, EflColors.red],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(size * 0.24),
        border: Border.all(color: EflColors.gold, width: 1.4),
      ),
      child: Center(
        child: Icon(
          Icons.sports_soccer,
          color: Colors.white,
          size: size * 0.56,
        ),
      ),
    );
  }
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
  Size get preferredSize => const Size.fromHeight(62);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    final s = settings.strings;

    return AppBar(
      backgroundColor: settings.isDark ? EflColors.navyDark : EflColors.navy,
      automaticallyImplyLeading: false,
      titleSpacing: showBack ? 4 : 14,
      leading: showBack
          ? IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go('/home');
                }
              },
            )
          : null,
      title: Row(
        children: [
          if (!showBack) ...[
            const EflEmblem(size: 36),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title ?? s.appTitle,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    height: 1.15,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  subtitle ?? s.seasonTag,
                  style: const TextStyle(
                    color: EflColors.gold,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        if (extraAction != null) extraAction!,
        InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => ref.read(appSettingsProvider.notifier).toggleLanguage(),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              s.langToggle,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        IconButton(
          icon: Icon(
            settings.isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            color: Colors.white,
            size: 20,
          ),
          onPressed: () => ref.read(appSettingsProvider.notifier).toggleTheme(),
        ),
        if (showBell)
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                icon: const Icon(Icons.notifications_none, color: Colors.white, size: 22),
                onPressed: () => context.push('/notifications'),
              ),
              Positioned(
                top: 12,
                right: 12,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: EflColors.red,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ],
          ),
        const SizedBox(width: 4),
      ],
    );
  }
}
