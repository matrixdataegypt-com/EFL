import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/l10n/efl_strings.dart';
import '../../core/theme/efl_colors.dart';
import '../../providers/app_providers.dart';
import '../../shared/widgets/efl_app_bar.dart';
import '../../shared/widgets/efl_widgets.dart';

class RegionalWarsScreen extends ConsumerStatefulWidget {
  const RegionalWarsScreen({super.key});

  @override
  ConsumerState<RegionalWarsScreen> createState() => _RegionalWarsScreenState();
}

class _RegionalWarsScreenState extends ConsumerState<RegionalWarsScreen> {
  int _levelTab = 0; // 0 Area, 1 Governorate, 2 Country, 3 Global
  String _period = 'SEASON'; // CURRENT_GW | PREVIOUS_GW | MONTHLY | SEASON
  String _sort = 'total'; // total | average
  String _globalScope = 'countries'; // countries | governorates | areas | users

  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _summary;
  Map<String, dynamic>? _areaData;
  Map<String, dynamic>? _govData;
  Map<String, dynamic>? _countryData;
  Map<String, dynamic>? _globalData;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final api = ref.read(apiClientProvider);
      final results = await Future.wait([
        api.get('/regional/my-rankings', query: {'period': _period}).catchError((_) => null),
        api.get('/regional/leaderboards/area', query: {'period': _period}).catchError((_) => null),
        api.get('/regional/leaderboards/governorate', query: {'period': _period, 'sort': _sort}).catchError((_) => null),
        api.get('/regional/leaderboards/country', query: {'period': _period, 'sort': _sort}).catchError((_) => null),
        api.get('/regional/leaderboards/global', query: {
          'period': _period,
          'scope': _globalScope,
          'sort': _sort,
        }).catchError((_) => null),
      ]);
      if (!mounted) return;
      setState(() {
        _summary = results[0] as Map<String, dynamic>?;
        _areaData = results[1] as Map<String, dynamic>?;
        _govData = results[2] as Map<String, dynamic>?;
        _countryData = results[3] as Map<String, dynamic>?;
        _globalData = results[4] as Map<String, dynamic>?;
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

  Future<void> _openHistorySheet(EflStrings s) async {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => FutureBuilder(
        future: ref.read(apiClientProvider).get('/regional/history'),
        builder: (ctx, snap) {
          final items = (snap.data as List?) ?? [];
          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.55,
            builder: (_, ctrl) => Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.tr('Competition History', 'سجل الأبطال والتاريخ'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 10),
                  Expanded(
                    child: snap.connectionState == ConnectionState.waiting
                        ? const Center(child: CircularProgressIndicator())
                        : items.isEmpty
                            ? Center(child: Text(s.tr('Historical snapshots will appear after completed gameweeks.', 'ستظهر النتائج التاريخية بعد انتهاء الجولات.')))
                            : ListView.builder(
                                controller: ctrl,
                                itemCount: items.length,
                                itemBuilder: (_, i) {
                                  final h = items[i] as Map<String, dynamic>;
                                  return ListTile(
                                    leading: const Icon(Icons.emoji_events, color: EflColors.gold),
                                    title: Text('${h['entityName']} — ${h['championTitle']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                                    subtitle: Text('${h['level']} · ${h['periodType']}'),
                                    trailing: Text('${h['totalPoints']} pts', style: const TextStyle(fontWeight: FontWeight.w900, color: EflColors.green)),
                                  );
                                },
                              ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appSettingsProvider).strings;
    final membership = _summary?['membership'] as Map<String, dynamic>?;
    final hasMembership = _summary?['hasMembership'] == true;
    final gwNum = _summary?['currentGameweek']?['number'];

    final countryMap = membership?['country'] as Map?;
    final areaMap = membership?['area'] as Map?;
    final govMap = membership?['governorate'] as Map?;
    final locationLine = membership != null
        ? '${countryMap?['flagEmoji'] ?? ''} ${s.isAr ? (areaMap?['nameAr'] ?? '') : (areaMap?['name'] ?? '')} · ${s.isAr ? (govMap?['nameAr'] ?? '') : (govMap?['name'] ?? '')}'
        : s.tr('Set your region to join', 'حدد منطقتك للانضمام');

    return Scaffold(
      appBar: EflAppBar(
        title: s.tr('EFL Regional Wars', 'حرب المناطق EFL'),
        subtitle: gwNum != null ? 'GW $gwNum · $locationLine' : locationLine,
        showBack: true,
        showBell: false,
        extraAction: IconButton(
          icon: const Icon(Icons.emoji_events_outlined, color: EflColors.gold),
          onPressed: () => _openHistorySheet(s),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? EflStatusView(
                  icon: Icons.error_outline,
                  title: s.tr('Could not load Regional Wars', 'تعذر تحميل حرب المناطق'),
                  message: _error,
                  actionLabel: s.tr('Retry', 'إعادة المحاولة'),
                  onAction: _loadAll,
                )
              : RefreshIndicator(
                  onRefresh: _loadAll,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    children: [
                      _buildHeroRanksBanner(s, hasMembership),
                      const SizedBox(height: 12),
                      _buildPeriodAndSortBar(s),
                      const SizedBox(height: 12),
                      EflSegmentedTabs(
                        tabs: [
                          s.tr('Area', 'المنطقة'),
                          s.tr('Gov.', 'المحافظة'),
                          s.tr('Country', 'الدولة'),
                          s.tr('Global', 'العالمي'),
                        ],
                        selectedIndex: _levelTab,
                        onChanged: (i) => setState(() => _levelTab = i),
                      ),
                      const SizedBox(height: 14),
                      if (_levelTab == 0) _buildAreaTab(s),
                      if (_levelTab == 1) _buildGovernorateTab(s),
                      if (_levelTab == 2) _buildCountryTab(s),
                      if (_levelTab == 3) _buildGlobalTab(s),
                    ],
                  ),
                ),
    );
  }

  Widget _buildHeroRanksBanner(EflStrings s, bool hasMembership) {
    final levels = _summary?['levels'] as Map<String, dynamic>?;
    Widget pill(String label, String val) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Text(label, style: const TextStyle(color: Colors.white70, fontSize: 10.5, fontWeight: FontWeight.w600)),
                const SizedBox(height: 3),
                Text(val, style: const TextStyle(color: EflColors.gold, fontSize: 16, fontWeight: FontWeight.w900)),
              ],
            ),
          ),
        );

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
              const Icon(Icons.public, color: EflColors.gold, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  s.tr('Your Regional Rankings', 'ترتيبك الإقليمي'),
                  style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800),
                ),
              ),
              Text(
                '${_summary?['myPoints'] ?? 0} ${s.tr('pts', 'ن')}',
                style: const TextStyle(color: EflColors.gold, fontWeight: FontWeight.w900, fontSize: 15),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (!hasMembership)
            Text(
              s.tr('Register or set your location to represent your Area, Governorate & Country.', 'سجل موقعك لتمثل منطقتك ومحافظتك ودولتك.'),
              style: const TextStyle(color: Colors.white70, fontSize: 12.5),
            )
          else
            Row(
              children: [
                pill(s.tr('Area', 'المنطقة'), levels?['area']?['individualRank'] != null ? '#${levels!['area']['individualRank']}' : '—'),
                const SizedBox(width: 6),
                pill(s.tr('Gov.', 'المحافظة'), levels?['governorate']?['nationalRank'] != null ? '#${levels!['governorate']['nationalRank']}' : '—'),
                const SizedBox(width: 6),
                pill(s.tr('Country', 'الدولة'), levels?['country']?['globalRank'] != null ? '#${levels!['country']['globalRank']}' : '—'),
                const SizedBox(width: 6),
                pill(s.tr('Global', 'العالمي'), levels?['global']?['individualRank'] != null ? '#${levels!['global']['individualRank']}' : '—'),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildPeriodAndSortBar(EflStrings s) {
    final periods = [
      ('CURRENT_GW', s.tr('Current GW', 'الجولة الحالية')),
      ('PREVIOUS_GW', s.tr('Prev GW', 'السابقة')),
      ('MONTHLY', s.tr('Monthly', 'شهري')),
      ('SEASON', s.tr('Season', 'الموسم')),
    ];

    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: periods.map((p) {
              final active = _period == p.$1;
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text(p.$2),
                  selected: active,
                  selectedColor: EflColors.red,
                  labelStyle: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: active ? Colors.white : null,
                  ),
                  onSelected: (_) {
                    setState(() => _period = p.$1);
                    _loadAll();
                  },
                ),
              );
            }).toList(),
          ),
        ),
        if (_levelTab > 0) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Text(s.tr('Rank by:', 'الترتيب حسب:'), style: const TextStyle(fontSize: 12, color: EflColors.lightMuted, fontWeight: FontWeight.w700)),
              const SizedBox(width: 8),
              ChoiceChip(
                label: Text(s.tr('Total Points', 'إجمالي النقاط')),
                selected: _sort == 'total',
                selectedColor: EflColors.navy,
                labelStyle: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: _sort == 'total' ? Colors.white : null),
                onSelected: (_) {
                  setState(() => _sort = 'total');
                  _loadAll();
                },
              ),
              const SizedBox(width: 6),
              ChoiceChip(
                label: Text(s.tr('Average Points', 'المتوسط')),
                selected: _sort == 'average',
                selectedColor: EflColors.navy,
                labelStyle: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: _sort == 'average' ? Colors.white : null),
                onSelected: (_) {
                  setState(() => _sort = 'average');
                  _loadAll();
                },
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildAreaTab(EflStrings s) {
    final entity = _areaData?['entity'] as Map<String, dynamic>?;
    final items = (_areaData?['items'] as List?) ?? [];
    if (entity == null) {
      return EflStatusView(icon: Icons.location_city, title: s.tr('No Area Assigned', 'لم يتم تحديد منطقة'), message: s.tr('Set your location during registration or profile to join your Area leaderboard.', 'حدد منطقتك للانضمام لترتيب منطقتك.'));
    }
    return Column(
      children: [
        _entitySummaryCard(
          title: '${entity['flagEmoji'] ?? ''} ${s.isAr ? entity['nameAr'] : entity['name']}',
          subtitle: '${s.isAr ? entity['governorateNameAr'] : entity['governorateName']} · ${entity['countryName']}',
          members: entity['memberCount'] ?? 0,
          total: entity['totalPoints'] ?? 0,
          avg: entity['averagePoints'] ?? 0,
          rankLabel: entity['rank'] != null ? '#${entity['rank']}' : '—',
          s: s,
        ),
        const SizedBox(height: 12),
        if (items.isEmpty)
          Card(child: Padding(padding: const EdgeInsets.all(20), child: Text(s.tr('No eligible players in this area yet.', 'لا يوجد لاعبون مؤهلون في هذه المنطقة بعد.'), textAlign: TextAlign.center)))
        else
          Card(child: Column(children: items.map((u) => _userRow(u as Map<String, dynamic>, s)).toList())),
      ],
    );
  }

