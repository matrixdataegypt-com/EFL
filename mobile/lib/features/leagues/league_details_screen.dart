import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/efl_colors.dart';
import '../../providers/app_providers.dart';
import '../../shared/widgets/efl_app_bar.dart';
import '../../shared/widgets/efl_widgets.dart';

class LeagueDetailsScreen extends ConsumerStatefulWidget {
  const LeagueDetailsScreen({super.key, required this.leagueId});
  final String leagueId;

  @override
  ConsumerState<LeagueDetailsScreen> createState() => _LeagueDetailsScreenState();
}

class _LeagueDetailsScreenState extends ConsumerState<LeagueDetailsScreen> {
  int _tab = 0; // Standings, Members, Settings
  bool _loading = true;
  Map<String, dynamic>? _league;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await ref.read(apiClientProvider).get('/leagues/${widget.leagueId}');
      setState(() {
        _league = res as Map<String, dynamic>?;
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = _league;
    final members = (l?['members'] as List?) ?? [];

    return Scaffold(
      appBar: EflAppBar(
        title: 'League Management',
        subtitle: l?['name']?.toString(),
        showBack: true,
        showBell: false,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : l == null
              ? const EflStatusView(icon: Icons.error_outline, title: 'League not found')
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
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                decoration: BoxDecoration(color: EflColors.gold, borderRadius: BorderRadius.circular(12)),
                                child: Text(l['type']?.toString() ?? 'PRIVATE', style: const TextStyle(color: EflColors.navyDark, fontSize: 10.5, fontWeight: FontWeight.w800)),
                              ),
                              const Spacer(),
                              Text('${l['_count']?['members'] ?? members.length} Members', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(l['name']?.toString() ?? '', style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900)),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(12)),
                            child: Row(
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('Invitation Code', style: TextStyle(color: Colors.white70, fontSize: 11)),
                                    Text(l['code']?.toString() ?? '', style: const TextStyle(color: EflColors.gold, fontSize: 17, fontWeight: FontWeight.w900, letterSpacing: 1)),
                                  ],
                                ),
                                const Spacer(),
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(minimumSize: const Size(110, 34), padding: const EdgeInsets.symmetric(horizontal: 12)),
                                  onPressed: () {
                                    final name = l['name']?.toString() ?? 'EFL League';
                                    final code = l['code']?.toString() ?? '';
                                    final shareText = 'Join my Egyptian Fantasy League "$name"! Invitation Code: $code';
                                    Clipboard.setData(ClipboardData(text: shareText));
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text('Invite copied ($code) — ready to share!')),
                                    );
                                  },
                                  icon: const Icon(Icons.share, size: 14),
                                  label: const Text('Share Invite', style: TextStyle(fontSize: 11.5)),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    EflSegmentedTabs(
                      tabs: const ['Standings', 'Members', 'Settings'],
                      selectedIndex: _tab,
                      onChanged: (i) => setState(() => _tab = i),
                    ),
                    const SizedBox(height: 14),
                    if (_tab == 2)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(l['description']?.toString() ?? 'Standard EFL scoring rules apply to this league.'),
                        ),
                      )
                    else
                      Card(
                        child: Column(
                          children: members.map((m) {
                            final rank = m['rank'] ?? 1;
                            final isYou = m['isYou'] == true;
                            return Container(
                              color: isYou ? EflColors.redSoft.withValues(alpha: 0.5) : null,
                              child: ListTile(
                                leading: CircleAvatar(
                                  radius: 15,
                                  backgroundColor: rank == 1 ? EflColors.gold : EflColors.lightSurfaceAlt,
                                  child: Text('$rank', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: rank == 1 ? EflColors.navyDark : EflColors.navy)),
                                ),
                                title: Text(
                                  '${m['teamName']}${isYou ? ' (You)' : ''}',
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                                ),
                                subtitle: Text('${m['managerName']} · GW: ${m['lastGwPoints'] ?? 0}', style: const TextStyle(fontSize: 12)),
                                trailing: Text(
                                  '${m['totalPoints'] ?? 0}',
                                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: isYou ? EflColors.red : null),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                  ],
                ),
    );
  }
}
