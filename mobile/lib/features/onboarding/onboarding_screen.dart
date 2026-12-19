import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/l10n/efl_currency.dart';
import '../../core/theme/efl_colors.dart';
import '../../providers/app_providers.dart';
import '../../shared/widgets/efl_app_bar.dart';
import '../../shared/widgets/efl_widgets.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  int _step = 0; // 0 = Club & Name, 1 = Select Squad, 2 = Confirm
  final _teamNameCtrl = TextEditingController();
  bool _loading = true;
  bool _submitting = false;
  bool _agreed = true;
  String? _error;

  List<dynamic> _clubs = [];
  List<dynamic> _players = [];
  String? _favoriteClubId;
  String _posFilter = 'GK';
  final List<Map<String, dynamic>> _selected = [];
  String? _captainId;
  String? _viceCaptainId;

  final _limits = const {'GK': 2, 'DEF': 5, 'MID': 5, 'FWD': 3};

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final api = ref.read(apiClientProvider);
      final results = await Future.wait([
        api.get('/football/clubs'),
        api.get('/football/players', query: {'position': 'GK', 'limit': 100}),
        api.get('/football/players', query: {'position': 'DEF', 'limit': 100}),
        api.get('/football/players', query: {'position': 'MID', 'limit': 100}),
        api.get('/football/players', query: {'position': 'FWD', 'limit': 100}),
      ]);
      final clubsRes = results[0];
      final allPlayers = <dynamic>[];
      for (var i = 1; i <= 4; i++) {
        allPlayers.addAll(((results[i] as Map?)?['items'] as List?) ?? []);
      }
      setState(() {
        _clubs = (clubsRes as List?) ?? [];
        _players = allPlayers;
        if (_clubs.isNotEmpty) _favoriteClubId = _clubs.first['id']?.toString();
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  double get _spent =>
      _selected.fold(0.0, (sum, p) => sum + ((p['price'] as num?)?.toDouble() ?? 0.0));
  double get _remaining =>
      ((EflCurrency.initialBudgetMillions - _spent) * 10).round() / 10;

  int _posCount(String pos) => _selected.where((p) => p['position'] == pos).length;

  Future<void> _autoPick() async {
    try {
      final api = ref.read(apiClientProvider);
      final res = await api.post('/fantasy/team/auto-pick') as Map<String, dynamic>;
      final list = (res['players'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      setState(() {
        _selected
          ..clear()
          ..addAll(list);
        if (_selected.isNotEmpty) {
          _captainId = _selected.firstWhere((p) => p['position'] == 'MID', orElse: () => _selected.first)['id'];
          _viceCaptainId = _selected.firstWhere((p) => p['id'] != _captainId, orElse: () => _selected.first)['id'];
        }
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  void _togglePlayer(Map<String, dynamic> p) {
    final exists = _selected.any((x) => x['id'] == p['id']);
    if (exists) {
      setState(() => _selected.removeWhere((x) => x['id'] == p['id']));
      return;
    }
    final pos = p['position']?.toString() ?? 'MID';
    if (_posCount(pos) >= (_limits[pos] ?? 0)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Maximum ${_limits[pos]} $pos players reached.')),
      );
      return;
    }
    final clubCount = _selected.where((x) => x['clubId'] == p['clubId']).length;
    if (clubCount >= 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Maximum 3 players allowed from any club.')),
      );
      return;
    }
    final price = (p['price'] as num?)?.toDouble() ?? 0.0;
    if (_remaining < price) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Not enough remaining budget.')),
      );
      return;
    }
    setState(() => _selected.add(p));
  }

  Future<void> _confirmSquad() async {
    if (!_agreed || _selected.length != 15) return;
    setState(() => _submitting = true);
    try {
      final api = ref.read(apiClientProvider);
      await api.post('/fantasy/team', body: {
        'name': _teamNameCtrl.text.trim(),
        'favoriteClubId': _favoriteClubId,
        'playerIds': _selected.map((p) => p['id']).toList(),
        'captainId': _captainId ?? _selected.first['id'],
        'viceCaptainId': _viceCaptainId ?? _selected.last['id'],
        'formation': '3-4-3',
      });
      ref.read(authProvider.notifier).markTeamConfirmed();
      if (mounted) context.go('/home');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final titles = ['Step 1 of 3 · Setup', 'Step 2 of 3 · Select Squad', 'Step 3 of 3 · Confirm'];
    final subtitles = [
      'EFL Onboarding',
      _teamNameCtrl.text.isEmpty ? 'Select 15 Players' : _teamNameCtrl.text,
      'Ready for the Season',
    ];

    return Scaffold(
      appBar: EflAppBar(
        title: titles[_step],
        subtitle: subtitles[_step],
        showBack: _step > 0,
        showBell: false,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? EflStatusView(
                  icon: Icons.cloud_off,
                  title: 'Could not load Egyptian League data',
                  message: _error,
                  actionLabel: 'Retry',
                  onAction: _loadData,
                )
              : _step == 0
                  ? _buildStepOne()
                  : _step == 1
                      ? _buildStepTwo()
                      : _buildStepThree(),
    );
  }

  Widget _buildStepOne() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: EflColors.redSoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '15 Players · ${EflCurrency.formatMillions(EflCurrency.initialBudgetMillions)} Budget',
                        style: const TextStyle(
                          color: EflColors.red,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      const Text(
                        'Max 3 players from any Egyptian Premier League club.',
                        style: TextStyle(color: EflColors.red, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.sports_soccer, color: EflColors.red, size: 28),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Create Fantasy Team Name',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _teamNameCtrl,
                    decoration: const InputDecoration(hintText: 'e.g. Nile Eagles FC'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Select Favorite Egyptian Club',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: MediaQuery.sizeOf(context).width >= 600 ? 3 : 2,
              childAspectRatio: MediaQuery.sizeOf(context).width < 360 ? 2.1 : 2.5,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
            ),
            itemCount: _clubs.length,
            itemBuilder: (_, i) {
              final c = _clubs[i] as Map<String, dynamic>;
              final selected = c['id'] == _favoriteClubId;
              return InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => setState(() => _favoriteClubId = c['id']?.toString()),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: selected ? EflColors.redSoft : Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: selected ? EflColors.red : Theme.of(context).colorScheme.outline,
                      width: selected ? 1.6 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      ClubBadge(
                        code: c['shortCode']?.toString() ?? 'EFL',
                        colorHex: c['primaryColor']?.toString(),
                        logoUrl: c['logoUrl']?.toString(),
                        size: 34,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          c['name']?.toString() ?? '',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 22),
          ElevatedButton(
            onPressed: () {
              if (_teamNameCtrl.text.trim().length < 2) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please enter a team name.')),
                );
                return;
              }
              setState(() => _step = 1);
            },
            child: const Text('Next: Select 15 Players'),
          ),
        ],
      ),
    );
  }

  Widget _buildStepTwo() {
    final filtered = _players.where((p) => p['position'] == _posFilter).toList();

    return Column(
      children: [
        Container(
          color: Theme.of(context).colorScheme.surface,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Selected', style: TextStyle(fontSize: 11, color: EflColors.lightMuted)),
                  Text(
                    '${_selected.length} / 15',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: EflColors.green,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 24),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Remaining', style: TextStyle(fontSize: 11, color: EflColors.lightMuted)),
                  Text(
                    EflCurrency.formatMillions(_remaining),
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                  ),
                ],
              ),
              const Spacer(),
              TextButton(
                style: TextButton.styleFrom(
                  backgroundColor: EflColors.redSoft,
                  foregroundColor: EflColors.red,
                ),
                onPressed: _autoPick,
                child: const Text('Auto-Pick', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
          child: Row(
            children: ['GK', 'DEF', 'MID', 'FWD'].map((pos) {
              final active = _posFilter == pos;
              final count = _posCount(pos);
              final limit = _limits[pos]!;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => setState(() => _posFilter = pos),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: active ? EflColors.navy : EflColors.redSoft,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Center(
                        child: Text(
                          '$pos $count/$limit',
                          style: TextStyle(
                            color: active ? Colors.white : EflColors.red,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? const EflStatusView(
                  icon: Icons.people_outline,
                  title: 'No players found for this position',
                  message: 'Sync Egyptian Premier League players from SoccerDataAPI on the backend.',
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  itemCount: filtered.length,
                  itemBuilder: (_, i) {
                    final p = filtered[i] as Map<String, dynamic>;
                    final club = p['club'] as Map<String, dynamic>?;
                    final isPicked = _selected.any((x) => x['id'] == p['id']);
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: ClubBadge(
                          code: club?['shortCode']?.toString() ?? 'EFL',
                          colorHex: club?['primaryColor']?.toString(),
                          logoUrl: club?['logoUrl']?.toString(),
                          size: 38,
                        ),
                        title: Text(
                          p['name']?.toString() ?? '',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                        ),
                        subtitle: Text(
                          '${club?['shortCode'] ?? ''} · ${p['position']} · ${EflCurrency.formatMillions(p['price'] as num?)}',
                          style: const TextStyle(fontSize: 12),
                        ),
                        trailing: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(86, 34),
                            backgroundColor: isPicked ? EflColors.green : EflColors.navy,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                          ),
                          onPressed: () => _togglePlayer(p),
                          child: Text(isPicked ? 'Selected' : 'Pick', style: const TextStyle(fontSize: 12)),
                        ),
                      ),
                    );
                  },
                ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: ElevatedButton(
            onPressed: _selected.length == 15
                ? () {
                    _captainId ??= _selected.first['id'];
                    _viceCaptainId ??= _selected.length > 1 ? _selected[1]['id'] : _selected.first['id'];
                    setState(() => _step = 2);
                  }
                : null,
            child: Text('Review & Confirm Squad (${_selected.length}/15)'),
          ),
        ),
      ],
    );
  }

  Widget _buildStepThree() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Container(
            width: double.infinity,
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
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: EflColors.gold,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'Squad Complete · 15/15',
                        style: TextStyle(
                          color: EflColors.navyDark,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const Spacer(),
                    const Text(
                      '3-4-3',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  _teamNameCtrl.text.trim(),
                  style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 4),
                Text(
                  'Remaining Bank: ${EflCurrency.formatMillions(_remaining)}',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.78), fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Captaincy Selection',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _captainId,
                    decoration: const InputDecoration(labelText: 'Captain (2x)'),
                    items: _selected
                        .map((p) => DropdownMenuItem(
                              value: p['id'].toString(),
                              child: Text('${p['name']} (${p['position']})'),
                            ))
                        .toList(),
                    onChanged: (v) => setState(() => _captainId = v),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _viceCaptainId,
                    decoration: const InputDecoration(labelText: 'Vice-Captain'),
                    items: _selected
                        .map((p) => DropdownMenuItem(
                              value: p['id'].toString(),
                              child: Text('${p['name']} (${p['position']})'),
                            ))
                        .toList(),
                    onChanged: (v) => setState(() => _viceCaptainId = v),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          CheckboxListTile(
            value: _agreed,
            activeColor: EflColors.red,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            tileColor: Theme.of(context).colorScheme.surface,
            title: const Text(
              'I agree to the EFL Official Rules & Free-to-Play Terms.',
              style: TextStyle(fontSize: 13),
            ),
            onChanged: (v) => setState(() => _agreed = v ?? false),
          ),
          const SizedBox(height: 18),
          ElevatedButton(
            onPressed: (_agreed && !_submitting) ? _confirmSquad : null,
            child: _submitting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Text('Confirm Squad & Enter EFL'),
          ),
        ],
      ),
    );
  }
}
