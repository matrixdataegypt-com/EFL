import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/l10n/efl_currency.dart';
import '../../core/theme/efl_colors.dart';
import '../../providers/app_providers.dart';
import '../../shared/widgets/efl_app_bar.dart';
import '../../shared/widgets/efl_widgets.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _loading = true;
  String? _error;
  int _fixturesTab = 0;

  Map<String, dynamic>? _team;
  Map<String, dynamic>? _currentGw;
  List<dynamic> _recentResults = [];
  List<dynamic> _topPlayers = [];
  List<dynamic> _rewards = [];

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  Future<void> _loadDashboard() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final api = ref.read(apiClientProvider);
      final results = await Future.wait([
        api.get('/fantasy/team').catchError((_) => null),
        api.get('/football/gameweeks/current').catchError((_) => null),
        api.get('/football/players', query: {'sort': 'totalPoints', 'limit': 3}).catchError((_) => null),
        api.get('/rewards').catchError((_) => []),
        api.get('/football/fixtures', query: {'status': 'FT'}).catchError((_) => []),
      ]);
      final ftList = ((results[4] as List?) ?? []).reversed.take(4).toList();
      setState(() {
        _team = results[0] as Map<String, dynamic>?;
        _currentGw = results[1] as Map<String, dynamic>?;
        _topPlayers = ((results[2] as Map?)?['items'] as List?) ?? [];
        _rewards = (results[3] as List?) ?? [];
        _recentResults = ftList;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appSettingsProvider).strings;
    final user = ref.watch(authProvider).user;
    final profile = user?['profile'] as Map<String, dynamic>?;
    final fullName = profile?['fullName']?.toString() ?? 'Manager';
    final favClub = profile?['favoriteClub']?['name']?.toString();

    return Scaffold(
      appBar: const EflAppBar(),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? EflStatusView(
                  icon: Icons.wifi_off,
                  title: 'Failed to load dashboard',
                  message: _error,
                  actionLabel: 'Retry',
                  onAction: _loadDashboard,
                )
              : RefreshIndicator(
                  onRefresh: _loadDashboard,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Welcome, $fullName',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.65),
                                    ),
                                  ),
                                  Text(
                                    _team?['name']?.toString() ?? 'Create Your Squad',
                                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                                  ),
                                ],
                              ),
                            ),
                            if (favClub != null)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: EflColors.red,
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: Text(
                                  favClub,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        _buildDeadlineCard(s),
                        const SizedBox(height: 14),
                        _buildStatsGrid(s),
                        const SizedBox(height: 14),
                        _buildValueCard(s),
                        const SizedBox(height: 14),
                        if (_rewards.isNotEmpty) ...[
                          _buildSponsoredCupCard(_rewards.first as Map<String, dynamic>),
                          const SizedBox(height: 16),
                        ],
                        EflSegmentedTabs(
                          tabs: [s.liveFixtures, s.recentResults],
                          selectedIndex: _fixturesTab,
                          onChanged: (i) => setState(() => _fixturesTab = i),
                        ),
                        const SizedBox(height: 10),
                        _buildFixturesPreview(),
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            Text(
                              s.topPerformers,
                              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                            ),
                            const Spacer(),
                            TextButton(
                              onPressed: () => context.go('/transfers'),
                              child: Text(
                                s.transferMarket,
                                style: const TextStyle(
                                  color: EflColors.green,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        ..._topPlayers.map((p) => _buildTopPlayerTile(p as Map<String, dynamic>, s.isAr)),
                        const SizedBox(height: 8),
                        const PoweredByMatrixWidget(),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ),
    );
  }

  Widget _buildDeadlineCard(dynamic s) {
    final gwName = _currentGw?['number'] != null ? 'GW ${_currentGw!['number']}' : 'Next GW';
    final freeTransfers = _team?['freeTransfers'] ?? 1;
    final deadlineStr = _currentGw?['deadline']?.toString();
    Duration remaining = Duration.zero;
    if (deadlineStr != null) {
      final dt = DateTime.tryParse(deadlineStr);
      if (dt != null && dt.isAfter(DateTime.now())) {
        remaining = dt.difference(DateTime.now());
      }
    }

    Widget box(String value, String label, {Color valueColor = Colors.white}) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Text(
                  value,
                  style: TextStyle(color: valueColor, fontSize: 22, fontWeight: FontWeight.w900),
                ),
                Text(
                  label,
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 11),
                ),
              ],
            ),
          ),
        );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: EflColors.navy,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.circle, color: EflColors.red, size: 9),
              const SizedBox(width: 6),
              Text(
                '$gwName · Deadline',
                style: const TextStyle(color: EflColors.gold, fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              TextButton(
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(0, 0),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: () => context.push('/gameweek'),
                child: const Text(
                  'GW Center →',
                  style: TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              box(remaining.inDays.toString().padLeft(2, '0'), 'Days'),
              const SizedBox(width: 8),
              box((remaining.inHours % 24).toString().padLeft(2, '0'), 'Hours'),
              const SizedBox(width: 8),
              box(
                (remaining.inMinutes % 60).toString().padLeft(2, '0'),
                'Mins',
                valueColor: EflColors.gold,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => context.go('/my-team'),
                  icon: const Icon(Icons.stadium, size: 17),
                  label: Text(s.manageTeam, style: const TextStyle(fontSize: 13)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white.withValues(alpha: 0.14),
                  ),
                  onPressed: () => context.go('/transfers'),
                  icon: const Icon(Icons.swap_horiz, size: 17),
                  label: Text('Transfers ($freeTransfers)', style: const TextStyle(fontSize: 13)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatsGrid(dynamic s) {
    final totalPts = _team?['totalPoints'] ?? 0;
    final scores = (_team?['gameweekScores'] as List?) ?? [];
    final gwPts = scores.isNotEmpty ? (scores.first['netPoints'] ?? 0) : 0;
    final rank = _team?['overallRank'] != null ? '#${_team!['overallRank']}' : '—';
    final gwAvg = (_currentGw?['averageScore'] as num?)?.toStringAsFixed(0) ?? '—';

    Widget statCard(String label, String value, String badge, Color valColor, {VoidCallback? onTap}) => Expanded(
          child: Card(
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(fontSize: 12, color: EflColors.lightMuted),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Flexible(
                          child: Text(
                            value,
                            style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: valColor),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          badge,
                          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: EflColors.green),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

    return Column(
      children: [
        Row(
          children: [
            statCard(s.overallPoints, '$totalPts', 'Season', Theme.of(context).colorScheme.onSurface),
            const SizedBox(width: 10),
            statCard(s.gwPoints, '$gwPts', 'Avg $gwAvg', EflColors.red),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            statCard(s.overallRank, rank, 'Global', Theme.of(context).colorScheme.onSurface),
            const SizedBox(width: 10),
            statCard(
              'Points Center',
              'Live',
              'View →',
              Theme.of(context).brightness == Brightness.dark ? EflColors.gold : EflColors.navy,
              onTap: () => context.push('/points'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildValueCard(dynamic s) {
    final valueNum = (_team?['squadValue'] as num?)?.toDouble() ?? 0.0;
    final bankNum = (_team?['bank'] as num?)?.toDouble() ?? EflCurrency.initialBudgetMillions;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                children: [
                  Text(s.squadValue, style: const TextStyle(fontSize: 12, color: EflColors.lightMuted)),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      EflCurrency.formatMillions(valueNum, isArabic: s.isAr),
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
                    ),
                  ),
                ],
              ),
            ),
            Container(width: 1, height: 34, color: Theme.of(context).colorScheme.outline),
            Expanded(
              child: Column(
                children: [
                  Text(s.inTheBank, style: const TextStyle(fontSize: 12, color: EflColors.lightMuted)),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      EflCurrency.formatMillions(bankNum, isArabic: s.isAr),
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: EflColors.green,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSponsoredCupCard(Map<String, dynamic> reward) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: EflColors.navy,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: EflColors.gold.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: EflColors.gold,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Sponsored · Free Entry',
                  style: TextStyle(color: EflColors.navyDark, fontSize: 10.5, fontWeight: FontWeight.w800),
                ),
              ),
              const Spacer(),
              Text(
                reward['gwRange']?.toString() ?? '',
                style: const TextStyle(color: EflColors.gold, fontSize: 11.5, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            reward['title']?.toString() ?? '',
            style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            reward['description']?.toString() ?? '',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.78), fontSize: 12),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(120, 36),
                padding: const EdgeInsets.symmetric(horizontal: 16),
              ),
              onPressed: () => context.push('/rewards'),
              child: const Text('View Prizes', style: TextStyle(fontSize: 12)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFixturesPreview() {
    final all = (_currentGw?['fixtures'] as List?) ?? [];
    final fixtures = _fixturesTab == 0
        ? all.where((f) => f['status'] != 'FT').take(4).toList()
        : _recentResults.isNotEmpty
            ? _recentResults
            : all.where((f) => f['status'] == 'FT').take(4).toList();

    if (fixtures.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const Icon(Icons.calendar_today, color: EflColors.gold, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _fixturesTab == 0
                      ? 'No live or upcoming fixtures synced yet.'
                      : 'No completed fixtures yet.',
                  style: const TextStyle(fontSize: 13),
                ),
              ),
              TextButton(
                onPressed: () => context.push('/gameweek'),
                child: const Text('Open Center'),
              ),
            ],
          ),
        ),
      );
    }

    return Card(
      child: Column(
        children: fixtures.map((f) {
          final home = f['homeClub']?['name']?.toString() ?? '';
          final away = f['awayClub']?['name']?.toString() ?? '';
          final status = f['status']?.toString() ?? 'NS';
          final isLive = status == 'LIVE' || status == 'HT';
          final scoreText = isLive
              ? 'LIVE ${f['minute'] ?? ''}\' · ${f['homeScore'] ?? 0}-${f['awayScore'] ?? 0}'
              : status == 'FT'
                  ? '${f['homeScore'] ?? 0} - ${f['awayScore'] ?? 0}'
                  : 'vs';
          return ListTile(
            dense: true,
            onTap: () => context.push('/match/${f['id']}'),
            title: Row(
              children: [
                Expanded(child: Text(home, style: const TextStyle(fontWeight: FontWeight.w700))),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: isLive ? EflColors.red : EflColors.lightSurfaceAlt,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    scoreText,
                    style: TextStyle(
                      color: isLive ? Colors.white : EflColors.navy,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    away,
                    textAlign: TextAlign.end,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildTopPlayerTile(Map<String, dynamic> p, bool isArabic) {
    final club = p['club'] as Map<String, dynamic>?;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: () => context.push('/player/${p['id']}'),
        leading: ClubBadge(
          code: club?['shortCode']?.toString() ?? 'EFL',
          colorHex: club?['primaryColor']?.toString(),
          logoUrl: club?['logoUrl']?.toString(),
          size: 40,
        ),
        title: Text(
          p['name']?.toString() ?? '',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
        ),
        subtitle: Text(
          '${p['position']} · ${EflCurrency.formatMillions(p['price'] as num?, isArabic: isArabic)}',
          style: const TextStyle(fontSize: 12),
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: EflColors.redSoft,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            '${p['totalPoints'] ?? 0} pts',
            style: const TextStyle(color: EflColors.red, fontWeight: FontWeight.w800, fontSize: 12),
          ),
        ),
      ),
    );
  }
}
