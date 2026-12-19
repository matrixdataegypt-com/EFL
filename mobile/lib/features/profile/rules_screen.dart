import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/efl_colors.dart';
import '../../providers/app_providers.dart';
import '../../shared/widgets/efl_app_bar.dart';
import '../../shared/widgets/efl_widgets.dart';

class RulesScreen extends ConsumerStatefulWidget {
  const RulesScreen({super.key});

  @override
  ConsumerState<RulesScreen> createState() => _RulesScreenState();
}

class _RulesScreenState extends ConsumerState<RulesScreen> {
  Map<String, dynamic>? _rules;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final res = await ref.read(apiClientProvider).get('/rules') as Map<String, dynamic>;
      setState(() {
        _rules = res['scoring'] as Map<String, dynamic>?;
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final goals = _rules?['goal'] as Map<String, dynamic>?;
    final cs = _rules?['cleanSheet'] as Map<String, dynamic>?;

    return Scaffold(
      appBar: const EflAppBar(
        title: 'Rules & Scoring',
        subtitle: 'EFL Official Rulebook',
        showBack: true,
        showBell: false,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Player Points System', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                        const SizedBox(height: 10),
                        _row('Goal (GK / DEF)', '+${goals?['DEF'] ?? 6} pts', EflColors.green),
                        _row('Goal (MID)', '+${goals?['MID'] ?? 5} pts', EflColors.green),
                        _row('Goal (FWD)', '+${goals?['FWD'] ?? 4} pts', EflColors.green),
                        _row('Goal Assist', '+${_rules?['assist'] ?? 3} pts', EflColors.green),
                        _row('Clean Sheet (GK / DEF)', '+${cs?['DEF'] ?? 4} pts', EflColors.green),
                        _row('Penalty Saved', '+${_rules?['penaltySaved'] ?? 5} pts', EflColors.green),
                        _row('Yellow / Red Card', '${_rules?['yellowCard'] ?? -1} / ${_rules?['redCard'] ?? -3} pts', EflColors.red),
                        _row('Own Goal', '${_rules?['ownGoal'] ?? -2} pts', EflColors.red),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _infoCard(
                  'Captain Multiplier',
                  'Your Captain earns ${_rules?['captainMultiplier'] ?? 2}x points (or ${_rules?['tripleCaptainMultiplier'] ?? 3}x with Triple Captain). If your Captain does not play, your Vice-Captain receives the multiplier.',
                ),
                const SizedBox(height: 12),
                _infoCard(
                  'Transfers & Deadlines',
                  '1 free transfer per gameweek (roll up to 5). Extra transfers cost -4 pts. Deadlines lock 90 minutes before the first match.',
                ),
                const SizedBox(height: 12),
                _infoCard(
                  'Postponed Matches',
                  'If a match is postponed, affected players score 0 and automatic bench substitutions apply. Rescheduled fixtures become Double Gameweeks.',
                ),
                const SizedBox(height: 8),
                const PoweredByMatrixWidget(),
              ],
            ),
    );
  }

  Widget _row(String label, String val, Color color) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Expanded(child: Text(label, style: const TextStyle(fontSize: 13.5))),
            Text(val, style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 13.5)),
          ],
        ),
      );

  Widget _infoCard(String title, String body) => Card(
        color: Theme.of(context).brightness == Brightness.dark ? EflColors.darkSurface : EflColors.lightSurfaceAlt,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(body, style: const TextStyle(fontSize: 13, color: EflColors.lightMuted, height: 1.4)),
            ],
          ),
        ),
      );
}
