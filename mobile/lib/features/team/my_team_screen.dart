import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/l10n/efl_currency.dart';
import '../../core/theme/efl_colors.dart';
import '../../providers/app_providers.dart';
import '../../shared/widgets/efl_app_bar.dart';
import '../../shared/widgets/efl_widgets.dart';
import '../../shared/widgets/football_pitch.dart';

class MyTeamScreen extends ConsumerStatefulWidget {
  const MyTeamScreen({super.key});

  @override
  ConsumerState<MyTeamScreen> createState() => _MyTeamScreenState();
}

class _MyTeamScreenState extends ConsumerState<MyTeamScreen> {
  bool _loading = true;
  bool _saving = false;
  String? _error;
  Map<String, dynamic>? _team;
  List<Map<String, dynamic>> _slots = [];
  String? _captainId;
  String? _viceCaptainId;

  @override
  void initState() {
    super.initState();
    _loadTeam();
  }

  Future<void> _loadTeam() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final api = ref.read(apiClientProvider);
      final res = await api.get('/fantasy/team') as Map<String, dynamic>?;
      setState(() {
        _team = res;
        _slots = ((res?['players'] as List?) ?? []).cast<Map<String, dynamic>>().map((e) => Map<String, dynamic>.from(e)).toList();
        _captainId = res?['captainId']?.toString();
        _viceCaptainId = res?['viceCaptainId']?.toString();
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _saveLineup() async {
    if (_team == null) return;
    final starters = _slots.where((s) => s['isStarting'] == true).toList();
    final bench = _slots.where((s) => s['isStarting'] != true).toList();
    if (starters.length != 11 || bench.length != 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lineup must have 11 starters and 4 bench players.')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      await ref.read(apiClientProvider).put('/fantasy/team/lineup', body: {
        'startingPlayerIds': starters.map((s) => s['playerId']).toList(),
        'benchOrderIds': bench.map((s) => s['playerId']).toList(),
        'captainId': _captainId,
        'viceCaptainId': _viceCaptainId,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: EflColors.green,
            content: Text('Team lineup saved successfully.'),
          ),
        );
      }
      _loadTeam();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _applyFormation(String code) {
    final parts = code.split('-').map((e) => int.tryParse(e) ?? 0).toList();
    if (parts.length != 3 || _slots.length != 15) return;
    final needDef = parts[0];
    final needMid = parts[1];
    final needFwd = parts[2];

    final gks = _slots.where((s) => s['player']?['position'] == 'GK').toList();
    final defs = _slots.where((s) => s['player']?['position'] == 'DEF').toList();
    final mids = _slots.where((s) => s['player']?['position'] == 'MID').toList();
    final fwds = _slots.where((s) => s['player']?['position'] == 'FWD').toList();

    final starters = <Map<String, dynamic>>[
      ...gks.take(1),
      ...defs.take(needDef),
      ...mids.take(needMid),
      ...fwds.take(needFwd),
    ];
    final starterIds = starters.map((s) => s['playerId']).toSet();
    final bench = _slots.where((s) => !starterIds.contains(s['playerId'])).toList();

    setState(() {
      _team = {...?_team, 'formation': code};
      for (final s in starters) {
        s['isStarting'] = true;
        s['benchOrder'] = null;
      }
      for (var i = 0; i < bench.length; i++) {
        bench[i]['isStarting'] = false;
        bench[i]['benchOrder'] = i + 1;
      }
      _slots = [...starters, ...bench];
    });
  }

  void _openFormationPicker() {
    const formations = ['3-4-3', '3-5-2', '4-3-3', '4-4-2', '4-5-1', '5-3-2', '5-4-1'];
    final current = _team?['formation']?.toString() ?? '3-4-3';
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Select Formation', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: formations.map((f) {
                  final active = f == current;
                  return ChoiceChip(
                    label: Text(f, style: TextStyle(fontWeight: FontWeight.w800, color: active ? Colors.white : null)),
                    selected: active,
                    selectedColor: EflColors.navy,
                    onSelected: (_) {
                      Navigator.pop(sheetContext);
                      _applyFormation(f);
                    },
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openPlayerActions(Map<String, dynamic> slot) {
    final player = slot['player'] as Map<String, dynamic>;
    final playerId = slot['playerId'].toString();
    final isStarting = slot['isStarting'] == true;

    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                player['name']?.toString() ?? '',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
              ),
              Text(
                '${player['club']?['name'] ?? ''} · ${player['position']} · ${EflCurrency.formatMillions(player['price'] as num?)}',
                style: const TextStyle(color: EflColors.lightMuted, fontSize: 13),
              ),
              const SizedBox(height: 14),
              if (isStarting) ...[
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: EflColors.gold,
                    child: Text('C', style: TextStyle(color: EflColors.navyDark, fontWeight: FontWeight.w900)),
                  ),
                  title: const Text('Make Captain (2x)'),
                  onTap: () {
                    setState(() => _captainId = playerId);
                    Navigator.pop(sheetContext);
                  },
                ),
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: EflColors.navy,
                    child: Text('V', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
                  ),
                  title: const Text('Make Vice-Captain'),
                  onTap: () {
                    setState(() => _viceCaptainId = playerId);
                    Navigator.pop(sheetContext);
                  },
                ),
              ],
              ListTile(
                leading: const Icon(Icons.swap_vert, color: EflColors.green),
                title: Text(isStarting ? 'Move to Bench' : 'Move to Starting XI'),
                onTap: () {
                  setState(() => slot['isStarting'] = !isStarting);
                  Navigator.pop(sheetContext);
                },
              ),
              ListTile(
                leading: const Icon(Icons.person_search, color: EflColors.navy),
                title: const Text('View Player Profile'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  context.push('/player/$playerId');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appSettingsProvider).strings;

    if (_loading) {
      return const Scaffold(
        appBar: EflAppBar(),
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null) {
      return Scaffold(
        appBar: const EflAppBar(),
        body: EflStatusView(
          icon: Icons.error_outline,
          title: 'Could not load your team',
          message: _error,
          actionLabel: 'Retry',
          onAction: _loadTeam,
        ),
      );
    }

    if (_team == null) {
      return Scaffold(
        appBar: const EflAppBar(),
        body: EflStatusView(
          icon: Icons.stadium_outlined,
          title: 'No Fantasy Team Yet',
          message: 'Complete onboarding to pick your 15 Egyptian Premier League players.',
          actionLabel: 'Create Team',
          onAction: () => context.go('/onboarding'),
        ),
      );
    }

    final starters = _slots.where((x) => x['isStarting'] == true).toList();
    final bench = _slots.where((x) => x['isStarting'] != true).toList();

    final pitchNodes = starters.map((slot) {
      final p = slot['player'] as Map<String, dynamic>;
      final club = p['club'] as Map<String, dynamic>?;
      final gp = slot['currentGwPoints'] as Map<String, dynamic>?;
      final isCap = slot['playerId'] == _captainId;
      final basePts = (gp?['totalPoints'] as num?)?.toInt() ?? (p['totalPoints'] as num?)?.toInt() ?? 0;
      return PitchPlayerNode(
        id: slot['playerId'].toString(),
        name: p['displayName']?.toString() ?? p['name']?.toString() ?? '',
        clubCode: club?['shortCode']?.toString() ?? 'EFL',
        clubColorHex: club?['primaryColor']?.toString() ?? '#C62828',
        position: p['position']?.toString() ?? 'MID',
        shirtNumber: (p['shirtNumber'] as num?)?.toInt() ?? 0,
        price: (p['price'] as num?)?.toDouble() ?? 5.0,
        points: isCap ? basePts * 2 : basePts,
        isCaptain: isCap,
        isViceCaptain: slot['playerId'] == _viceCaptainId,
      );
    }).toList();

    final gwNum = _team?['currentGameweek']?['number'] ?? '—';
    final bank = (_team?['bank'] as num?)?.toStringAsFixed(1) ?? '0.0';
    final value = (_team?['squadValue'] as num?)?.toStringAsFixed(1) ?? '0.0';
    final formation = _team?['formation']?.toString() ?? '3-4-3';

    return Scaffold(
      appBar: const EflAppBar(),
      body: RefreshIndicator(
        onRefresh: _loadTeam,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(14),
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
                          'My Team · GW $gwNum',
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                        ),
                        Text(
                          'Bank: ${EflCurrency.formatMillions(double.tryParse(bank) ?? 0)} · Value: ${EflCurrency.formatMillions(double.tryParse(value) ?? 0)}',
                          style: const TextStyle(fontSize: 12.5, color: EflColors.lightMuted),
                        ),
                      ],
                    ),
                  ),
                  InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: _openFormationPicker,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: EflColors.lightSurfaceAlt,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: EflColors.lightBorder),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            formation,
                            style: const TextStyle(fontWeight: FontWeight.w800, color: EflColors.navy),
                          ),
                          const SizedBox(width: 4),
                          const Icon(Icons.keyboard_arrow_down, size: 16, color: EflColors.navy),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: () => context.push('/chips'),
                    icon: const Icon(Icons.bolt, size: 17, color: EflColors.gold),
                    label: Text(s.chips),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: () => context.push('/points'),
                    icon: const Icon(Icons.insights, size: 17, color: EflColors.navy),
                    label: const Text('Live Pts'),
                  ),
                  const Spacer(),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(124, 38),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    onPressed: _saving ? null : _saveLineup,
                    icon: const Icon(Icons.check_circle_outline, size: 17),
                    label: Text(_saving ? '...' : s.saveTeam, style: const TextStyle(fontSize: 12.5)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              FootballPitch(
                players: pitchNodes,
                onPlayerTap: (node) {
                  final slot = _slots.firstWhere((x) => x['playerId'].toString() == node.id);
                  _openPlayerActions(slot);
                },
              ),
              const SizedBox(height: 14),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            s.substitutesBench,
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                          ),
                          const Spacer(),
                          const Text(
                            'Tap player for Captain/Sub',
                            style: TextStyle(fontSize: 11, color: EflColors.lightMuted),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: bench.map((slot) {
                          final p = slot['player'] as Map<String, dynamic>;
                          final club = p['club'] as Map<String, dynamic>?;
                          return Expanded(
                            child: GestureDetector(
                              onTap: () => _openPlayerActions(slot),
                              child: Container(
                                margin: const EdgeInsets.symmetric(horizontal: 3),
                                padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                                decoration: BoxDecoration(
                                  color: Theme.of(context).brightness == Brightness.dark
                                      ? EflColors.darkSurfaceAlt
                                      : EflColors.lightSurfaceAlt,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Column(
                                  children: [
                                    Text(
                                      p['position']?.toString() ?? '',
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        color: EflColors.lightMuted,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    ClubBadge(
                                      code: club?['shortCode']?.toString() ?? 'EFL',
                                      colorHex: club?['primaryColor']?.toString(),
                                      logoUrl: club?['logoUrl']?.toString(),
                                      size: 32,
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      p['displayName']?.toString() ?? '',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700),
                                    ),
                                    Text(
                                      '${p['totalPoints'] ?? 0} pts',
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        color: EflColors.green,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
