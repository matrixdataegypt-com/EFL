import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/efl_colors.dart';
import '../../providers/app_providers.dart';
import '../../shared/widgets/efl_app_bar.dart';
import '../../shared/widgets/efl_widgets.dart';

class GameweekCenterScreen extends ConsumerStatefulWidget {
  const GameweekCenterScreen({super.key});

  @override
  ConsumerState<GameweekCenterScreen> createState() => _GameweekCenterScreenState();
}

class _GameweekCenterScreenState extends ConsumerState<GameweekCenterScreen> {
  int _tab = 0; // 0 = All, 1 = Live, 2 = Finished
  bool _loading = true;
  Map<String, dynamic>? _gw;
  List<dynamic> _allGws = [];
  List<dynamic> _fixtures = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({String? gameweekId}) async {
    setState(() => _loading = true);
    try {
      final api = ref.read(apiClientProvider);
      if (_allGws.isEmpty) {
        final gws = await api.get('/football/gameweeks') as List?;
        _allGws = gws ?? [];
      }
      Map<String, dynamic>? targetGw;
      List<dynamic> fixtures = [];
      if (gameweekId != null) {
        targetGw = _allGws.firstWhere(
          (g) => g['id'] == gameweekId,
          orElse: () => _gw,
        ) as Map<String, dynamic>?;
        final fx = await api.get('/football/fixtures', query: {'gameweekId': gameweekId}) as List?;
        fixtures = fx ?? [];
      } else {
        targetGw = await api.get('/football/gameweeks/current') as Map<String, dynamic>?;
        fixtures = (targetGw?['fixtures'] as List?) ?? [];
      }
      setState(() {
        _gw = targetGw;
        _fixtures = fixtures;
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final all = _fixtures;
    final live = all.where((f) => f['status'] == 'LIVE' || f['status'] == 'HT').toList();
    final finished = all.where((f) => f['status'] == 'FT').toList();
    final shown = _tab == 1 ? live : _tab == 2 ? finished : all;

    return Scaffold(
      appBar: EflAppBar(
        title: _gw != null ? 'Gameweek ${_gw!['number']} Center' : 'Gameweek Center',
        subtitle: '${live.length} live · ${finished.length} finished',
        showBack: true,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_allGws.isNotEmpty) ...[
                  DropdownButtonFormField<String>(
                    initialValue: _gw?['id']?.toString(),
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Select Gameweek',
                      isDense: true,
                    ),
                    items: _allGws
                        .map((g) => DropdownMenuItem<String>(
                              value: g['id'].toString(),
                              child: Text(
                                'GW ${g['number']} (${g['status']})',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ))
                        .toList(),
                    onChanged: (id) {
                      if (id != null) _load(gameweekId: id);
                    },
                  ),
                  const SizedBox(height: 12),
                ],
                EflSegmentedTabs(
                  tabs: ['All (${all.length})', 'Live (${live.length})', 'Finished (${finished.length})'],
                  selectedIndex: _tab,
                  onChanged: (i) => setState(() => _tab = i),
                ),
                const SizedBox(height: 14),
                if (shown.isEmpty)
                  const EflStatusView(
                    icon: Icons.sports_soccer_outlined,
                    title: 'No fixtures in this filter',
                    message: 'Sync fixtures from SoccerDataAPI on the backend.',
                  )
                else
                  ...shown.map((f) {
                    final status = f['status']?.toString() ?? 'NS';
                    final isLive = status == 'LIVE' || status == 'HT';
                    final isFt = status == 'FT';
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => context.push('/match/${f['id']}'),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      f['venue']?.toString() ?? '',
                                      style: const TextStyle(fontSize: 11, color: EflColors.lightMuted),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: isLive ? EflColors.red : EflColors.lightSurfaceAlt,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      isLive ? 'LIVE ${f['minute'] ?? ''}\'' : isFt ? 'FT' : 'Upcoming',
                                      style: TextStyle(
                                        color: isLive ? Colors.white : EflColors.navy,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      f['homeClub']?['name']?.toString() ?? '',
                                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                                    decoration: BoxDecoration(
                                      color: EflColors.navy,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Text(
                                      (isLive || isFt) ? '${f['homeScore'] ?? 0} - ${f['awayScore'] ?? 0}' : 'vs',
                                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      f['awayClub']?['name']?.toString() ?? '',
                                      textAlign: TextAlign.end,
                                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
              ],
            ),
    );
  }
}
