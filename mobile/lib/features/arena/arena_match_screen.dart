import 'dart:async';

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
  bool _waitingForOpponent = false;
  Map<String, dynamic>? _match;
  String? _loadError;
  int _xpAwarded = 0;
  Timer? _pollTimer;
  bool _pollInFlight = false;
  static const _pollInterval = Duration(seconds: 3);

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _load({bool showLoader = true}) async {
    if (_pollInFlight) return;
    _pollInFlight = true;
    if (showLoader && mounted) {
      setState(() {
        _loading = true;
        _loadError = null;
      });
    }
    try {
      final res = await ref.read(apiClientProvider).get('/arena/matches/${widget.matchId}');
      if (!mounted) return;
      final match = res is Map<String, dynamic> ? res : null;
      setState(() {
        _match = match;
        _loading = false;
        _loadError = null;
        _waitingForOpponent = match?['status'] == 'WAITING';
      });
      _syncPolling();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = e.toString();
      });
      _syncPolling();
    } finally {
      _pollInFlight = false;
    }
  }

  void _syncPolling() {
    final shouldPoll = mounted &&
        _match?['status'] == 'WAITING' &&
        _match?['status'] != 'COMPLETED';
    if (shouldPoll && _pollTimer == null) {
      _pollTimer = Timer.periodic(_pollInterval, (_) => _load(showLoader: false));
    } else if (!shouldPoll) {
      _pollTimer?.cancel();
      _pollTimer = null;
    }
  }

  List<dynamic> get _challenges => (_match?['challenges'] as List?) ?? const [];

  int get _answeredCount {
    final value = _match?['answeredCount'];
    if (value is num) return value.toInt();
    return _challenges.where((item) =>
        item is Map && item['answered'] != null).length;
  }

  int get _currentIndex {
    for (var i = 0; i < _challenges.length; i++) {
      final challenge = _challenges[i];
      if (challenge is Map && challenge['answered'] == null) return i;
    }
    return _challenges.length;
  }

  bool get _hasFinished => _challenges.isNotEmpty &&
      (_answeredCount >= _challenges.length || _currentIndex >= _challenges.length);

  Future<void> _submitAnswer(String challengeId, int selectedIndex) async {
    if (_submitting || _hasFinished) return;
    setState(() => _submitting = true);
    try {
      final res = await ref.read(apiClientProvider).post(
        '/arena/matches/${widget.matchId}/answers',
        body: {'challengeId': challengeId, 'selectedIndex': selectedIndex},
      );
      if (res is! Map<String, dynamic>) {
        throw StateError('Unexpected answer response from the server.');
      }
      final updatedMatch = res['match'];
      if (updatedMatch is! Map<String, dynamic>) {
        throw StateError('The server did not return the updated match.');
      }
      if (!mounted) return;
      setState(() {
        _match = updatedMatch;
        final awarded = res['xpAwarded'];
        if (awarded is num && awarded > 0) _xpAwarded = awarded.toInt();
      });
      _syncPolling();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Widget _errorState(bool isAr) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, color: EflColors.red, size: 44),
            const SizedBox(height: 12),
            Text(
              isAr ? 'تعذر تحميل المباراة' : 'Could not load match',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(_loadError ?? '', textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () => _load(),
              icon: const Icon(Icons.refresh),
              label: Text(isAr ? 'إعادة المحاولة' : 'Try again'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _waitingState(bool isAr) {
    final participants = (_match?['participants'] as List?) ?? const [];
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.hourglass_top_rounded, color: EflColors.gold, size: 58),
            const SizedBox(height: 16),
            Text(
              isAr ? 'بنبحث عن منافس...' : 'Finding an opponent...',
              style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              isAr
                  ? 'هنبدأ المباراة تلقائيًا أول ما لاعب تاني ينضم.'
                  : 'The match starts automatically when another player joins.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 14),
            Text(
              isAr
                  ? 'اللاعبون: ${participants.length} / ${_match?['maxPlayers'] ?? 2}'
                  : 'Players: ${participants.length} / ${_match?['maxPlayers'] ?? 2}',
              style: const TextStyle(color: EflColors.gold, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 18),
            const CircularProgressIndicator(),
            const SizedBox(height: 18),
            TextButton.icon(
              onPressed: () => _load(),
              icon: const Icon(Icons.refresh),
              label: Text(isAr ? 'تحقق الآن' : 'Check now'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _completedState(bool isAr) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.emoji_events, color: EflColors.gold, size: 64),
            const SizedBox(height: 12),
            Text(
              isAr ? 'أنهيت أسئلتك!' : 'You finished your questions!',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            Text(
              '${_match?['challengePoints'] ?? 0} / ${_match?['totalChallenges'] ?? _challenges.length * 100} points',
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appSettingsProvider).strings;
    final isAr = s.isAr;
    final challenges = _challenges;
    final status = _match?['status']?.toString();
    final isCompleted = status == 'COMPLETED';

    Widget body;
    if (_loading && _match == null) {
      body = const Center(child: CircularProgressIndicator());
    } else if (_match == null && _loadError != null) {
      body = _errorState(isAr);
    } else if (status == 'WAITING') {
      body = _waitingState(isAr);
    } else if (isCompleted || _hasFinished) {
      body = _completedState(isAr);
    } else if (challenges.isEmpty) {
      body = Center(
        child: Text(isAr ? 'لا توجد أسئلة في المباراة.' : 'No challenges found.'),
      );
    } else if (_currentIndex >= challenges.length) {
      body = _completedState(isAr);
    } else {
      final challenge = challenges[_currentIndex] as Map;
      final options = (challenge['options'] as List?) ?? const [];
      body = Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${isAr ? 'السؤال' : 'Question'} ${_currentIndex + 1} / ${challenges.length} · ${isAr ? challenge['typeAr'] ?? '' : challenge['type'] ?? ''}',
              style: const TextStyle(color: EflColors.gold, fontWeight: FontWeight.w800, fontSize: 13),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Text(
                  (isAr ? challenge['questionAr'] : challenge['question'])?.toString() ?? '',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, height: 1.4),
                ),
              ),
            ),
            const SizedBox(height: 14),
            ...List.generate(options.length, (optIdx) {
              final option = options[optIdx].toString();
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                      alignment: Alignment.centerLeft,
                    ),
                    onPressed: _submitting
                        ? null
                        : () => _submitAnswer(challenge['id'].toString(), optIdx),
                    child: Text(
                      option,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              );
            }),
            if (_submitting)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: LinearProgressIndicator(),
              ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: EflAppBar(
        title: isAr ? 'مباراة الأرينا' : 'Arena Match',
        subtitle: status == 'WAITING'
            ? (isAr ? 'في انتظار منافس' : 'Waiting for opponent')
            : '${_match?['challengePoints'] ?? 0} pts',
        showBack: true,
        showBell: false,
      ),
      body: body,
    );
  }
}
