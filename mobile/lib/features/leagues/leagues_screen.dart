import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/efl_colors.dart';
import '../../providers/app_providers.dart';
import '../../shared/widgets/efl_app_bar.dart';
import '../../shared/widgets/efl_widgets.dart';

class LeaguesScreen extends ConsumerStatefulWidget {
  const LeaguesScreen({super.key});

  @override
  ConsumerState<LeaguesScreen> createState() => _LeaguesScreenState();
}

class _LeaguesScreenState extends ConsumerState<LeaguesScreen> {
  int _tab = 0; // Private, Global, H2H
  bool _loading = true;
  List<dynamic> _leagues = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final type = _tab == 1 ? 'GLOBAL' : _tab == 2 ? 'H2H' : 'PRIVATE';
    try {
      final res = await ref.read(apiClientProvider).get('/leagues', query: {'type': type});
      setState(() {
        _leagues = (res as List?) ?? [];
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  Future<void> _createDialog() async {
    final nameCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Create Private League'),
        content: TextField(
          controller: nameCtrl,
          decoration: const InputDecoration(hintText: 'League Name'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Create')),
        ],
      ),
    );
    if (ok != true || nameCtrl.text.trim().length < 2) return;
    try {
      final created = await ref.read(apiClientProvider).post('/leagues', body: {
        'name': nameCtrl.text.trim(),
        'type': _tab == 2 ? 'H2H' : 'PRIVATE',
      }) as Map<String, dynamic>?;
      await _load();
      if (mounted && created?['id'] != null) {
        context.push('/leagues/${created!['id']}');
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _joinDialog() async {
    final codeCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Join League'),
        content: TextField(
          controller: codeCtrl,
          decoration: const InputDecoration(hintText: 'Invitation Code (e.g. EFL-9482)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Join')),
        ],
      ),
    );
    if (ok != true || codeCtrl.text.trim().isEmpty) return;
    try {
      final joined = await ref.read(apiClientProvider).post(
        '/leagues/join',
        body: {'code': codeCtrl.text.trim()},
      ) as Map<String, dynamic>?;
      await _load();
      if (mounted && joined?['id'] != null) {
        context.push('/leagues/${joined!['id']}');
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const EflAppBar(),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('LEAGUE HUB', style: TextStyle(color: EflColors.gold, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
                    const SizedBox(height: 3),
                    const Text('Leagues & Rankings', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                  ]),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(86, 36),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  onPressed: _createDialog,
                  child: const Text('+ Create', style: TextStyle(fontSize: 12)),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(minimumSize: const Size(64, 36)),
                  onPressed: _joinDialog,
                  child: const Text('Join', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
            const SizedBox(height: 14),
            InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => context.push('/regional-wars'),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: EflColors.navy,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: EflColors.gold.withValues(alpha: 0.5)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.public, color: EflColors.gold, size: 28),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('EFL Regional Wars', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15)),
                          Text('Area · Governorate · Country · Global', style: TextStyle(color: EflColors.gold, fontSize: 11.5, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                    Icon(Icons.arrow_forward_ios, color: Colors.white70, size: 15),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            EflSegmentedTabs(
              tabs: const ['Private', 'Global', 'Head-to-Head'],
              selectedIndex: _tab,
              onChanged: (i) {
                setState(() => _tab = i);
                _load();
              },
            ),
            const SizedBox(height: 14),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _leagues.isEmpty
                      ? EflStatusView(
                          icon: Icons.leaderboard_outlined,
                          title: 'No leagues yet',
                          message: 'Create a private league or join one using an invite code.',
                          actionLabel: '+ Create League',
                          onAction: _createDialog,
                        )
                      : ListView.builder(
                          itemCount: _leagues.length,
                          itemBuilder: (_, i) {
                            final l = _leagues[i] as Map<String, dynamic>;
                            final membersCount = l['_count']?['members'] ?? 0;
                            return Card(
                              margin: const EdgeInsets.only(bottom: 12),
                              child: ListTile(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                                leading: Container(width: 42, height: 42, decoration: BoxDecoration(color: EflColors.navy, borderRadius: BorderRadius.circular(12), border: Border.all(color: EflColors.gold.withValues(alpha: 0.55))), child: const Icon(Icons.emoji_events_outlined, color: EflColors.gold)),
                                onTap: () => context.push('/leagues/${l['id']}'),
                                title: Text(l['name']?.toString() ?? '', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                                subtitle: Text('$membersCount Managers · Code: ${l['code']}', style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color?.withValues(alpha: 0.68))),
                                trailing: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: EflColors.redSoft,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Text('Open', style: TextStyle(color: EflColors.red, fontSize: 12, fontWeight: FontWeight.w800)),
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
}
