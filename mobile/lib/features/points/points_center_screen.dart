import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/efl_colors.dart';
import '../../providers/app_providers.dart';
import '../../shared/widgets/efl_app_bar.dart';
import '../../shared/widgets/efl_widgets.dart';

class PointsCenterScreen extends ConsumerStatefulWidget {
  const PointsCenterScreen({super.key});

  @override
  ConsumerState<PointsCenterScreen> createState() => _PointsCenterScreenState();
}

class _PointsCenterScreenState extends ConsumerState<PointsCenterScreen> {
  int _tab = 0; // 0 = All, 1 = Starting, 2 = Bench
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
      final res = await ref.read(apiClientProvider).get('/fantasy/points');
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
    final summary = _data?['summary'] as Map<String, dynamic>?;
    final gw = _data?['gameweek'] as Map<String, dynamic>?;
    final players = (_data?['players'] as List?) ?? [];
    final history = (_data?['history'] as List?) ?? [];

    final filtered = _tab == 1
        ? players.where((p) => p['isStarting'] == true).toList()
        : _tab == 2
            ? players.where((p) => p['isStarting'] != true).toList()
            : players;

    return Scaffold(
      appBar: EflAppBar(
        title: gw != null ? 'GW ${gw['number']} Live Points' : 'Points Center',
        subtitle: 'Provisional & Confirmed',
        showBack: true,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _data == null
              ? const EflStatusView(icon: Icons.insights, title: 'No team points yet')
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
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
                              Text(
                                gw != null ? 'GW ${gw['number']} Live Points' : 'Live Points',
                                style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800),
                              ),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                decoration: BoxDecoration(color: EflColors.red, borderRadius: BorderRadius.circular(12)),
                                child: const Text('LIVE · Provisional', style: TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w800)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '${summary?['rawPoints'] ?? 0}',
                                style: const TextStyle(color: EflColors.gold, fontSize: 40, fontWeight: FontWeight.w900),
                              ),
                              const Spacer(),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  const Text('GW Average', style: TextStyle(color: Colors.white70, fontSize: 11)),
                                  Text('${(summary?['gwAverage'] as num?)?.toStringAsFixed(0) ?? '0'}', style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                                ],
                              ),
                            ],
                          ),
                          const Divider(color: Colors.white24, height: 22),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _mini('Starting XI', '${summary?['startingPoints'] ?? 0}'),
                              _mini('Captain Bonus', '+${summary?['captainBonus'] ?? 0}'),
                              _mini('Bench', '${summary?['benchPoints'] ?? 0}'),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    EflSegmentedTabs(
                      tabs: ['All (${players.length})', 'XI (11)', 'Bench (4)'],
                      selectedIndex: _tab,
                      onChanged: (i) => setState(() => _tab = i),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Text('PLAYER PERFORMANCE', style: TextStyle(fontSize: 10, color: EflColors.gold, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
                        const Spacer(),
                        TextButton(
                          onPressed: () => context.push('/gameweek'),
                          child: const Text('Match Center →', style: TextStyle(color: EflColors.red, fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                    ...filtered.map((item) {
                      final p = item['player'] as Map<String, dynamic>;
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          onTap: () => context.push('/player/${p['id']}'),
                          leading: ClubBadge(
                            code: p['club']?['shortCode']?.toString() ?? 'EFL',
                            colorHex: p['club']?['primaryColor']?.toString(),
                            logoUrl: p['club']?['logoUrl']?.toString(),
                            size: 38,
                          ),
                          title: Row(
                            children: [
                              if (item['isCaptain'] == true) ...[
                                const CircleAvatar(
                                  radius: 9,
                                  backgroundColor: EflColors.gold,
                                  child: Text('C', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: EflColors.navyDark)),
                                ),
                                const SizedBox(width: 6),
                              ],
                              Expanded(
                                child: Text(p['name']?.toString() ?? '', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5), overflow: TextOverflow.ellipsis),
                              ),
                            ],
                          ),
                          subtitle: Text(
                            item['isStarting'] == true
                                ? '${item['minutes'] ?? 0}\' · Base ${item['basePoints'] ?? 0} × ${item['multiplier'] ?? 1}'
                                : 'Bench',
                            style: const TextStyle(fontSize: 11.5),
                          ),
                          trailing: Text(
                            '${item['finalPoints'] ?? 0}',
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: EflColors.green),
                          ),
                        ),
                      );
                    }),
                    if (history.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('GAMEWEEK FORM · LAST 5', style: TextStyle(fontSize: 11, color: EflColors.gold, fontWeight: FontWeight.w900, letterSpacing: 0.8)),
                              const SizedBox(height: 14),
                              SizedBox(
                                height: 140,
                                child: BarChart(
                                  BarChartData(
                                    gridData: const FlGridData(show: false),
                                    borderData: FlBorderData(show: false),
                                    titlesData: const FlTitlesData(
                                      leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                      rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                      topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                      bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                    ),
                                    barGroups: List.generate(history.length, (i) {
                                      final pts = (history[i]['netPoints'] as num?)?.toDouble() ?? 0;
                                      return BarChartGroupData(
                                        x: i,
                                        barRods: [
                                          BarChartRodData(
                                            toY: pts,
                                            width: 28,
                                            borderRadius: BorderRadius.circular(6),
                                            color: i == history.length - 1 ? EflColors.gold : (Theme.of(context).brightness == Brightness.dark ? EflColors.darkBorder : EflColors.lightBorder),
                                          ),
                                        ],
                                      );
                                    }),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
    );
  }

  Widget _mini(String label, String val) => Column(
        children: [
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
          Text(val, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800)),
        ],
      );
}
