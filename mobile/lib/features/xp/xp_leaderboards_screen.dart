import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/efl_colors.dart';
import '../../providers/app_providers.dart';
import '../../shared/widgets/efl_app_bar.dart';
import '../../shared/widgets/efl_widgets.dart';

class XpLeaderboardsScreen extends ConsumerStatefulWidget {
  const XpLeaderboardsScreen({super.key});

  @override
  ConsumerState<XpLeaderboardsScreen> createState() => _XpLeaderboardsScreenState();
}

class _XpLeaderboardsScreenState extends ConsumerState<XpLeaderboardsScreen> {
  String _board = 'global_lifetime';
  bool _loading = true;
  List<dynamic> _items = [];

  final _boards = const [
    ('ranked', 'Ranked (L9+)', 'التصنيف (L9+)'),
    ('global_lifetime', 'Global XP', 'العالمي'),
    ('season', 'Season XP', 'الموسم'),
    ('h2h', 'H2H', 'المواجهات'),
    ('weekly', 'Weekly', 'الأسبوعي'),
    ('friends', 'Friends', 'الأصدقاء'),
    ('country', 'Country', 'الدولة'),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await ref.read(apiClientProvider).get('/xp-h2h/leaderboards', query: {'board': _board});
      setState(() {
        _items = ((res as Map?)?['items'] as List?) ?? [];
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
        title: isAr ? 'لوحات الصدارة XP & H2H' : 'XP & H2H Leaderboards',
        subtitle: s.seasonTag,
        showBack: true,
        showBell: false,
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: _boards.map((b) {
                final active = _board == b.$1;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(isAr ? b.$3 : b.$2),
                    selected: active,
                    selectedColor: EflColors.navy,
                    labelStyle: TextStyle(
                      color: active ? Colors.white : null,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                    onSelected: (_) {
                      setState(() => _board = b.$1);
                      _load();
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _items.isEmpty
                    ? EflStatusView(
                        icon: Icons.leaderboard_outlined,
                        title: isAr ? 'لا توجد بيانات بعد' : 'No leaderboard entries yet',
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _items.length + 1,
                        itemBuilder: (_, i) {
                          if (i == _items.length) return const PoweredByMatrixWidget();
                          final item = _items[i] as Map<String, dynamic>;
                          final name = item['user']?['fantasyTeam']?['name']?.toString() ??
                              item['user']?['profile']?['fullName']?.toString() ??
                              'Manager';
                          final isMe = item['isCurrentUser'] == true;
                          return Card(
                            color: isMe ? EflColors.goldSoft : null,
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              onTap: item['userId'] != null
                                  ? () => context.push('/manager/${item['userId']}')
                                  : null,
                              leading: CircleAvatar(
                                backgroundColor: EflColors.navy,
                                child: Text(
                                  '#${item['rank'] ?? i + 1}',
                                  style: const TextStyle(color: EflColors.gold, fontWeight: FontWeight.w800, fontSize: 12),
                                ),
                              ),
                              title: Text(name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                              subtitle: Text(item['subtitle']?.toString() ?? ''),
                              trailing: Text(
                                '${item['score'] ?? 0}',
                                style: const TextStyle(color: EflColors.red, fontWeight: FontWeight.w900, fontSize: 15),
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
