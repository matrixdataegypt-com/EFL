import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/efl_colors.dart';
import '../../providers/app_providers.dart';
import '../../shared/widgets/efl_app_bar.dart';

class ArenaMatchScreen extends ConsumerStatefulWidget {
  const ArenaMatchScreen({super.key, required this.matchId});
  final String matchId;

  @override
  ConsumerState<ArenaMatchScreen> createState() => _ArenaMatchScreenState();
}

class _ArenaMatchScreenState extends ConsumerState<ArenaMatchScreen> {
  bool _loading = true;
  bool _submitting = false;
  Map<String, dynamic>? _match;
  int _index = 0;
  int _xpAwarded = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await ref.read(apiClientProvider).get('/arena/matches/${widget.matchId}');
      setState(() {
        _match = res as Map<String, dynamic>?;
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  Future<void> _submitAnswer(String challengeId, int selectedIndex) async {
    if (_submitting) return;
    setState(() => _submitting = true);
    try {
      final res = await ref.read(apiClientProvider).post(
        '/arena/matches/${widget.matchId}/answers',
        body: {'challengeId': challengeId, 'selectedIndex': selectedIndex},
      ) as Map<String, dynamic>;
      setState(() {
        _match = res['match'] as Map<String, dynamic>?;
        if ((res['xpAwarded'] as num?) != null && (res['xpAwarded'] as num) > 0) {
          _xpAwarded = (res['xpAwarded'] as num).toInt();
        }
        if (_index < 4) _index++;
      });
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appSettingsProvider).strings;
    final isAr = s.isAr;
    final challenges = (_match?['challenges'] as List?) ?? [];
    final isCompleted = _match?['status'] == 'COMPLETED';

    return Scaffold(
      appBar: EflAppBar(
        title: isAr ? 'مباراة الأرينا' : 'Arena Match',
        subtitle: '${_match?['challengePoints'] ?? 0} / 500 pts',
        showBack: true,
        showBell: false,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : isCompleted
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.emoji_events, color: EflColors.gold, size: 64),
                        const SizedBox(height: 12),
                        Text(
                          isAr ? 'انتهت المباراة!' : 'Match Completed!',
                          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${_match?['challengePoints'] ?? 0} / 500 Challenge Points',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                        if (_xpAwarded > 0) ...[
                          const SizedBox(height: 6),
                          Text(
                            '+$_xpAwarded XP Earned',
                            style: const TextStyle(color: EflColors.green, fontSize: 18, fontWeight: FontWeight.w900),
                          ),
                        ],
                        const SizedBox(height: 20),
                        ElevatedButton(
                          onPressed: () => context.pop(),
                          child: Text(isAr ? 'العودة للأرينا' : 'Back to Arena'),
                        ),
                      ],
                    ),
                  ),
                )
              : challenges.isEmpty
                  ? const Center(child: Text('No challenges found.'))
                  : Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Challenge ${_index + 1} / ${challenges.length} · ${isAr ? challenges[_index]['typeAr'] : challenges[_index]['type']}',
                            style: const TextStyle(color: EflColors.gold, fontWeight: FontWeight.w800, fontSize: 13),
                          ),
                          const SizedBox(height: 12),
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(18),
                              child: Text(
                                isAr ? challenges[_index]['questionAr'] : challenges[_index]['question'],
                                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, height: 1.4),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          ...List.generate((challenges[_index]['options'] as List).length, (optIdx) {
                            final opt = challenges[_index]['options'][optIdx].toString();
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: SizedBox(
                                width: double.infinity,
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                                    alignment: Alignment.centerLeft,
                                  ),
                                  onPressed: _submitting ? null : () => _submitAnswer(challenges[_index]['id'], optIdx),
                                  child: Text(opt, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
    );
  }
}