  Widget _buildGovernorateTab(EflStrings s) {
    final entity = _govData?['entity'] as Map<String, dynamic>?;
    final areas = (_govData?['areas']?['items'] as List?) ?? [];
    if (entity == null) {
      return EflStatusView(icon: Icons.map_outlined, title: s.tr('No Governorate Data', 'لا توجد بيانات للمحافظة'));
    }
    return Column(
      children: [
        _entitySummaryCard(
          title: '${entity['flagEmoji'] ?? ''} ${s.isAr ? entity['nameAr'] : entity['name']}',
          subtitle: '${entity['participatingAreas'] ?? 0} ${s.tr('Participating Areas', 'منطقة مشاركة')}',
          members: entity['memberCount'] ?? 0,
          total: entity['totalPoints'] ?? 0,
          avg: entity['averagePoints'] ?? 0,
          rankLabel: entity['rank'] != null ? '#${entity['rank']}' : '—',
          s: s,
        ),
        const SizedBox(height: 12),
        if (areas.isEmpty)
          Card(child: Padding(padding: const EdgeInsets.all(20), child: Text(s.tr('No participating areas yet.', 'لا توجد مناطق مشاركة بعد.'), textAlign: TextAlign.center)))
        else
          Card(child: Column(children: areas.map((a) => _entityRow(a as Map<String, dynamic>, s)).toList())),
      ],
    );
  }

