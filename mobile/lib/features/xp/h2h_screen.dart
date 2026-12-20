import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/efl_colors.dart';
import '../../providers/app_providers.dart';
import '../../shared/widgets/efl_app_bar.dart';
import '../../shared/widgets/efl_widgets.dart';

class H2hScreen extends ConsumerStatefulWidget {
  const H2hScreen({super.key});

  @override
  ConsumerState<H2hScreen> createState() => _H2hScreenState();
}

class _H2hScreenState extends ConsumerState<H2hScreen> {
  int _tab = 0; // 0 = Matches, 1 = Standings
  bool _loading = true;
  List<dynamic> _matches = [];
  List<dynamic> _standings = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final api = ref.read(apiClientProvider);
      final res = await Future.wait([
        api.get('/xp-h2h/h2h/matches').catchError((_) => null),
        api.get('/xp-h2h/h2h/standings').catchError((_) => null),
      ]);
      setState(() {
        _matches = ((res[0] as Map?)?['matches'] as List?) ?? [];
        _standings = ((res[1] as Map?)?['items'] as List?) ?? [];
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appSettingsProvider).strings;
    final isAr = s.isAr;

    return Scaffold(
      appBar: EflAppBar(
        title: isAr ? 'المواجهات المباشرة H2H' : 'Head-to-Head',
        subtitle: s.seasonTag,
        showBack: true,
        showBell: false,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: EflSegmentedTabs(
              tabs: [isAr ? 'المباريات' : 'Matches', isAr ? 'الترتيب' : 'Standings'],
              selectedIndex: _tab,
              onChanged: (i) => setState(() => _tab = i),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _load,
                    child: _tab == 0 ? _buildMatches(isAr) : _buildStandings(isAr),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildMatches(bool isAr) {
    if (_matches.isEmpty) {
      return ListView(
        children: [
          EflStatusView(
            icon: Icons.sports_kabaddi,
            title: isAr ? 'لا توجد مواجهات H2H بعد' : 'No H2H matches yet',
            message: isAr ? 'ستظهر مواجهاتك المباشرة هنا.' : 'Your Head-to-Head matches will appear here.',
          ),
        ],
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _matches.length + 1,
      itemBuilder: (_, i) {
        if (i == _matches.length) return const PoweredByMatrixWidget();
        final m = _matches[i] as Map<String, dynamic>;
        final nameA = m['playerA']?['fantasyTeam']?['name']?.toString() ??
            m['playerA']?['profile']?['fullName']?.toString() ??
            'Manager A';
        final nameB = m['playerB']?['fantasyTeam']?['name']?.toString() ??
            m['playerB']?['profile']?['fullName']?.toString() ??
            'Manager B';
        final status = m['status']?.toString() ?? 'SCHEDULED';
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Row(
                  children: [
                    Text(
                      m['gameweek']?['name']?.toString() ?? 'Gameweek',
                      style: const TextStyle(fontSize: 11.5, color: EflColors.lightMuted, fontWeight: FontWeight.w700),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: status == 'OFFICIAL' ? EflColors.greenSoft : EflColors.goldSoft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        status,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: status == 'OFFICIAL' ? EflColors.green : EflColors.navy,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Text(nameA, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(color: EflColors.navy, borderRadius: BorderRadius.circular(12)),
                      child: Text(
                        '${m['teamAFantasyPoints'] ?? 0} - ${m['teamBFantasyPoints'] ?? 0}',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        nameB,
                        textAlign: TextAlign.end,
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStandings(bool isAr) {
    if (_standings.isEmpty) {
      return ListView(
        children: [
          EflStatusView(
            icon: Icons.leaderboard_outlined,
            title: isAr ? 'لا يوجد ترتيب H2H بعد' : 'No H2H standings yet',
          ),
        ],
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _standings.length + 1,
      itemBuilder: (_, i) {
        if (i == _standings.length) return const PoweredByMatrixWidget();
        final st = _standings[i] as Map<String, dynamic>;
        final name = st['user']?['fantasyTeam']?['name']?.toString() ??
            st['user']?['profile']?['fullName']?.toString() ??
            'Manager';
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: EflColors.navy,
              child: Text('#${st['rank'] ?? i + 1}', style: const TextStyle(color: EflColors.gold, fontWeight: FontWeight.w800, fontSize: 12)),
            ),
            title: Text(name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
            subtitle: Text('${st['wins']}W · ${st['draws']}D · ${st['losses']}L · Diff ${st['pointsDiff']}'),
            trailing: Text(
              '${st['h2hPoints'] ?? 0} pts',
              style: const TextStyle(color: EflColors.red, fontWeight: FontWeight.w900, fontSize: 14),
            ),
          ),
        );
      },
    );
  }
}
