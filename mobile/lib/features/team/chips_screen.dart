import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/efl_colors.dart';
import '../../providers/app_providers.dart';
import '../../shared/widgets/efl_app_bar.dart';
import '../../shared/widgets/efl_widgets.dart';

class ChipsScreen extends ConsumerStatefulWidget {
  const ChipsScreen({super.key});

  @override
  ConsumerState<ChipsScreen> createState() => _ChipsScreenState();
}

class _ChipsScreenState extends ConsumerState<ChipsScreen> {
  bool _loading = true;
  String? _error;
  List<dynamic> _chips = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ref.read(apiClientProvider).get('/fantasy/chips');
      setState(() {
        _chips = (res as List?) ?? [];
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _activate(String code, String name) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Activate $name?'),
        content: const Text('Only one power chip can be activated per gameweek.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Activate')),
        ],
      ),
    );
    if (confirm != true) return;

    try {
      await ref.read(apiClientProvider).post('/fantasy/chips/activate', body: {'chipCode': code});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(backgroundColor: EflColors.green, content: Text('$name activated!')),
        );
      }
      _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final available = _chips.where((c) => c['isUsed'] != true).length;
    final used = _chips.where((c) => c['isUsed'] == true).toList();

    return Scaffold(
      appBar: EflAppBar(
        title: 'Chips Management',
        subtitle: '$available Available',
        showBack: true,
        showBell: false,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? EflStatusView(icon: Icons.error_outline, title: 'Error', message: _error, actionLabel: 'Retry', onAction: _load)
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    const Text('Power Chips', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 4),
                    const Text(
                      'Activate one chip per gameweek to boost your squad or unlock unlimited transfers.',
                      style: TextStyle(fontSize: 13, color: EflColors.lightMuted),
                    ),
                    const SizedBox(height: 16),
                    ..._chips.map((c) {
                      final isUsed = c['isUsed'] == true;
                      final code = c['code']?.toString() ?? '';
                      final iconColor = code == 'WILDCARD'
                          ? EflColors.navy
                          : code == 'FREE_HIT'
                              ? EflColors.red
                              : code == 'TRIPLE_CAPTAIN'
                                  ? EflColors.gold
                                  : EflColors.lightMuted;
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        color: isUsed
                            ? Theme.of(context).colorScheme.surface.withValues(alpha: 0.7)
                            : null,
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: iconColor,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Center(
                                      child: code == 'TRIPLE_CAPTAIN'
                                          ? const Text('3x', style: TextStyle(color: EflColors.navyDark, fontWeight: FontWeight.w900, fontSize: 16))
                                          : Icon(
                                              code == 'WILDCARD'
                                                  ? Icons.style
                                                  : code == 'FREE_HIT'
                                                      ? Icons.bolt
                                                      : Icons.event_seat,
                                              color: Colors.white,
                                            ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(c['name']?.toString() ?? '', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                                        Text(
                                          isUsed ? 'Used' : 'Available',
                                          style: TextStyle(
                                            color: isUsed ? EflColors.lightMuted : EflColors.green,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (!isUsed)
                                    ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        minimumSize: const Size(92, 34),
                                        padding: const EdgeInsets.symmetric(horizontal: 14),
                                      ),
                                      onPressed: () => _activate(code, c['name']?.toString() ?? ''),
                                      child: const Text('Activate', style: TextStyle(fontSize: 12)),
                                    )
                                  else
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: EflColors.lightSurfaceAlt,
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      child: const Text('Used', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                c['description']?.toString() ?? '',
                                style: const TextStyle(fontSize: 12.5, color: EflColors.lightMuted),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                    if (used.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Usage History', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                              const SizedBox(height: 8),
                              ...used.map((u) => ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    title: Text(u['name']?.toString() ?? '', style: const TextStyle(fontWeight: FontWeight.w700)),
                                    subtitle: Text(u['gameweek']?['name']?.toString() ?? 'Activated'),
                                    trailing: Text(
                                      u['pointsGained'] != null ? '+${u['pointsGained']} pts' : 'Active',
                                      style: const TextStyle(color: EflColors.gold, fontWeight: FontWeight.w800),
                                    ),
                                  )),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
    );
  }
}