  Widget _buildCountryTab(EflStrings s) {
    final entity = _countryData?['entity'] as Map<String, dynamic>?;
    final govs = (_countryData?['governorates']?['items'] as List?) ?? [];
    if (entity == null) {
      return EflStatusView(icon: Icons.flag_outlined, title: s.tr('No Country Data', 'لا توجد بيانات للدولة'));
    }
    return Column(
      children: [
        _entitySummaryCard(
          title: '${entity['flagEmoji'] ?? ''} ${s.isAr ? entity['nameAr'] : entity['name']}',
          subtitle: '${entity['participatingGovernorates'] ?? 0} ${s.tr('Governorates', 'محافظة')}',
          members: entity['memberCount'] ?? 0,
          total: entity['totalPoints'] ?? 0,
          avg: entity['averagePoints'] ?? 0,
          rankLabel: entity['rank'] != null ? '#${entity['rank']}' : '—',
          s: s,
        ),
        const SizedBox(height: 12),
        if (govs.isEmpty)
          Card(child: Padding(padding: const EdgeInsets.all(20), child: Text(s.tr('No participating governorates yet.', 'لا توجد محافظات مشاركة بعد.'), textAlign: TextAlign.center)))
        else
          Card(child: Column(children: govs.map((g) => _entityRow(g as Map<String, dynamic>, s)).toList())),
      ],
    );
  }

