
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/efl_colors.dart';
import '../../providers/app_providers.dart';
import '../../shared/widgets/efl_app_bar.dart';
import '../../shared/widgets/efl_widgets.dart';

class PlayerProfileScreen extends ConsumerStatefulWidget {
  const PlayerProfileScreen({super.key, required this.playerId});

  final String playerId;

  @override
  ConsumerState<PlayerProfileScreen> createState() =>
      _PlayerProfileScreenState();
}

class _PlayerProfileScreenState
    extends ConsumerState<PlayerProfileScreen> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _player;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final res = await ref
          .read(apiClientProvider)
          .get('/football/players/${widget.playerId}');

      if (!mounted) return;

      setState(() {
        _player = res == null
            ? null
            : Map<String, dynamic>.from(res as Map);
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _player;

    final club = p?['club'] is Map
        ? p!['club'] as Map
        : null;

    final stats = p?['statistics'] is Map
        ? p!['statistics'] as Map
        : null;

    final gwPts = (p?['gwPoints'] as List?) ?? [];
    final fixtures = (p?['upcomingFixtures'] as List?) ?? [];

    return Scaffold(
      appBar: const EflAppBar(
        title: 'Player Profile',
        showBack: true,
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : _error != null || p == null
              ? EflStatusView(
                  icon: Icons.error_outline,
                  title: 'Player not found',
                  message: _error,
                )
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    // Player Header
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: EflColors.navy,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: EflColors.gold.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              PlayerAvatar(
                                photoUrl: p['photoUrl']?.toString(),
                                clubCode: club?['shortCode']?.toString() ?? 'EFL',
                                clubColorHex:
                                    club?['primaryColor']?.toString(),
                                clubLogoUrl: club?['logoUrl']?.toString(),
                                size: 62,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        _chip(
                                          p['position']?.toString() ?? '',
                                          EflColors.gold,
                                          EflColors.navyDark,
                                        ),
                                        const SizedBox(width: 6),
                                        _chip(
                                          '${p['status']} · ${p['chanceOfPlaying'] ?? 100}%',
                                          EflColors.green,
                                          Colors.white,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      p['name']?.toString() ?? '',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 20,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    Text(
                                      '${club?['name'] ?? ''} ${p['shirtNumber'] != null ? '· #${p['shirtNumber']}' : ''}',
                                      style: TextStyle(
                                        color: Colors.white.withValues(
                                          alpha: 0.72,
                                        ),
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const Divider(
                            color: Colors.white24,
                            height: 24,
                          ),
                          Row(
                            mainAxisAlignment:
                                MainAxisAlignment.spaceAround,
                            children: [
                              _heroStat(
                                '${p['rating'] ?? 70}',
                                'Rating',
                                EflColors.gold,
                              ),
                              _heroStat(
                                'EGP ${(p['price'] as num?)?.toStringAsFixed(1) ?? '0.0'}M',
                                'Price',
                                Colors.white,
                              ),
                              _heroStat(
                                '${p['totalPoints'] ?? 0}',
                                'Total Pts',
                                Colors.white,
                              ),
                              _heroStat(
                                '${(p['form'] as num?)?.toStringAsFixed(1) ?? '0.0'}',
                                'Form',
                                Colors.white,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Actions
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => context.go('/transfers'),
                            icon: const Icon(
                              Icons.add_circle_outline,
                              size: 17,
                            ),
                            label: const Text(
                              'Transfers',
                              style: TextStyle(fontSize: 13),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: EflColors.navy,
                            ),
                            onPressed: () => context.push(
                              '/compare?a=${widget.playerId}',
                            ),
                            icon: const Icon(
                              Icons.compare_arrows,
                              size: 17,
                            ),
                            label: const Text(
                              'Compare',
                              style: TextStyle(fontSize: 13),
                            ),
                          ),
                        ),
                      ],
                    ),

                    // Points Trend
                    if (gwPts.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Points Trend',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 14),
                              SizedBox(
                                height: 150,
                                child: LineChart(
                                  LineChartData(
                                    gridData: const FlGridData(
                                      show: false,
                                    ),
                                    borderData: FlBorderData(
                                      show: false,
                                    ),
                                    titlesData: const FlTitlesData(
                                      leftTitles: AxisTitles(
                                        sideTitles: SideTitles(
                                          showTitles: false,
                                        ),
                                      ),
                                      rightTitles: AxisTitles(
                                        sideTitles: SideTitles(
                                          showTitles: false,
                                        ),
                                      ),
                                      topTitles: AxisTitles(
                                        sideTitles: SideTitles(
                                          showTitles: false,
                                        ),
                                      ),
                                      bottomTitles: AxisTitles(
                                        sideTitles: SideTitles(
                                          showTitles: false,
                                        ),
                                      ),
                                    ),
                                    lineBarsData: [
                                      LineChartBarData(
                                        isCurved: true,
                                        color: EflColors.red,
                                        barWidth: 3,
                                        dotData: const FlDotData(
                                          show: true,
                                        ),
                                        belowBarData: BarAreaData(
                                          show: true,
                                          color: EflColors.gold.withValues(
                                            alpha: 0.2,
                                          ),
                                        ),
                                        spots: List.generate(
                                          gwPts.length,
                                          (i) {
                                            final point =
                                                gwPts[i] is Map
                                                    ? gwPts[i] as Map
                                                    : <dynamic, dynamic>{};

                                            final pts =
                                                (point['totalPoints']
                                                        as num?)
                                                    ?.toDouble() ??
                                                    0;

                                            return FlSpot(
                                              i.toDouble(),
                                              pts,
                                            );
                                          },
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],

                    // Season Statistics
                    const SizedBox(height: 14),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Season Statistics',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 12),
                            GridView.count(
                              crossAxisCount: 3,
                              shrinkWrap: true,
                              physics:
                                  const NeverScrollableScrollPhysics(),
                              childAspectRatio: 1.5,
                              mainAxisSpacing: 8,
                              crossAxisSpacing: 8,
                              children: [
                                _statTile(
                                  'Goals',
                                  '${stats?['goals'] ?? 0}',
                                ),
                                _statTile(
                                  'Assists',
                                  '${stats?['assists'] ?? 0}',
                                ),
                                _statTile(
                                  'Clean Sheets',
                                  '${stats?['cleanSheets'] ?? 0}',
                                ),
                                _statTile(
                                  'Bonus Pts',
                                  '${stats?['bonusPoints'] ?? 0}',
                                ),
                                _statTile(
                                  'Yellow',
                                  '${stats?['yellowCards'] ?? 0}',
                                ),
                                _statTile(
                                  'Minutes',
                                  '${stats?['minutes'] ?? 0}',
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Upcoming Fixtures
                    const SizedBox(height: 14),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Upcoming Fixtures',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 10),

                            if (fixtures.isEmpty)
                              const Text(
                                'No upcoming fixtures scheduled.',
                                style: TextStyle(
                                  color: EflColors.lightMuted,
                                ),
                              )
                            else
                              ...fixtures.map((f) {
                                final fixture = f is Map
                                    ? f
                                    : <dynamic, dynamic>{};

                                final homeClubId =
                                    fixture['homeClubId']?.toString();

                                final playerClubId =
                                    p['clubId']?.toString();

                                // Determine home or away
                                final bool isHome =
                                    homeClubId != null &&
                                    playerClubId != null &&
                                    homeClubId == playerClubId;

                                final homeClub =
                                    fixture['homeClub'] is Map
                                        ? fixture['homeClub'] as Map
                                        : null;

                                final awayClub =
                                    fixture['awayClub'] is Map
                                        ? fixture['awayClub'] as Map
                                        : null;

                                // Get opponent name without a nested
                                // null-aware index inside a ternary expression.
                                String opponent = 'Unknown';

                                if (isHome) {
                                  final awayName = awayClub == null
                                      ? null
                                      : awayClub['name'];
                                  opponent = awayName?.toString() ?? 'Unknown';
                                } else {
                                  final homeName = homeClub == null
                                      ? null
                                      : homeClub['name'];
                                  opponent = homeName?.toString() ?? 'Unknown';
                                }

                                // Read the correct fixture difficulty rating.
                                final dynamic rawFdr = isHome
                                    ? fixture['homeFdr']
                                    : fixture['awayFdr'];

                                final int fdr =
                                    rawFdr is num ? rawFdr.toInt() : 3;

                                return Padding(
                                  padding:
                                      const EdgeInsets.symmetric(
                                    vertical: 6,
                                  ),
                                  child: Row(
                                    children: [
                                      Text(
                                        'GW ${fixture['gameweek'] is Map ? fixture['gameweek']['number'] ?? '' : ''}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12.5,
                                        ),
                                      ),
                                      const Spacer(),
                                      Text(
                                        '$opponent (${isHome ? 'H' : 'A'})',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const Spacer(),
                                      FdrBadge(
                                        rating: fdr.toInt(),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }

  Widget _chip(
    String text,
    Color bg,
    Color fg,
  ) =>
      Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 8,
          vertical: 3,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          text,
          style: TextStyle(
            color: fg,
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
          ),
        ),
      );

  Widget _heroStat(
    String val,
    String label,
    Color color,
  ) =>
      Column(
        children: [
          Text(
            val,
            style: TextStyle(
              color: color,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.7),
              fontSize: 11,
            ),
          ),
        ],
      );

  Widget _statTile(
    String label,
    String val,
  ) =>
      Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.dark
              ? EflColors.darkSurfaceAlt
              : EflColors.lightSurfaceAlt,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 10.5,
                color: EflColors.lightMuted,
              ),
            ),
            Text(
              val,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      );
}
