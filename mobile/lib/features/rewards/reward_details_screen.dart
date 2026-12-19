import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/efl_colors.dart';
import '../../providers/app_providers.dart';
import '../../shared/widgets/efl_app_bar.dart';
import '../../shared/widgets/efl_widgets.dart';

class RewardDetailsScreen extends ConsumerStatefulWidget {
  const RewardDetailsScreen({super.key, required this.rewardId});
  final String rewardId;

  @override
  ConsumerState<RewardDetailsScreen> createState() => _RewardDetailsScreenState();
}

class _RewardDetailsScreenState extends ConsumerState<RewardDetailsScreen> {
  bool _loading = true;
  bool _claiming = false;
  Map<String, dynamic>? _reward;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await ref.read(apiClientProvider).get('/rewards/${widget.rewardId}');
      setState(() {
        _reward = res as Map<String, dynamic>?;
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  Future<void> _claim() async {
    setState(() => _claiming = true);
    try {
      final res = await ref.read(apiClientProvider).post('/rewards/${widget.rewardId}/claim');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: EflColors.green,
            content: Text('Claimed! Code: ${res['claimCode']}'),
          ),
        );
      }
      _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _claiming = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = _reward;
    final prizes = (r?['prizesJson'] as List?) ?? [];
    final claimed = r?['userStatus']?['isClaimed'] == true;
    final claimCode = r?['userStatus']?['claimCode']?.toString();

    return Scaffold(
      appBar: EflAppBar(
        title: 'Competition Details',
        subtitle: r?['title']?.toString(),
        showBack: true,
        showBell: false,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : r == null
              ? const EflStatusView(icon: Icons.error_outline, title: 'Competition not found')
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
                                child: const Text('Free-to-Play · Sponsored', style: TextStyle(color: EflColors.navyDark, fontSize: 10.5, fontWeight: FontWeight.w800)),
                              ),
                              const Spacer(),
                              Text(r['gwRange']?.toString() ?? '', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(r['title']?.toString() ?? '', style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900)),
                          const SizedBox(height: 6),
                          Text(r['description']?.toString() ?? '', style: const TextStyle(color: Colors.white70, fontSize: 13)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Prize Breakdown', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                            const SizedBox(height: 10),
                            ...prizes.map((p) => Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 6),
                                  child: Row(
                                    children: [
                                      Text(p['place']?.toString() ?? '', style: const TextStyle(fontWeight: FontWeight.w600)),
                                      const Spacer(),
                                      Text(p['prize']?.toString() ?? '', style: const TextStyle(color: EflColors.gold, fontWeight: FontWeight.w800)),
                                    ],
                                  ),
                                )),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Eligibility & Status', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                const Icon(Icons.verified, color: EflColors.green, size: 18),
                                const SizedBox(width: 6),
                                Expanded(child: Text(r['eligibility']?.toString() ?? '', style: const TextStyle(color: EflColors.green, fontWeight: FontWeight.w700, fontSize: 12.5))),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: (claimed || _claiming) ? null : _claim,
                      child: Text(claimed ? 'Claimed · Code: $claimCode' : _claiming ? 'Claiming...' : 'Claim Reward Now'),
                    ),
                  ],
                ),
    );
  }
}