  Widget _buildGlobalTab(EflStrings s) {
    final stats = _globalData?['stats'] as Map<String, dynamic>?;
    final items = (_globalData?['items'] as List?) ?? [];

    return Column(
      children: [
        _entitySummaryCard(
          title: s.tr('Global Championship', 'البطولة العالمية'),
          subtitle: '${stats?['totalCountries'] ?? 0} ${s.tr('Countries', 'دول')}',
          members: stats?['totalParticipants'] ?? 0,
          total: stats?['totalPoints'] ?? 0,
          avg: stats?['averagePoints'] ?? 0,
          rankLabel: '🌍',
          s: s,
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              ('countries', s.tr('Countries', 'الدول')),
              ('governorates', s.tr('Governorates', 'المحافظات')),
              ('areas', s.tr('Areas', 'المناطق')),
              ('users', s.tr('Users', 'اللاعبون')),
            ].map((sc) {
              final active = _globalScope == sc.$1;
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text(sc.$2),
                  selected: active,
                  selectedColor: EflColors.gold,
                  labelStyle: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: active ? EflColors.navyDark : null),
                  onSelected: (_) {
                    setState(() => _globalScope = sc.$1);
                    _loadAll();
                  },
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 10),
        if (items.isEmpty)
          Card(child: Padding(padding: const EdgeInsets.all(20), child: Text(s.tr('No eligible participants yet.', 'لا يوجد مشاركون مؤهلون بعد.'), textAlign: TextAlign.center)))
        else
          Card(
            child: Column(
              children: items
                  .map((x) => _globalScope == 'users'
                      ? _userRow(x as Map<String, dynamic>, s)
                      : _entityRow(x as Map<String, dynamic>, s))
                  .toList(),
            ),
          ),
      ],
    );
  }

  Widget _entitySummaryCard({
    required String title,
    required String subtitle,
    required dynamic members,
    required dynamic total,
    required dynamic avg,
    required String rankLabel,
    required EflStrings s,
  }) {
    Widget stat(String l, String v) => Expanded(
          child: Column(
            children: [
              Text(l, style: const TextStyle(fontSize: 11, color: EflColors.lightMuted)),
              const SizedBox(height: 2),
              Text(v, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
            ],
          ),
        );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w900)),
                      Text(subtitle, style: const TextStyle(fontSize: 12, color: EflColors.lightMuted)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: EflColors.goldSoft, borderRadius: BorderRadius.circular(14)),
                  child: Text(rankLabel, style: const TextStyle(fontWeight: FontWeight.w900, color: EflColors.navyDark)),
                ),
              ],
            ),
            const Divider(height: 20),
            Row(
              children: [
                stat(s.tr('Members', 'الأعضاء'), '$members'),
                stat(s.tr('Total Pts', 'الإجمالي'), '$total'),
                stat(s.tr('Average', 'المتوسط'), '$avg'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _rankBg(int rank) {
    if (rank == 1) return EflColors.gold;
    if (rank == 2) return const Color(0xFFC0C7D1);
    if (rank == 3) return const Color(0xFFCD7F32);
    return EflColors.lightSurfaceAlt;
  }

  Widget _userRow(Map<String, dynamic> u, EflStrings s) {
    final rank = (u['rank'] as num?)?.toInt() ?? 0;
    final isYou = u['isYou'] == true;
    return Container(
      color: isYou ? EflColors.redSoft.withValues(alpha: 0.45) : null,
      child: ListTile(
        leading: CircleAvatar(
          radius: 15,
          backgroundColor: _rankBg(rank),
          child: Text('$rank', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: EflColors.navyDark)),
        ),
        title: Text('${u['username']}${isYou ? ' (${s.tr('You', 'أنت')})' : ''}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
        subtitle: Text('${u['teamName']} · ${u['areaName'] ?? ''}', style: const TextStyle(fontSize: 11.5)),
        trailing: Text('${u['points'] ?? 0}', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: isYou ? EflColors.red : EflColors.green)),
      ),
    );
  }

  Widget _entityRow(Map<String, dynamic> e, EflStrings s) {
    final rank = (e['rank'] as num?)?.toInt() ?? 0;
    final name = s.isAr ? (e['nameAr'] ?? e['name']) : e['name'];
    return ListTile(
      leading: CircleAvatar(
        radius: 15,
        backgroundColor: _rankBg(rank),
        child: Text('$rank', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: EflColors.navyDark)),
      ),
      title: Text('${e['flagEmoji'] ?? ''} $name'.trim(), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
      subtitle: Text('${e['memberCount'] ?? 0} ${s.tr('members', 'عضو')} · ${s.tr('Avg', 'المتوسط')}: ${e['averagePoints'] ?? 0}', style: const TextStyle(fontSize: 11.5)),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text('${_sort == 'average' ? e['averagePoints'] : e['totalPoints']}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: EflColors.navy)),
          Text(_sort == 'average' ? s.tr('avg', 'متوسط') : s.tr('pts', 'نقطة'), style: const TextStyle(fontSize: 10, color: EflColors.lightMuted)),
        ],
      ),
    );
  }
}
