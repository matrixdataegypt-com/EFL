import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/efl_colors.dart';
import '../../providers/app_providers.dart';
import '../../shared/widgets/efl_app_bar.dart';
import '../../shared/widgets/efl_avatar.dart';
import '../../shared/widgets/efl_rank_badge.dart';
import '../../shared/widgets/efl_widgets.dart';

class ManagerProfileScreen extends ConsumerStatefulWidget {
  const ManagerProfileScreen({super.key, required this.userId});
  final String userId;

  @override
  ConsumerState<ManagerProfileScreen> createState() => _ManagerProfileScreenState();
}

class _ManagerProfileScreenState extends ConsumerState<ManagerProfileScreen> {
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
      final res = await ref.read(apiClientProvider).get('/xp-h2h/users/${widget.userId}');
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
    final user = _data?['user'] as Map<String, dynamic>?;
    final userProf = user?['profile'] as Map<String, dynamic>?;
    final team = user?['fantasyTeam'] as Map<String, dynamic>?;
    final xpProf = _data?['profile'] as Map<String, dynamic>?;
    final levelInfo = _data?['levelInfo'] as Map<String, dynamic>?;
    final ranks = _data?['ranks'] as Map<String, dynamic>?;
    final squad = (team?['players'] as List?) ?? [];

    final fullName = userProf?['fullName']?.toString() ?? 'Manager';
    final avatarUrl = userProf?['avatarUrl']?.toString();
    final levelNum = (levelInfo?['currentLevel'] as num?)?.toInt() ?? 1;
    final levelName = isAr ? (levelInfo?['levelNameAr'] ?? 'مبتدئ') : (levelInfo?['levelName'] ?? 'Beginner');

    return Scaffold(
      appBar: EflAppBar(
        title: fullName,
        subtitle: team?['name']?.toString() ?? s.seasonTag,
        showBack: true,
        showBell: false,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _data == null
              ? EflStatusView(icon: Icons.person_off, title: isAr ? 'تعذر تحميل الملف' : 'Manager not found')
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: EflColors.navy,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: EflColors.gold.withValues(alpha: 0.5)),
                      ),
                      child: Row(
                        children: [
                          EFLAvatar(
                            avatarUrl: avatarUrl,
                            name: fullName,
                            size: 64,
                            borderStyle: userProf?['borderStyle']?.toString() ?? 'gold',
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(fullName, style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900)),
                                const SizedBox(height: 2),
                                Row(
                                  children: [
                                    EFLRankBadge(level: levelNum, size: 22),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        '$levelName · ${xpProf?['lifetimeXp'] ?? 0} XP',
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(color: EflColors.gold, fontSize: 12.5, fontWeight: FontWeight.w700),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${team?['name'] ?? ''} · ${team?['totalPoints'] ?? 0} pts',
                                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _rankCard(isAr ? 'عالمياً' : 'Global', '#${ranks?['globalRank'] ?? '—'}'),
                        const SizedBox(width: 8),
                        _rankCard(
                          isAr ? (ranks?['governorate']?['nameAr'] ?? 'المحافظة') : (ranks?['governorate']?['name'] ?? 'Gov'),
                          ranks?['governorateRank'] != null ? '#${ranks!['governorateRank']}' : '—',
                        ),
                        const SizedBox(width: 8),
                        _rankCard(
                          isAr ? (ranks?['area']?['nameAr'] ?? 'المنطقة') : (ranks?['area']?['name'] ?? 'Area'),
                          ranks?['areaRank'] != null ? '#${ranks!['areaRank']}' : '—',
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      isAr
                          ? 'تشكيلة الفريق (${team?['formation'] ?? '3-4-3'})'
                          : 'Squad (${team?['formation'] ?? '3-4-3'})',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 8),
                    if (squad.isEmpty)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Text(isAr ? 'لا توجد تشكيلة مؤكدة بعد.' : 'No confirmed squad yet.'),
                        ),
                      )
                    else
                      ...squad.map((slot) {
                        final p = slot['player'] as Map<String, dynamic>;
                        final club = p['club'] as Map<String, dynamic>?;
                        final isStart = slot['isStarting'] == true;
                        final isCap = team?['captainId'] == p['id'];
                        final isVc = team?['viceCaptainId'] == p['id'];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 6),
                          child: ListTile(
                            dense: true,
                            onTap: p['id'] != null ? () => context.push('/player/${p['id']}') : null,
                            leading: ClubBadge(
                              code: club?['shortCode']?.toString() ?? 'EFL',
                              colorHex: club?['primaryColor']?.toString(),
                              logoUrl: club?['logoUrl']?.toString(),
                              size: 34,
                            ),
                            title: Text(
                              '${p['name']}${isCap ? ' (C)' : isVc ? ' (VC)' : ''}',
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                            ),
                            subtitle: Text('${p['position']} · ${isStart ? (isAr ? 'أساسي' : 'Starting XI') : (isAr ? 'بديل' : 'Bench')}'),
                            trailing: Text('${p['totalPoints'] ?? 0} pts', style: const TextStyle(fontWeight: FontWeight.w800, color: EflColors.red)),
                          ),
                        );
                      }),
                    const PoweredByMatrixWidget(),
                  ],
                ),
    );
  }

  Widget _rankCard(String label, String value) => Expanded(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
            child: Column(
              children: [
                Text(label, style: const TextStyle(fontSize: 11, color: EflColors.lightMuted), overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Text(value, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: EflColors.navy)),
              ],
            ),
          ),
        ),
      );
}
