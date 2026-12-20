import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/efl_colors.dart';
import '../../providers/app_providers.dart';
import '../../shared/widgets/efl_app_bar.dart';
import '../../shared/widgets/efl_widgets.dart';

class RewardsScreen extends ConsumerStatefulWidget {
  const RewardsScreen({super.key});

  @override
  ConsumerState<RewardsScreen> createState() => _RewardsScreenState();
}

class _RewardsScreenState extends ConsumerState<RewardsScreen> {
  int _tab = 0; // Active, Winners, Past
  bool _loading = true;
  List<dynamic> _rewards = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await ref.read(apiClientProvider).get('/rewards');
      setState(() {
        _rewards = (res as List?) ?? [];
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final shown = _tab == 2
        ? _rewards.where((r) => r['status'] == 'COMPLETED').toList()
        : _tab == 0
            ? _rewards.where((r) => r['status'] == 'ACTIVE').toList()
            : _rewards;

    return Scaffold(
      appBar: const EflAppBar(title: 'Rewards Center', showBack: true),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Rewards Center', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
          const SizedBox(height: 4),
          const Text(
            'Free-to-play sponsor-funded competitions for top Egyptian Premier League managers.',
            style: TextStyle(fontSize: 13, color: EflColors.lightMuted),
          ),
          const SizedBox(height: 14),
          EflSegmentedTabs(
            tabs: const ['Active', 'Winners', 'Past'],
            selectedIndex: _tab,
            onChanged: (i) => setState(() => _tab = i),
          ),
          const SizedBox(height: 16),
          if (_loading)
            const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()))
          else if (shown.isEmpty)
            const EflStatusView(icon: Icons.card_giftcard, title: 'No competitions in this tab')
          else
            ...shown.asMap().entries.map((entry) {
              final i = entry.key;
              final r = entry.value as Map<String, dynamic>;
              final isFeatured = i == 0;
              return Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isFeatured ? EflColors.navy : Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: isFeatured ? EflColors.gold.withValues(alpha: 0.5) : Theme.of(context).colorScheme.outline,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(
                            color: isFeatured ? EflColors.gold : (Theme.of(context).brightness == Brightness.dark ? EflColors.darkSurfaceAlt : EflColors.redSoft),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'Free · Sponsored by ${r['sponsor']}',
                            style: TextStyle(
                              color: isFeatured ? EflColors.navyDark : EflColors.red,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          r['gwRange']?.toString() ?? '',
                          style: TextStyle(color: isFeatured ? Colors.white : Theme.of(context).textTheme.bodyMedium?.color, fontSize: 12, fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      r['title']?.toString() ?? '',
                      style: TextStyle(color: isFeatured ? Colors.white : null, fontSize: 18, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      r['description']?.toString() ?? '',
                      style: TextStyle(color: isFeatured ? Colors.white70 : Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.7), fontSize: 12.5),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Text(
                          'Automatically Eligible',
                          style: TextStyle(
                            color: isFeatured ? EflColors.gold : EflColors.red,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Spacer(),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(110, 36),
                            backgroundColor: isFeatured ? EflColors.red : EflColors.navy,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                          ),
                          onPressed: () => context.push('/rewards/${r['id']}'),
                          child: Text(isFeatured ? 'Rules & Prizes' : 'Details', style: const TextStyle(fontSize: 12)),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),
          const PoweredByMatrixWidget(),
        ],
      ),
    );
  }
}
