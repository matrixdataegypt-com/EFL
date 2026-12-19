import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/theme/efl_colors.dart';
import '../../providers/app_providers.dart';
import '../../shared/widgets/efl_app_bar.dart';
import '../../shared/widgets/efl_widgets.dart';
import 'match_center_widgets.dart';

class MatchDetailsScreen extends ConsumerStatefulWidget {
  const MatchDetailsScreen({super.key, required this.fixtureId});
  final String fixtureId;

  @override
  ConsumerState<MatchDetailsScreen> createState() => _MatchDetailsScreenState();
}

class _MatchDetailsScreenState extends ConsumerState<MatchDetailsScreen> {
  int _tab = 0; // 0 Events, 1 Lineups, 2 Stats, 3 Fantasy
  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _fixture;
  Timer? _liveTimer;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _liveTimer?.cancel();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final res = await ref.read(apiClientProvider).get('/football/fixtures/${widget.fixtureId}');
      if (!mounted) return;
      final data = res as Map<String, dynamic>?;
      setState(() {
        _fixture = data;
        _loading = false;
        _error = null;
      });
      _configureAutoRefresh(data?['status']?.toString() ?? 'NS');
    } catch (e) {
      if (!mounted) return;
      setState(() {
        if (!silent) _error = e.toString();
        _loading = false;
      });
    }
  }

  void _configureAutoRefresh(String status) {
    _liveTimer?.cancel();
    if (isLiveStatus(status)) {
      _liveTimer = Timer.periodic(const Duration(seconds: 30), (_) {
        _load(silent: true);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appSettingsProvider).strings;
    final f = _fixture;
    final home = f?['homeClub'] as Map<String, dynamic>?;
    final away = f?['awayClub'] as Map<String, dynamic>?;
    final events = (f?['eventsJson'] as List?) ?? [];
    final playerPoints = (f?['playerPoints'] as List?) ?? [];
    final mySquadIds = ((f?['mySquadPlayerIds'] as List?) ?? []).map((e) => e.toString()).toSet();
    final source = f?['dataSource']?.toString();
    final updatedAt = f?['lastUpdated'] != null
        ? DateTime.tryParse(f!['lastUpdated'].toString())?.toLocal()
        : null;

    return Scaffold(
      appBar: EflAppBar(
        title: s.tr('Match Center', 'مركز المباراة'),
        subtitle: f?['gameweek']?['name']?.toString(),
        showBack: true,
        showBell: false,
      ),
      body: _loading
          ? const MatchCenterSkeleton()
          : _error != null || f == null
              ? EflStatusView(
                  icon: Icons.error_outline,
                  title: s.tr('Could not load match details', 'تعذر تحميل تفاصيل المباراة'),
                  message: _error,
                  actionLabel: s.tr('Retry', 'إعادة المحاولة'),
                  onAction: _load,
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    children: [
                      MatchCenterHeader(fixture: f, strings: s),
                      const SizedBox(height: 14),
                      EflSegmentedTabs(
                        tabs: [
                          s.tr('Events', 'الأحداث'),
                          s.tr('Lineups', 'التشكيل'),
                          s.tr('Stats', 'الإحصائيات'),
                          s.tr('Fantasy', 'الفانتازي'),
                        ],
                        selectedIndex: _tab,
                        onChanged: (i) => setState(() => _tab = i),
                      ),
                      const SizedBox(height: 14),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        child: KeyedSubtree(
                          key: ValueKey(_tab),
                          child: _tab == 0
                              ? MatchEventsTimeline(
                                  events: events,
                                  status: f['status']?.toString() ?? 'NS',
                                  strings: s,
                                )
                              : _tab == 1
                                  ? MatchLineupsView(
                                      lineupsJson: f['lineupsJson'],
                                      homeClub: home,
                                      awayClub: away,
                                      strings: s,
                                    )
                                  : _tab == 2
                                      ? MatchStatsView(
                                          statsJson: f['statsJson'],
                                          homeName: home?['name']?.toString() ?? 'Home',
                                          awayName: away?['name']?.toString() ?? 'Away',
                                          strings: s,
                                        )
                                      : MatchFantasyView(
                                          playerPoints: playerPoints,
                                          mySquadPlayerIds: mySquadIds,
                                          strings: s,
                                        ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      if (source != null || updatedAt != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Text(
                            [
                              if (source != null) '${s.tr('Data', 'المصدر')}: $source',
                              if (updatedAt != null)
                                '${s.tr('Updated', 'آخر تحديث')}: ${DateFormat('d MMM HH:mm').format(updatedAt)}',
                            ].join(' · '),
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 11, color: EflColors.lightMuted),
                          ),
                        ),
                      ElevatedButton.icon(
                        onPressed: () => context.push('/points'),
                        icon: const Icon(Icons.insights),
                        label: Text(s.tr('View My GW Points', 'عرض نقاطي في الجولة')),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
    );
  }
}
