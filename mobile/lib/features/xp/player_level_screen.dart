import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/efl_colors.dart';
import '../../providers/app_providers.dart';
import '../../shared/widgets/efl_app_bar.dart';
import '../../shared/widgets/efl_widgets.dart';

class PlayerLevelScreen extends ConsumerStatefulWidget {
  const PlayerLevelScreen({super.key});

  @override
  ConsumerState<PlayerLevelScreen> createState() => _PlayerLevelScreenState();
}

class _PlayerLevelScreenState extends ConsumerState<PlayerLevelScreen> {
  bool _loading = true;
  Map<String, dynamic>? _data;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await ref.read(apiClientProvider).get('/xp-h2h/me');
      setState(() {
        _data = res as Map<String, dynamic>?;
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appSettingsProvider).strings;
    final isAr = s.isAr;
    final profile = _data?['profile'] as Map<String, dynamic>?;
    final levelInfo = _data?['levelInfo'] as Map<String, dynamic>?;
    final achievements = (_data?['achievements'] as List?) ?? [];
    final txs = (_data?['transactions'] as List?) ?? [];

    final progress = (levelInfo?['progressPct'] as num?)?.toDouble() ?? 0.0;
    final levelNum = levelInfo?['currentLevel'] ?? 1;
    final levelName = isAr
        ? (levelInfo?['levelNameAr']?.toString() ?? 'مبتدئ')
        : (levelInfo?['levelName']?.toString() ?? 'Beginner');
    final nextLevel = levelInfo?['nextLevel'] as Map<String, dynamic>?;

    return Scaffold(
      appBar: EflAppBar(
        title: isAr ? 'المستوى والخبرة XP' : 'Player Level & XP',
        subtitle: s.seasonTag,
        showBack: true,
        showBell: false,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: EflColors.navy,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: EflColors.gold.withValues(alpha: 0.6)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 28,
                              backgroundColor: EflColors.gold,
                              child: Text(
                                'L$levelNum',
                                style: const TextStyle(
                                  color: EflColors.navyDark,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 18,
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    levelName,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 21,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  Text(
                                    '${profile?['lifetimeXp'] ?? 0} Lifetime XP · ${profile?['seasonXp'] ?? 0} Season XP',
                                    style: const TextStyle(
                                      color: EflColors.gold,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: progress.clamp(0.0, 1.0),
                            minHeight: 10,
                            backgroundColor: Colors.white24,
                            valueColor: const AlwaysStoppedAnimation<Color>(EflColors.gold),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          nextLevel != null
                              ? (isAr
                                  ? 'المتبقي ${levelInfo?['xpToNext'] ?? 0} XP للوصول إلى ${nextLevel['nameAr']}'
                                  : '${levelInfo?['xpToNext'] ?? 0} XP to ${nextLevel['name']} (Level ${nextLevel['level']})')
                              : (isAr
                                  ? 'تم فتح نظام الرانك التنافسي (L9+ Ranked Arena)!'
                                  : 'EFL Ranked Arena (L9+) Unlocked!'),
                          style: const TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    isAr ? 'الإنجازات (${achievements.length})' : 'Achievements (${achievements.length})',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  if (achievements.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Text(
                          isAr ? 'لا توجد إنجازات مفتوحة بعد.' : 'No achievements unlocked yet.',
                          style: const TextStyle(color: EflColors.lightMuted, fontSize: 13),
                        ),
                      ),
                    )
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: achievements.map((a) {
                        return Chip(
                          avatar: const Icon(Icons.emoji_events, color: EflColors.gold, size: 18),
                          label: Text('${a['code']} (+${a['xpAwarded']} XP)'),
                        );
                      }).toList(),
                    ),
                  const SizedBox(height: 16),
                  Text(
                    isAr ? 'سجل الخبرة (XP Ledger)' : 'XP History',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  if (txs.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Text(
                          isAr ? 'لا توجد معاملات XP بعد.' : 'No XP transactions recorded yet.',
                          style: const TextStyle(color: EflColors.lightMuted, fontSize: 13),
                        ),
                      ),
                    )
                  else
                    ...txs.map((t) {
                      final amt = (t['amount'] as num?)?.toInt() ?? 0;
                      final pos = amt >= 0;
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: pos ? EflColors.greenSoft : EflColors.redSoft,
                            child: Icon(
                              pos ? Icons.arrow_upward : Icons.arrow_downward,
                              color: pos ? EflColors.green : EflColors.red,
                              size: 18,
                            ),
                          ),
                          title: Text(
                            t['description']?.toString() ?? '',
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                          ),
                          subtitle: Text(
                            t['type']?.toString() ?? '',
                            style: const TextStyle(fontSize: 11.5, color: EflColors.lightMuted),
                          ),
                          trailing: Text(
                            '${pos ? '+' : ''}$amt XP',
                            style: TextStyle(
                              color: pos ? EflColors.green : EflColors.red,
                              fontWeight: FontWeight.w900,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                      );
                    }),
                  const PoweredByMatrixWidget(),
                ],
              ),
            ),
    );
  }
}
