import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/efl_colors.dart';
import '../../providers/app_providers.dart';
import '../../shared/widgets/efl_app_bar.dart';
import '../../shared/widgets/efl_widgets.dart';

class TransferHistoryScreen extends ConsumerStatefulWidget {
  const TransferHistoryScreen({super.key});

  @override
  ConsumerState<TransferHistoryScreen> createState() => _TransferHistoryScreenState();
}

class _TransferHistoryScreenState extends ConsumerState<TransferHistoryScreen> {
  int _tab = 0; // 0 = All, 1 = Free, 2 = Hits
  bool _loading = true;
  List<dynamic> _items = [];
  Map<String, dynamic> _summary = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final filter = _tab == 1 ? 'free' : _tab == 2 ? 'hits' : 'all';
    try {
      final res = await ref.read(apiClientProvider).get('/fantasy/transfers/history', query: {'filter': filter}) as Map<String, dynamic>;
      setState(() {
        _items = (res['items'] as List?) ?? [];
        _summary = (res['summary'] as Map<String, dynamic>?) ?? {};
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
        title: 'Transfer History',
        subtitle: 'Season 2026/27',
        showBack: true,
        showBell: false,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                color: EflColors.navy,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: EflColors.gold.withValues(alpha: 0.45)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _stat('Free Left', '${_summary['freeLeft'] ?? 0}', EflColors.gold),
                  _stat('Total Made', '${_summary['totalMade'] ?? 0}', Colors.white),
                  _stat('Season Hits', '${_summary['seasonHits'] ?? 0} pts', EflColors.redSoft),
                ],
              ),
            ),
            const SizedBox(height: 14),
            EflSegmentedTabs(
              tabs: const ['All', 'Free', 'Point Hits'],
              selectedIndex: _tab,
              onChanged: (i) {
                setState(() => _tab = i);
                _load();
              },
            ),
            const SizedBox(height: 12),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _items.isEmpty
                      ? const EflStatusView(
                          icon: Icons.swap_horiz,
                          title: 'No transfers yet',
                          message: 'Your completed player transfers will appear here.',
                        )
                      : ListView.builder(
                          itemCount: _items.length,
                          itemBuilder: (_, i) {
                            final t = _items[i] as Map<String, dynamic>;
                            final cost = (t['pointCost'] as num?)?.toInt() ?? 0;
                            final outP = t['playerOut'] as Map<String, dynamic>?;
                            final inP = t['playerIn'] as Map<String, dynamic>?;
                            return Card(
                              margin: const EdgeInsets.only(bottom: 10),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  children: [
                                    Row(
                                      children: [
                                        Text(t['gameweek']?['name']?.toString() ?? '', style: const TextStyle(fontSize: 12, color: EflColors.lightMuted)),
                                        const Spacer(),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: cost == 0 ? EflColors.green : EflColors.redSoft,
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          child: Text(
                                            cost == 0 ? 'Free' : '$cost pts',
                                            style: TextStyle(
                                              color: cost == 0 ? Colors.white : EflColors.red,
                                              fontSize: 11,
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
                                          child: _box('OUT', outP?['name']?.toString() ?? '', '${outP?['club']?['shortCode'] ?? ''} · EGP ${(t['priceOut'] as num?)?.toStringAsFixed(1)}M', EflColors.red),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: _box('IN', inP?['name']?.toString() ?? '', '${inP?['club']?['shortCode'] ?? ''} · EGP ${(t['priceIn'] as num?)?.toStringAsFixed(1)}M', EflColors.green),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stat(String label, String val, Color color) => Column(
        children: [
          Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.72), fontSize: 11.5)),
          const SizedBox(height: 4),
          Text(val, style: TextStyle(color: color, fontSize: 20, fontWeight: FontWeight.w900)),
        ],
      );

  Widget _box(String tag, String name, String sub, Color accent) => Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.dark ? EflColors.darkSurfaceAlt : EflColors.lightSurfaceAlt,
          borderRadius: BorderRadius.circular(10),
          border: Border(left: BorderSide(color: accent, width: 3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(tag, style: TextStyle(color: accent, fontSize: 10, fontWeight: FontWeight.w900)),
            const SizedBox(height: 2),
            Text(name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13), overflow: TextOverflow.ellipsis),
            Text(sub, style: const TextStyle(fontSize: 11, color: EflColors.lightMuted)),
          ],
        ),
      );
}
