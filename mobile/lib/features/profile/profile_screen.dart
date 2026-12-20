import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/efl_colors.dart';
import '../../providers/app_providers.dart';
import '../../shared/widgets/efl_app_bar.dart';
import '../../shared/widgets/efl_avatar.dart';
import '../../shared/widgets/efl_widgets.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    final s = settings.strings;
    final auth = ref.watch(authProvider);
    final user = auth.user;
    final profile = user?['profile'] as Map<String, dynamic>?;
    final team = user?['fantasyTeam'] as Map<String, dynamic>?;
    final name = profile?['fullName']?.toString() ?? 'EFL Manager';

    return Scaffold(
      appBar: EflAppBar(
        title: s.profileSettings,
        subtitle: s.seasonTag,
        showBell: false,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: EflColors.navy,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                EFLAvatar(
                  avatarUrl: profile?['avatarUrl']?.toString(),
                  name: name,
                  size: 64,
                  borderStyle: profile?['borderStyle']?.toString() ?? 'gold',
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
                      Text(
                        '${team?['name'] ?? 'No Team'} · ${profile?['favoriteClub']?['name'] ?? ''}',
                        style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${team?['totalPoints'] ?? 0} pts ${team?['overallRank'] != null ? '· Rank #${team!['overallRank']}' : ''}',
                        style: const TextStyle(color: EflColors.gold, fontSize: 13, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.edit, color: EflColors.gold),
                  onPressed: () => context.push('/profile/edit'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Season Achievements', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _badge(Icons.emoji_events, 'Top 2% GW', EflColors.goldSoft, EflColors.gold),
                      const SizedBox(width: 8),
                      _badge(Icons.military_tech, '100+ GW', EflColors.lightSurfaceAlt, EflColors.gold),
                      const SizedBox(width: 8),
                      _badge(Icons.verified, 'Active', EflColors.greenSoft, EflColors.green),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.translate),
                  title: Text(s.appLanguage),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Theme.of(context).brightness == Brightness.dark ? EflColors.darkSurfaceAlt : EflColors.lightSurfaceAlt,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      settings.isArabic ? 'العربية (RTL)' : 'English (LTR)',
                      style: TextStyle(color: Theme.of(context).brightness == Brightness.dark ? EflColors.darkText : EflColors.navy, fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ),
                  onTap: () => ref.read(appSettingsProvider.notifier).toggleLanguage(),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.dark_mode_outlined),
                  title: Text(s.darkMode),
                  value: settings.isDark,
                  activeThumbColor: EflColors.gold,
                  onChanged: (_) => ref.read(appSettingsProvider.notifier).toggleTheme(),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.notifications_none),
                  title: Text(s.notificationsCenter),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/notifications'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.card_giftcard),
                  title: Text(s.rewardsCenter),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/rewards'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.menu_book_outlined),
                  title: Text(s.rulesScoring),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/rules'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.sports_soccer_outlined),
                  title: Text(s.gameweekCenter),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/gameweek'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.military_tech_outlined, color: EflColors.gold),
                  title: Text(s.tr('Player Level & XP', 'المستوى والخبرة XP')),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/xp-level'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.sports_kabaddi_outlined, color: EflColors.red),
                  title: Text(s.tr('Head-to-Head (H2H)', 'المواجهات المباشرة H2H')),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/h2h'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.leaderboard_outlined),
                  title: Text(s.tr('XP & H2H Leaderboards', 'لوحات الصدارة XP')),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/xp-leaderboards'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.privacy_tip_outlined),
                  title: Text(s.privacyPolicy),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/privacy-policy'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: Text(s.aboutEfl),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/about'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.logout, color: EflColors.red),
                  title: Text(s.logout, style: const TextStyle(color: EflColors.red, fontWeight: FontWeight.w700)),
                  onTap: () async {
                    await ref.read(authProvider.notifier).logout();
                    if (context.mounted) context.go('/auth');
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.delete_forever, color: EflColors.red),
                  title: Text(
                    s.tr('Delete Account', 'إلغاء الحساب'),
                    style: const TextStyle(color: EflColors.red, fontWeight: FontWeight.w700),
                  ),
                  onTap: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (dialogContext) => AlertDialog(
                        title: Text(s.tr('Delete Account', 'إلغاء الحساب')),
                        content: Text(
                          s.tr(
                            'Are you sure you want to permanently delete your account and all your fantasy data?',
                            'هل أنت متأكد من إلغاء حسابك نهائياً وحذف جميع بيانات فريقك؟',
                          ),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(dialogContext, false),
                            child: Text(s.tr('Cancel', 'إلغاء')),
                          ),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: EflColors.red),
                            onPressed: () => Navigator.pop(dialogContext, true),
                            child: Text(s.tr('Delete', 'حذف الحساب')),
                          ),
                        ],
                      ),
                    );
                    if (confirm != true) return;
                    try {
                      await ref.read(apiClientProvider).delete('/users/account');
                    } catch (_) {}
                    await ref.read(authProvider.notifier).logout();
                    if (context.mounted) context.go('/auth');
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const PoweredByMatrixWidget(),
        ],
      ),
    );
  }

  Widget _badge(IconData icon, String label, Color bg, Color fg) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(color: Theme.of(context).brightness == Brightness.dark ? EflColors.darkSurfaceAlt : bg, borderRadius: BorderRadius.circular(12)),
          child: Column(
            children: [
              Icon(icon, color: fg, size: 22),
              const SizedBox(height: 4),
              Text(label, style: TextStyle(color: Theme.of(context).brightness == Brightness.dark ? EflColors.darkText : EflColors.navy, fontSize: 11, fontWeight: FontWeight.w800)),
            ],
          ),
        ),
      );
}
