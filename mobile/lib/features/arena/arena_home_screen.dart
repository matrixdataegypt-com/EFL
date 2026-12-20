import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/efl_colors.dart';
import '../../providers/app_providers.dart';
import '../../shared/widgets/efl_app_bar.dart';
import '../../shared/widgets/efl_avatar.dart';
import '../../shared/widgets/efl_rank_badge.dart';
import '../../shared/widgets/efl_widgets.dart';

class ArenaHomeScreen extends ConsumerStatefulWidget {
  const ArenaHomeScreen({super.key});

  @override
  ConsumerState<ArenaHomeScreen> createState() => _ArenaHomeScreenState();
}

class _ArenaHomeScreenState extends ConsumerState<ArenaHomeScreen> {
  bool _loading = true;
  bool _starting = false;
  String? _loadError;
  Map<String, dynamic>? _data;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _loadError = null;
      });
    }
    try {
      final res = await ref.read(apiClientProvider).get('/arena/home');
      if (!mounted) return;
      setState(() {
        _data = res as Map<String, dynamic>?;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = e.toString();
      });
    }
  }

  Future<void> _startMatch(String mode) async {
    if (_starting) return;
    setState(() => _starting = true);
    try {
      final endpoint = mode == 'RANKED' ? '/arena/matches/ranked' : '/arena/matches/quick';
      final match = await ref.read(apiClientProvider).post(endpoint) as Map<String, dynamic>;
      final matchId = match['id']?.toString();
      if (matchId == null || matchId.isEmpty) {
        throw StateError('The server response did not include a match ID.');
      }
      if (mounted) {
        await context.push('/arena/match/$matchId');
        if (mounted) _load();
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appSettingsProvider).strings;
    final isAr = s.isAr;
    final rankInfo = _data?['rankInfo'] as Map<String, dynamic>?;
    final daily = (_data?['dailyChallenges'] as List?) ?? [];
    final leaders = (_data?['leaderboardPreview'] as List?) ?? [];

    final sublevel = rankInfo?['sublevel']?.toString() ?? 'I';
    final pct = (rankInfo?['progressPct'] as num?)?.toDouble() ?? 0.0;

    return Scaffold(
      appBar: EflAppBar(
        title: 'EFL ARENA',
        subtitle: _data?['season']?['name']?.toString() ?? s.seasonTag,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.cloud_off, size: 44, color: EflColors.red),
                        const SizedBox(height: 12),
                        Text(
                          isAr ? 'تعذر تحميل بيانات الأرينا' : 'Could not load Arena',
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                        ),
                        const SizedBox(height: 8),
                        Text(_loadError!, textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: _load,
                          icon: const Icon(Icons.refresh),
                          label: Text(isAr ? 'إعادة المحاولة' : 'Try again'),
                        ),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF0B1220), Color(0xFF19283D)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: EflColors.gold.withValues(alpha: 0.55)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            EFLRankBadge(
                              level: (rankInfo?['level'] as num?)?.toInt() ?? 1,
                              size: 54,
                              sublevel: sublevel,
                              isArabic: isAr,
                              showLabel: true,
                            ),
                            const Spacer(),
                            Text(
                              'Rating ${_data?['arenaRating'] ?? 1000}',
                              style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '${rankInfo?['lifetimeXp'] ?? 0} Lifetime XP · ${_data?['seasonXp'] ?? 0} Season XP',
                          style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: pct.clamp(0.0, 1.0),
                            minHeight: 8,
                            backgroundColor: Colors.white24,
                            valueColor: const AlwaysStoppedAnimation<Color>(EflColors.gold),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(backgroundColor: EflColors.red),
                                onPressed: _starting ? null : () => _startMatch('QUICK'),
                                icon: const Icon(Icons.flash_on, size: 18),
                                label: Text(isAr ? 'مباراة سريعة' : 'Quick Match'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(backgroundColor: EflColors.gold, foregroundColor: EflColors.navyDark),
                                onPressed: _starting ? null : () => _startMatch('RANKED'),
                                icon: const Icon(Icons.emoji_events, size: 18),
                                label: Text(isAr ? 'مباراة مصنفة' : 'Ranked Match'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => context.push('/h2h'),
                          icon: const Icon(Icons.sports_kabaddi, size: 18),
                          label: Text(isAr ? 'تحدي الأصدقاء H2H' : 'Friend Challenge'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => context.push('/xp-leaderboards'),
                          icon: const Icon(Icons.leaderboard, size: 18),
                          label: Text(isAr ? 'لوحة الصدارة' : 'Leaderboards'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    isAr ? 'التحديات اليومية' : 'Daily Challenges',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  ...daily.map((d) => Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: const Icon(Icons.bolt, color: EflColors.gold),
                          title: Text(isAr ? (d['titleAr'] ?? d['title']) : d['title'], style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                          trailing: Text('+${d['rewardXp']} XP', style: const TextStyle(color: EflColors.green, fontWeight: FontWeight.w900)),
                        ),
                      )),
                  const SizedBox(height: 12),
                  Text(
                    isAr ? 'أفضل لاعبي الأرينا' : 'Arena Leaderboard Preview',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  ...leaders.map((l) {
                    final name = l['user']?['profile']?['fullName']?.toString() ?? 'Manager';
                    final avatarUrl = l['user']?['profile']?['avatarUrl']?.toString();
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        onTap: l['userId'] != null ? () => context.push('/manager/${l['userId']}') : null,
                        leading: EFLAvatar(avatarUrl: avatarUrl, name: name, size: 40),
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(
                                name,
                                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 6),
                            EFLRankBadge(
                              level: (l['rankInfo']?['level'] as num?)?.toInt() ?? 1,
                              size: 24,
                            ),
                          ],
                        ),
                        subtitle: Text('${isAr ? (l['rankInfo']?['nameAr'] ?? 'مبتدئ') : (l['rankInfo']?['name'] ?? 'Rookie')} ${l['rankInfo']?['sublevel'] ?? 'I'}'),
                        trailing: Text('${l['lifetimeXp']} XP', style: const TextStyle(color: EflColors.red, fontWeight: FontWeight.w900)),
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
