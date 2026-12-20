import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/l10n/efl_currency.dart';
import '../../core/theme/efl_colors.dart';
import '../../providers/app_providers.dart';
import '../../shared/widgets/efl_app_bar.dart';
import '../../shared/widgets/efl_widgets.dart';

class TransfersScreen extends ConsumerStatefulWidget {
  const TransfersScreen({super.key});

  @override
  ConsumerState<TransfersScreen> createState() => _TransfersScreenState();
}

class _TransfersScreenState extends ConsumerState<TransfersScreen> {
  final _searchCtrl = TextEditingController();
  bool _loading = true;
  String _position = 'ALL';
  String _sort = 'totalPoints';
  String? _clubId;

  List<dynamic> _clubs = [];
  List<dynamic> _players = [];
  Map<String, dynamic>? _team;
  Set<String> _squadIds = {};
  Map<String, dynamic>? _pendingOut;
  Map<String, dynamic>? _pendingIn;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final api = ref.read(apiClientProvider);
      final results = await Future.wait([
        api.get('/fantasy/team').catchError((_) => null),
        api.get('/football/clubs').catchError((_) => []),
        api.get('/football/players', query: {
          if (_position != 'ALL') 'position': _position,
          if (_clubId != null) 'clubId': _clubId,
          if (_searchCtrl.text.trim().isNotEmpty) 'search': _searchCtrl.text.trim(),
          'sort': _sort,
          'limit': 100,
        }),
      ]);
      final team = results[0] as Map<String, dynamic>?;
      final teamSlots = (team?['players'] as List?) ?? [];
      setState(() {
        _team = team;
        _squadIds = teamSlots.map((s) => s['playerId'].toString()).toSet();
        _clubs = (results[1] as List?) ?? [];
        _players = ((results[2] as Map?)?['items'] as List?) ?? [];
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  Future<void> _confirmStagedTransfer() async {
    if (_pendingOut == null || _pendingIn == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Review Transfer'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('OUT: ${_pendingOut!['name']} (${EflCurrency.formatMillions(_pendingOut!['price'] as num?)})',
                style: const TextStyle(color: EflColors.red, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text('IN: ${_pendingIn!['name']} (${EflCurrency.formatMillions(_pendingIn!['price'] as num?)})',
                style: const TextStyle(color: EflColors.green, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            Text('Free transfers available: ${_team?['freeTransfers'] ?? 0}'),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Confirm Transfer')),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await ref.read(apiClientProvider).post('/fantasy/transfers', body: {
        'transfers': [
          {
            'playerOutId': _pendingOut!['id'],
            'playerInId': _pendingIn!['id'],
          }
        ],
      });
      setState(() {
        _pendingOut = null;
        _pendingIn = null;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(backgroundColor: EflColors.green, content: Text('Transfer confirmed!')),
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
    final s = ref.watch(appSettingsProvider).strings;
    final bankNum = (_team?['bank'] as num?)?.toDouble() ?? 0.0;
    final free = _team?['freeTransfers'] ?? 0;
    final valueNum = (_team?['squadValue'] as num?)?.toDouble() ?? 0.0;
    final stagedCount = (_pendingOut != null && _pendingIn != null) ? 1 : 0;

    return Scaffold(
      appBar: const EflAppBar(),
      body: Column(
        children: [
          Container(
            color: Theme.of(context).colorScheme.surface,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Flexible(child: _metric(s.inTheBank, EflCurrency.formatMillions(bankNum, isArabic: s.isAr), EflColors.green)),
                Flexible(child: _metric(s.freeTransfers, '$free', Theme.of(context).colorScheme.onSurface)),
                Flexible(child: _metric(s.squadValue, EflCurrency.formatMillions(valueNum, isArabic: s.isAr), Theme.of(context).colorScheme.onSurface)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
            child: Column(
              children: [
                Row(
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => context.push('/transfers/history'),
                      icon: const Icon(Icons.history, size: 16, color: EflColors.red),
                      label: Text(s.history, style: const TextStyle(fontSize: 12)),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: () => context.push('/compare'),
                      icon: const Icon(Icons.compare_arrows, size: 16, color: EflColors.gold),
                      label: Text(s.compare, style: const TextStyle(fontSize: 12)),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: _load,
                      icon: const Icon(Icons.refresh, size: 16),
                      label: Text(s.sync),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _searchCtrl,
                  onSubmitted: (_) => _load(),
                  decoration: InputDecoration(
                    hintText: s.searchHint,
                    prefixIcon: const Icon(Icons.search),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: ['ALL', 'GK', 'DEF', 'MID', 'FWD'].map((pos) {
                      final active = _position == pos;
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(pos == 'ALL' ? 'All' : pos),
                          selected: active,
                          selectedColor: EflColors.navy,
                          labelStyle: TextStyle(
                            color: active ? Colors.white : null,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                          onSelected: (_) {
                            setState(() => _position = pos);
                            _load();
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    if (_pendingOut != null)
            Container(
              width: double.infinity,
              color: EflColors.goldSoft,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      s.isAr
                          ? 'تبديل ${_pendingOut!['name']} (${_pendingOut!['position']}) — يتم عرض لاعبي ${_pendingOut!['position']} فقط'
                          : 'Replacing ${_pendingOut!['name']} (${_pendingOut!['position']}) — showing ${_pendingOut!['position']} only',
                      style: const TextStyle(
                        color: EflColors.navyDark,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _pendingOut = null;
                        _pendingIn = null;
                        _position = 'ALL';
                      });
                      _load();
                    },
                    child: Text(s.tr('Cancel', 'إلغاء')),
                  ),
                ],
              ),
            ),
          Expanded(
                      child: DropdownButtonFormField<String?>(
                        initialValue: _clubId,
                        isDense: true,
                        decoration: const InputDecoration(isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
                        items: [
                          const DropdownMenuItem(value: null, child: Text('All Clubs')),
                          ..._clubs.map((c) => DropdownMenuItem(
                                value: c['id'].toString(),
                                child: Text(c['name'].toString(), overflow: TextOverflow.ellipsis),
                              )),
                        ],
                        onChanged: (v) {
                          setState(() => _clubId = v);
                          _load();
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (_pendingOut != null)
            Container(
              width: double.infinity,
              color: EflColors.goldSoft,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      s.isAr
                          ? 'تبديل ${_pendingOut!['name']} (${_pendingOut!['position']}) — يتم عرض لاعبي ${_pendingOut!['position']} فقط'
                          : 'Replacing ${_pendingOut!['name']} (${_pendingOut!['position']}) — showing ${_pendingOut!['position']} only',
                      style: const TextStyle(
                        color: EflColors.navyDark,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _pendingOut = null;
                        _pendingIn = null;
                        _position = 'ALL';
                      });
                      _load();
                    },
                    child: Text(s.tr('Cancel', 'إلغاء')),
                  ),
                ],
              ),
            ),
          Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _sort,
                        isDense: true,
                        decoration: const InputDecoration(isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
                        items: const [
                          DropdownMenuItem(value: 'totalPoints', child: Text('Total Points')),
                          DropdownMenuItem(value: 'price', child: Text('Price')),
                          DropdownMenuItem(value: 'form', child: Text('Form')),
                        ],
                        onChanged: (v) {
                          setState(() => _sort = v ?? 'totalPoints');
                          _load();
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (_pendingOut != null)
            Container(
              width: double.infinity,
              color: EflColors.goldSoft,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      s.isAr
                          ? 'تبديل ${_pendingOut!['name']} (${_pendingOut!['position']}) — يتم عرض لاعبي ${_pendingOut!['position']} فقط'
                          : 'Replacing ${_pendingOut!['name']} (${_pendingOut!['position']}) — showing ${_pendingOut!['position']} only',
                      style: const TextStyle(
                        color: EflColors.navyDark,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _pendingOut = null;
                        _pendingIn = null;
                        _position = 'ALL';
                      });
                      _load();
                    },
                    child: Text(s.tr('Cancel', 'إلغاء')),
                  ),
                ],
              ),
            ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _players.isEmpty
                    ? const EflStatusView(
                        icon: Icons.person_search,
                        title: 'No players found',
                        message: 'Try adjusting your filters or sync players from SoccerDataAPI.',
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                        itemCount: _players.length,
                        itemBuilder: (_, i) {
                          final p = _players[i] as Map<String, dynamic>;
                          final club = p['club'] as Map<String, dynamic>?;
                          final inSquad = _squadIds.contains(p['id'].toString());
                          final isStaged = _pendingOut?['id'] == p['id'] || _pendingIn?['id'] == p['id'];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            color: isStaged ? EflColors.goldSoft : null,
                            child: ListTile(
                              onTap: () => context.push('/player/${p['id']}'),
                              leading: PlayerAvatar(
                                photoUrl: p['photoUrl']?.toString(),
                                clubCode: club?['shortCode']?.toString() ?? 'EFL',
                                clubColorHex: club?['primaryColor']?.toString(),
                                clubLogoUrl: club?['logoUrl']?.toString(),
                                size: 42,
                              ),
                              title: Row(
                                children: [
                                  if (_pendingOut != null)
            Container(
              width: double.infinity,
              color: EflColors.goldSoft,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      s.isAr
                          ? 'تبديل ${_pendingOut!['name']} (${_pendingOut!['position']}) — يتم عرض لاعبي ${_pendingOut!['position']} فقط'
                          : 'Replacing ${_pendingOut!['name']} (${_pendingOut!['position']}) — showing ${_pendingOut!['position']} only',
                      style: const TextStyle(
                        color: EflColors.navyDark,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _pendingOut = null;
                        _pendingIn = null;
                        _position = 'ALL';
                      });
                      _load();
                    },
                    child: Text(s.tr('Cancel', 'إلغاء')),
                  ),
                ],
              ),
            ),
          Expanded(
                                    child: Text(
                                      p['name']?.toString() ?? '',
                                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (p['rating'] != null) ...[
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: EflColors.navy,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        '${p['rating']}',
                                        style: const TextStyle(
                                          color: EflColors.gold,
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              subtitle: Text(
                                '${p['position']} · ${EflCurrency.formatMillions(p['price'] as num?, isArabic: s.isAr)} · ${p['totalPoints'] ?? 0} pts',
                                style: const TextStyle(fontSize: 12),
                              ),
                              trailing: IconButton(
                                icon: Icon(
                                  inSquad ? Icons.remove_circle : Icons.add_circle,
                                  color: inSquad ? EflColors.red : EflColors.green,
                                  size: 30,
                                ),
                                onPressed: () {
                                  if (inSquad) {
                                    final pos = p['position']?.toString() ?? 'ALL';
                                    setState(() {
                                      _pendingOut = p;
                                      _pendingIn = null;
                                      _position = pos;
                                    });
                                    _load();
                                  } else {
                                    if (_pendingOut != null &&
                                        p['position'] != _pendingOut!['position']) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            'Please select a ${_pendingOut!['position']} player.',
                                          ),
                                        ),
                                      );
                                      return;
                                    }
                                    setState(() => _pendingIn = p);
                                  }
                                },
                              ),
                            ),
                          );
                        },
                      ),
          ),
          Container(
            color: EflColors.navyDark,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$stagedCount transfer${stagedCount == 1 ? '' : 's'} staged',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13),
                    ),
                    Text(
                      _pendingOut != null
                          ? 'OUT: ${_pendingOut!['displayName']}'
                          : 'Tap - then + to stage swap',
                      style: const TextStyle(color: EflColors.gold, fontSize: 11),
                    ),
                  ],
                ),
                const Spacer(),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(138, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  onPressed: stagedCount > 0 ? _confirmStagedTransfer : null,
                  child: Text(s.confirmTransfer, style: const TextStyle(fontSize: 12.5)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _metric(String label, String val, Color color) => Column(
        children: [
          Text(label, style: const TextStyle(fontSize: 11, color: EflColors.lightMuted)),
          const SizedBox(height: 2),
          Text(val, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: color)),
        ],
      );
}
