import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/efl_colors.dart';
import '../../providers/app_providers.dart';
import '../../shared/widgets/efl_app_bar.dart';
import '../../shared/widgets/efl_widgets.dart';

class AboutEflScreen extends ConsumerWidget {
  const AboutEflScreen({super.key});

  // Matches mobile/pubspec.yaml version: 1.0.0+1
  static const String appVersion = '1.0.0 (Build 1)';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appSettingsProvider).strings;
    final isAr = s.isAr;

    return Scaffold(
      appBar: EflAppBar(
        title: s.aboutEfl,
        subtitle: s.seasonTag,
        showBack: true,
        showBell: false,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: EflColors.navy,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: EflColors.gold.withValues(alpha: 0.5)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: EflColors.red,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text(
                          'EFL',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          s.appTitle,
                          style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    isAr
                        ? 'دوري الفانتازي المصري (EFL) هو منصة فانتازي كرة القدم المجانية المخصصة للدوري المصري الممتاز، حيث تبني تشكيلتك من 15 لاعباً بميزانية 120,000,000 جنيه مصري وتتنافس عبر الجولات.'
                        : 'Egyptian Fantasy League (EFL) is the free-to-play fantasy football platform for the Egyptian Premier League. Build a 15-player squad within an EGP 120,000,000 budget and compete across every gameweek.',
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 13, height: 1.45),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    isAr ? 'الإصدار: $appVersion' : 'Version: $appVersion',
                    style: const TextStyle(color: EflColors.gold, fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isAr ? 'المميزات الرئيسية' : 'Main Features',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 10),
                    _feature(
                      Icons.groups,
                      isAr ? 'إدارة تشكيلة من 15 لاعباً بميزانية 120 مليون ج.م' : '15-player squad builder with EGP 120,000,000 budget',
                    ),
                    _feature(
                      Icons.sports_soccer,
                      isAr ? 'مركز الجولات والمباريات المباشرة وإحصائيات اللاعبين' : 'Live Gameweek & Match Center with player points breakdown',
                    ),
                    _feature(
                      Icons.auto_awesome,
                      isAr ? 'خواص الفانتازي: الوايلد كارد، الضربة الحرة، الكابتن الثلاثي، تعزيز الدكة' : 'Power Chips: Wildcard, Free Hit, Triple Captain & Bench Boost',
                    ),
                    _feature(
                      Icons.leaderboard,
                      isAr ? 'دوريات عامة وخاصة وتحدي حرب المناطق الجغرافية' : 'Global & Private Leagues plus Regional Wars leaderboards',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.privacy_tip_outlined),
                    title: Text(s.privacyPolicy),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/privacy-policy'),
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
                    leading: const Icon(Icons.support_agent_outlined),
                    title: Text(isAr ? 'معلومات الاتصال' : 'Contact Information'),
                    subtitle: Text(
                      isAr
                          ? '[PLACEHOLDER: البريد الإلكتروني الرسمي للدعم]'
                          : '[PLACEHOLDER: Official Support Email]',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            const PoweredByMatrixWidget(),
          ],
        ),
      ),
    );
  }

  Widget _feature(IconData icon, String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: EflColors.gold),
            const SizedBox(width: 10),
            Expanded(child: Text(text, style: const TextStyle(fontSize: 13, height: 1.35))),
          ],
        ),
      );
}
