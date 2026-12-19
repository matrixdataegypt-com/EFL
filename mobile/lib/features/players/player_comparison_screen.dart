import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/efl_colors.dart';
import '../../providers/app_providers.dart';
import '../../shared/widgets/efl_app_bar.dart';
import '../../shared/widgets/efl_widgets.dart';

class PlayerComparisonScreen extends ConsumerStatefulWidget {
  const PlayerComparisonScreen({super.key, this.initialPlayerA});
  final String? initialPlayerA;

  @override
  ConsumerState<PlayerComparisonScreen> createState() => _PlayerComparisonScreenState();
}

class _PlayerComparisonScreenState extends ConsumerState<PlayerComparisonScreen> {
  bool _loading = true;
  List<dynamic> _allPlayers = [];
  String? _idA;
  String? _idB;
  Map<String, dynamic>? _compA;
  Map<String, dynamic>? _compB;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      final res = await ref.read(apiClientProvider).get('/football/players', query: {'limit': 50});
      final list = ((res as Map?)?['items'] as List?) ?? [];
      setState(() {
        _allPlayers = list;
        _idA = widget.initialPlayerA ?? (list.isNotEmpty ? list[0]['id'].toString() : null);
        _idB = list.length > 1 ? list[1]['id'].toString() : _idA;
      });
      await _compare();
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  Future<void> _compare() async {
    if (_idA == null || _idB == null) {
      setState(() => _loading = false);
      return;
    }
    setState(() => _loading = true);
    try {
      final res = await ref.read(apiClientProvider).get('/football/players/compare', query: {
        'playerA': _idA,
        'playerB': _idB,
      }) as Map<String, dynamic>;
      setState(() {
        _compA = res['playerA'] as Map<String, dynamic>?;
        _compB = res['playerB'] as Map<String, dynamic>?;
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const EflAppBar(
        title: 'Player Comparison',
        subtitle: 'EFL · Head-to-Head',
        showBack: true,
        showBell: false,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _allPlayers.isEmpty
              ? const EflStatusView(
                  icon: Icons.compare_arrows,
                  title: 'No players available to compare',
                  message: 'Sync Egyptian Premier League players first.',
                )
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Row(
                      children: [
                        Expanded(child: _selector(_idA, EflColors.navy, (v) {
                          setState(() => _idA = v);
                          _compare();
                        })),
                        const SizedBox(width: 10),
                        Expanded(child: _selector(_idB, EflColors.red, (v) {
                          setState(() => _idB = v);
                          _compare();
                        })),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (_compA != null && _compB != null) ...[
                      Card(
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              color: EflColors.navy,
                              child: const Row(
                                children: [
                                  Text('Season Metrics', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                                  Spacer(),
                                  Text('Highlighted = Better', style: TextStyle(color: EflColors.gold, fontSize: 11, fontWeight: FontWeight.w700)),
                                ],
                              ),
                            ),
                            _row('Price', 'EGP ${(_compA!['price'] as num).toStringAsFixed(1)}M', 'EGP ${(_compB!['price'] as num).toStringAsFixed(1)}M',
                                (_compA!['price'] as num) <= (_compB!['price'] as num), (_compB!['price'] as num) <= (_compA!['price'] as num)),
                            _row('Total Points', '${_compA!['totalPoints'] ?? 0}', '${_compB!['totalPoints'] ?? 0}',
                                ((_compA!['totalPoints'] ?? 0) as num) >= ((_compB!['totalPoints'] ?? 0) as num),
                                ((_compB!['totalPoints'] ?? 0) as num) >= ((_compA!['totalPoints'] ?? 0) as num)),
                            _row('Form', '${(_compA!['form'] as num?)?.toStringAsFixed(1) ?? '0.0'}', '${(_compB!['form'] as num?)?.toStringAsFixed(1) ?? '0.0'}',
                                ((_compA!['form'] ?? 0) as num) >= ((_compB!['form'] ?? 0) as num),
                                ((_compB!['form'] ?? 0) as num) >= ((_compA!['form'] ?? 0) as num)),
                            _row('Goals', '${_compA!['statistics']?['goals'] ?? 0}', '${_compB!['statistics']?['goals'] ?? 0}',
                                ((_compA!['statistics']?['goals'] ?? 0) as num) >= ((_compB!['statistics']?['goals'] ?? 0) as num),
                                ((_compB!['statistics']?['goals'] ?? 0) as num) >= ((_compA!['statistics']?['goals'] ?? 0) as num)),
                            _row('Assists', '${_compA!['statistics']?['assists'] ?? 0}', '${_compB!['statistics']?['assists'] ?? 0}',
                                ((_compA!['statistics']?['assists'] ?? 0) as num) >= ((_compB!['statistics']?['assists'] ?? 0) as num),
                                ((_compB!['statistics']?['assists'] ?? 0) as num) >= ((_compA!['statistics']?['assists'] ?? 0) as num)),
                            _row('Minutes', '${_compA!['statistics']?['minutes'] ?? 0}', '${_compB!['statistics']?['minutes'] ?? 0}',
                                ((_compA!['statistics']?['minutes'] ?? 0) as num) >= ((_compB!['statistics']?['minutes'] ?? 0) as num),
                                ((_compB!['statistics']?['minutes'] ?? 0) as num) >= ((_compA!['statistics']?['minutes'] ?? 0) as num)),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    ElevatedButton(
                      onPressed: () => context.go('/transfers'),
                      child: const Text('Go to Transfer Market'),
                    ),
                  ],
                ),
    );
  }

  Widget _selector(String? val, Color border, ValueChanged<String?> onChanged) {
    final p = _allPlayers.firstWhere((x) => x['id'].toString() == val, orElse: () => _allPlayers.first);
    final club = p['club'] as Map<String, dynamic>?;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border, width: 1.5),
      ),
      child: Column(
        children: [
          ClubBadge(
            code: club?['shortCode']?.toString() ?? 'EFL',
            colorHex: club?['primaryColor']?.toString(),
            logoUrl: club?['logoUrl']?.toString(),
            size: 46,
          ),
          const SizedBox(height: 8),
          DropdownButton<String>(
            value: val,
            isExpanded: true,
            underline: const SizedBox.shrink(),
            items: _allPlayers
                .map((x) => DropdownMenuItem(
                      value: x['id'].toString(),
                      child: Text(x['displayName'].toString(), overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                    ))
                .toList(),
            onChanged: onChanged,
          ),
          Text(
            '${p['position']} · EGP ${(p['price'] as num).toStringAsFixed(1)}M',
            style: const TextStyle(fontSize: 11.5, color: EflColors.lightMuted),
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String a, String b, bool aWin, bool bWin) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 5),
                decoration: BoxDecoration(
                  color: aWin ? EflColors.redSoft : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: Text(a, style: TextStyle(fontWeight: FontWeight.w800, color: aWin ? EflColors.red : null)),
                ),
              ),
            ),
            Expanded(
              child: Center(
                child: Text(label, style: const TextStyle(fontSize: 12, color: EflColors.lightMuted), textAlign: TextAlign.center),
              ),
            ),
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 5),
                decoration: BoxDecoration(
                  color: bWin ? EflColors.redSoft : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: Text(b, style: TextStyle(fontWeight: FontWeight.w800, color: bWin ? EflColors.red : null)),
                ),
              ),
            ),
          ],
        ),
      );
}
