import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/l10n/efl_strings.dart';
import '../../core/theme/efl_colors.dart';
import '../../shared/widgets/efl_widgets.dart';

// ============================================================
// HELPERS FOR STATUS & FORMATTING
// ============================================================

bool isLiveStatus(String status) {
  final s = status.toUpperCase();
  return s == 'LIVE' || s == '1H' || s == 'HT' || s == '2H' || s == 'ET' || s == 'PEN';
}

String formatStatusLabel(String status, dynamic minute, EflStrings s) {
  switch (status.toUpperCase()) {
    case '1H':
      return minute != null ? 'LIVE · ${minute}\' (1H)' : '1H';
    case '2H':
      return minute != null ? 'LIVE · ${minute}\' (2H)' : '2H';
    case 'LIVE':
      return minute != null ? 'LIVE · ${minute}\'' : 'LIVE';
    case 'HT':
      return s.tr('HT', 'نهاية الشوط الأول');
    case 'ET':
      return minute != null ? 'ET · ${minute}\'' : s.tr('Extra Time', 'وقت إضافي');
    case 'PEN':
      return s.tr('PEN', 'ركلات ترجيح');
    case 'FT':
      return s.tr('FT', 'انتهت');
    case 'PST':
      return s.tr('Postponed', 'مؤجلة');
    case 'CANC':
      return s.tr('Cancelled', 'ملغاة');
    default:
      return s.tr('Upcoming', 'قادمة');
  }
}

// ============================================================
// 1. MATCH CENTER HEADER
// ============================================================

class MatchCenterHeader extends StatelessWidget {
  const MatchCenterHeader({
    super.key,
    required this.fixture,
    required this.strings,
  });

  final Map<String, dynamic> fixture;
  final EflStrings strings;

  @override
  Widget build(BuildContext context) {
    final home = fixture['homeClub'] as Map<String, dynamic>?;
    final away = fixture['awayClub'] as Map<String, dynamic>?;
    final gw = fixture['gameweek'] as Map<String, dynamic>?;
    final status = (fixture['status']?.toString() ?? 'NS').toUpperCase();
    final live = isLiveStatus(status);
    final finished = status == 'FT';
    final hasScore = live || finished || fixture['homeScore'] != null;

    DateTime? kickoff;
    if (fixture['kickoff'] != null) {
      kickoff = DateTime.tryParse(fixture['kickoff'].toString())?.toLocal();
    }
    final dateText = kickoff != null ? DateFormat('EEE, d MMM yyyy').format(kickoff) : '—';
    final timeText = kickoff != null ? DateFormat('HH:mm').format(kickoff) : '—';
    final venue = fixture['venue']?.toString();

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [EflColors.navyDark, EflColors.navy, Color(0xFF1E3756)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: EflColors.gold.withValues(alpha: 0.38)),
        boxShadow: [
          BoxShadow(
            color: EflColors.navyDark.withValues(alpha: 0.25),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          // Top Meta Row: Competition + GW & Status Pill
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.tr('Egyptian Premier League', 'الدوري المصري الممتاز'),
                      style: const TextStyle(
                        color: EflColors.gold,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (gw != null)
                      Text(
                        strings.tr('Gameweek ${gw['number'] ?? ''}', 'الجولة ${gw['number'] ?? ''}'),
                        style: const TextStyle(color: Colors.white70, fontSize: 11),
                      ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: live
                      ? EflColors.red
                      : finished
                          ? Colors.white.withValues(alpha: 0.14)
                          : EflColors.gold.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (live) ...[
                      Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 5),
                    ],
                    Text(
                      formatStatusLabel(status, fixture['minute'], strings),
                      style: TextStyle(
                        color: (live || finished) ? Colors.white : EflColors.gold,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Teams & Scoreboard
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: _TeamColumn(
                  name: home?['name']?.toString() ?? 'Home',
                  shortCode: home?['shortCode']?.toString() ?? 'H',
                  colorHex: home?['primaryColor']?.toString(),
                  logoUrl: home?['logoUrl']?.toString(),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Column(
                  children: [
                    Text(
                      hasScore
                          ? '${fixture['homeScore'] ?? 0} - ${fixture['awayScore'] ?? 0}'
                          : timeText,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5,
                      ),
                    ),
                    if (finished && fixture['homeHtScore'] != null)
                      Container(
                        margin: const EdgeInsets.only(top: 4),
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'HT ${fixture['homeHtScore']} - ${fixture['awayHtScore']}',
                          style: const TextStyle(
                            color: EflColors.gold,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      )
                    else if (!hasScore)
                      Text(
                        strings.tr('KICK-OFF', 'موعد المباراة'),
                        style: const TextStyle(
                          color: EflColors.gold,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1,
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: _TeamColumn(
                  name: away?['name']?.toString() ?? 'Away',
                  shortCode: away?['shortCode']?.toString() ?? 'A',
                  colorHex: away?['primaryColor']?.toString(),
                  logoUrl: away?['logoUrl']?.toString(),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),
          const Divider(color: Colors.white12, height: 1),
          const SizedBox(height: 10),

          // Date, Time & Stadium Row
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 14,
            runSpacing: 6,
            children: [
              _MetaChip(icon: Icons.calendar_today, text: dateText),
              _MetaChip(icon: Icons.schedule, text: timeText),
              if (venue != null && venue.trim().isNotEmpty)
                _MetaChip(icon: Icons.stadium_outlined, text: venue),
            ],
          ),
        ],
      ),
    );
  }
}

class _TeamColumn extends StatelessWidget {
  const _TeamColumn({
    required this.name,
    required this.shortCode,
    this.colorHex,
    this.logoUrl,
  });

  final String name;
  final String shortCode;
  final String? colorHex;
  final String? logoUrl;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ClubBadge(code: shortCode, colorHex: colorHex, logoUrl: logoUrl, size: 54),
        const SizedBox(height: 8),
        Text(
          name,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            height: 1.15,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          shortCode,
          style: const TextStyle(
            color: Colors.white54,
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
          ),
        ),
      ],
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12.5, color: EflColors.gold),
        const SizedBox(width: 4),
        Text(text, style: const TextStyle(color: Colors.white70, fontSize: 11.5)),
      ],
    );
  }
}

// ============================================================
// 2. EVENTS TIMELINE TAB
// ============================================================

class MatchEventsTimeline extends StatelessWidget {
  const MatchEventsTimeline({
    super.key,
    required this.events,
    required this.status,
    required this.strings,
  });

  final List<dynamic> events;
  final String status;
  final EflStrings strings;

  int _parseMinuteSort(dynamic raw) {
    final str = raw?.toString() ?? '0';
    final parts = str.split('+');
    final base = int.tryParse(parts[0].trim()) ?? 0;
    final extra = parts.length > 1 ? (int.tryParse(parts[1].trim()) ?? 0) : 0;
    return base * 100 + extra;
  }

  _EventVisual _visualForType(String rawType) {
    switch (rawType.toLowerCase()) {
      case 'goal':
        return const _EventVisual(Icons.sports_soccer, EflColors.green, 'Goal');
      case 'penalty_goal':
        return const _EventVisual(Icons.sports_soccer, EflColors.green, 'Penalty Goal');
      case 'missed_penalty':
      case 'penalty_missed':
        return const _EventVisual(Icons.cancel_outlined, EflColors.red, 'Missed Penalty');
      case 'own_goal':
        return const _EventVisual(Icons.sports_soccer, EflColors.red, 'Own Goal');
      case 'yellow_card':
        return const _EventVisual(Icons.style, Color(0xFFE0A800), 'Yellow Card');
      case 'yellow_red_card':
        return const _EventVisual(Icons.style, EflColors.red, '2nd Yellow / Red');
      case 'red_card':
        return const _EventVisual(Icons.style, EflColors.red, 'Red Card');
      case 'substitution':
        return const _EventVisual(Icons.swap_horiz, Color(0xFF1565C0), 'Substitution');
      case 'var':
        return const _EventVisual(Icons.tv, EflColors.navy, 'VAR Decision');
      default:
        return _EventVisual(Icons.fiber_manual_record, EflColors.lightMuted, rawType);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (events.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
          child: Column(
            children: [
              const Icon(Icons.timeline, size: 42, color: EflColors.gold),
              const SizedBox(height: 10),
              Text(
                status.toUpperCase() == 'NS'
                    ? strings.tr(
                        'No match events yet. Events will appear when the match begins.',
                        'لا توجد أحداث بعد. ستظهر الأحداث عند انطلاق المباراة.',
                      )
                    : strings.tr(
                        'No match events recorded for this fixture.',
                        'لا توجد أحداث مسجلة لهذه المباراة.',
                      ),
                textAlign: TextAlign.center,
                style: const TextStyle(color: EflColors.lightMuted, fontSize: 13.5),
              ),
            ],
          ),
        ),
      );
    }

    final sorted = [...events]..sort((a, b) {
        final am = _parseMinuteSort((a as Map)['event_minute'] ?? a['minute']);
        final bm = _parseMinuteSort((b as Map)['event_minute'] ?? b['minute']);
        return am.compareTo(bm);
      });

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        child: Column(
          children: sorted.map((raw) {
            final ev = raw as Map;
            final type = ev['event_type']?.toString() ?? ev['type']?.toString() ?? '';
            final vis = _visualForType(type);
            final minute = ev['event_minute']?.toString() ?? ev['minute']?.toString() ?? '';
            final isAway = ev['team']?.toString().toLowerCase() == 'away';

            String primary = '';
            String? secondary;

            if (type.toLowerCase() == 'substitution') {
              final pIn = (ev['player_in'] as Map?)?['name']?.toString();
              final pOut = (ev['player_out'] as Map?)?['name']?.toString();
              primary = pIn ?? ev['player']?['name']?.toString() ?? 'Sub';
              if (pOut != null) secondary = '${strings.tr('Out', 'خروج')}: $pOut';
            } else {
              primary = (ev['player'] as Map?)?['name']?.toString() ?? ev['playerName']?.toString() ?? 'Unknown';
              final assist = (ev['assist_player'] as Map?)?['name']?.toString() ??
                  (ev['assist'] as Map?)?['name']?.toString();
              if (assist != null) {
                secondary = '${strings.tr('Assist', 'صناعة')}: $assist';
              } else {
                secondary = vis.label;
              }
            }

            final content = Column(
              crossAxisAlignment: isAway ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                Text(
                  primary,
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                  textAlign: isAway ? TextAlign.end : TextAlign.start,
                ),
                if (secondary != null)
                  Text(
                    secondary,
                    style: const TextStyle(fontSize: 11, color: EflColors.lightMuted),
                    textAlign: isAway ? TextAlign.end : TextAlign.start,
                  ),
              ],
            );

            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: isAway ? const SizedBox.shrink() : content,
                  ),
                  Container(
                    width: 68,
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 6),
                    decoration: BoxDecoration(
                      color: vis.color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: vis.color.withValues(alpha: 0.35)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(vis.icon, size: 13, color: vis.color),
                        const SizedBox(width: 3),
                        Flexible(
                          child: Text(
                            minute.isNotEmpty ? "$minute'" : '•',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              color: vis.color,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: isAway ? content : const SizedBox.shrink(),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

class _EventVisual {
  const _EventVisual(this.icon, this.color, this.label);
  final IconData icon;
  final Color color;
  final String label;
}

// ============================================================
// 3. LINEUPS TAB (WITH PITCH & HONEST UNAVAILABLE STATE)
// ============================================================

class MatchLineupsView extends StatefulWidget {
  const MatchLineupsView({
    super.key,
    required this.lineupsJson,
    required this.homeClub,
    required this.awayClub,
    required this.strings,
  });

  final dynamic lineupsJson;
  final Map<String, dynamic>? homeClub;
  final Map<String, dynamic>? awayClub;
  final EflStrings strings;

  @override
  State<MatchLineupsView> createState() => _MatchLineupsViewState();
}

class _MatchLineupsViewState extends State<MatchLineupsView> {
  int _teamTab = 0; // 0 = Home, 1 = Away

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    final raw = widget.lineupsJson;

    if (raw == null || (raw is List && raw.isEmpty) || (raw is Map && raw.isEmpty)) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 20),
          child: Column(
            children: [
              const Icon(Icons.groups_outlined, size: 44, color: EflColors.gold),
              const SizedBox(height: 10),
              Text(
                s.tr(
                  'Lineups will be available when officially announced.',
                  'ستتوفر التشكيلات فور إعلانها رسمياً.',
                ),
                textAlign: TextAlign.center,
                style: const TextStyle(color: EflColors.lightMuted, fontSize: 13.5),
              ),
            ],
          ),
        ),
      );
    }

    Map<String, dynamic>? teamLineup;
    if (raw is Map<String, dynamic>) {
      teamLineup = (_teamTab == 0 ? raw['home'] : raw['away']) as Map<String, dynamic>?;
    } else if (raw is List && raw.length > _teamTab) {
      teamLineup = raw[_teamTab] as Map<String, dynamic>?;
    }

    final startXI = (teamLineup?['startXI'] as List?) ?? (teamLineup?['starting'] as List?) ?? [];
    final subs = (teamLineup?['substitutes'] as List?) ?? (teamLineup?['bench'] as List?) ?? [];
    final formation = teamLineup?['formation']?.toString();
    final coach = teamLineup?['coach'] is Map
        ? teamLineup!['coach']['name']?.toString()
        : teamLineup?['coach']?.toString();

    return Column(
      children: [
        EflSegmentedTabs(
          tabs: [
            widget.homeClub?['name']?.toString() ?? 'Home',
            widget.awayClub?['name']?.toString() ?? 'Away',
          ],
          selectedIndex: _teamTab,
          onChanged: (i) => setState(() => _teamTab = i),
        ),
        const SizedBox(height: 12),
        if (formation != null || coach != null)
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  if (formation != null)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: EflColors.navy,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        formation,
                        style: const TextStyle(color: EflColors.gold, fontWeight: FontWeight.w800, fontSize: 12),
                      ),
                    ),
                  const Spacer(),
                  if (coach != null)
                    Text(
                      '${s.tr('Coach', 'المدرب')}: $coach',
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                    ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.tr('Starting XI', 'التشكيلة الأساسية'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                const SizedBox(height: 8),
                ...startXI.map((item) {
                  final p = (item is Map && item['player'] is Map) ? item['player'] as Map : (item as Map);
                  return ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      radius: 14,
                      backgroundColor: EflColors.navy,
                      child: Text('${p['number'] ?? '—'}', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
                    ),
                    title: Text(p['name']?.toString() ?? '', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    trailing: Text(p['pos']?.toString() ?? '', style: const TextStyle(color: EflColors.lightMuted, fontSize: 11.5, fontWeight: FontWeight.w700)),
                  );
                }),
                if (subs.isNotEmpty) ...[
                  const Divider(),
                  Text(s.tr('Substitutes', 'البدلاء'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                  const SizedBox(height: 6),
                  ...subs.map((item) {
                    final p = (item is Map && item['player'] is Map) ? item['player'] as Map : (item as Map);
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        radius: 13,
                        backgroundColor: EflColors.lightSurfaceAlt,
                        child: Text('${p['number'] ?? '—'}', style: const TextStyle(color: EflColors.navy, fontSize: 10.5, fontWeight: FontWeight.w800)),
                      ),
                      title: Text(p['name']?.toString() ?? '', style: const TextStyle(fontSize: 12.5)),
                    );
                  }),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ============================================================
// 4. STATS COMPARISON TAB
// ============================================================

class MatchStatsView extends StatelessWidget {
  const MatchStatsView({
    super.key,
    required this.statsJson,
    required this.homeName,
    required this.awayName,
    required this.strings,
  });

  final dynamic statsJson;
  final String homeName;
  final String awayName;
  final EflStrings strings;

  double _toNum(dynamic val) {
    if (val is num) return val.toDouble();
    final cleaned = val?.toString().replaceAll('%', '').trim() ?? '';
    return double.tryParse(cleaned) ?? 0;
  }

  @override
  Widget build(BuildContext context) {
    if (statsJson == null || (statsJson is List && statsJson.isEmpty) || (statsJson is Map && statsJson.isEmpty)) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 20),
          child: Column(
            children: [
              const Icon(Icons.bar_chart_outlined, size: 44, color: EflColors.gold),
              const SizedBox(height: 10),
              Text(
                strings.tr(
                  'Match statistics are not available from the active data provider for this fixture.',
                  'إحصائيات المباراة غير متوفرة حالياً من مزود البيانات لهذه المباراة.',
                ),
                textAlign: TextAlign.center,
                style: const TextStyle(color: EflColors.lightMuted, fontSize: 13.5),
              ),
            ],
          ),
        ),
      );
    }

    final rows = <Map<String, dynamic>>[];
    if (statsJson is Map<String, dynamic>) {
      statsJson.forEach((k, v) {
        if (v is Map) {
          rows.add({'label': k, 'home': v['home'] ?? 0, 'away': v['away'] ?? 0});
        }
      });
    } else if (statsJson is List && statsJson.length >= 2) {
      final homeList = (statsJson[0]['statistics'] as List?) ?? [];
      final awayList = (statsJson[1]['statistics'] as List?) ?? [];
      for (int i = 0; i < homeList.length; i++) {
        final h = homeList[i] as Map;
        final label = h['type']?.toString() ?? '';
        final aMatch = awayList.cast<Map>().firstWhere(
              (x) => x['type']?.toString() == label,
              orElse: () => {'value': 0},
            );
        rows.add({'label': label, 'home': h['value'] ?? 0, 'away': aMatch['value'] ?? 0});
      }
    }

    if (rows.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: Text(strings.tr('No statistics available.', 'لا توجد إحصائيات متاحة.')),
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(child: Text(homeName, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5))),
                Text(strings.tr('STATS', 'الإحصائيات'), style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: EflColors.gold)),
                Expanded(child: Text(awayName, textAlign: TextAlign.end, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5))),
              ],
            ),
            const Divider(height: 20),
            ...rows.map((r) {
              final hVal = _toNum(r['home']);
              final aVal = _toNum(r['away']);
              final total = (hVal + aVal) > 0 ? (hVal + aVal) : 1.0;
              final hRatio = (hVal / total).clamp(0.0, 1.0);
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('${r['home']}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
                        Text(r['label'].toString(), style: const TextStyle(fontSize: 12, color: EflColors.lightMuted, fontWeight: FontWeight.w600)),
                        Text('${r['away']}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: Row(
                        children: [
                          Expanded(
                            flex: (hRatio * 100).round().clamp(1, 99),
                            child: Container(height: 7, color: EflColors.red),
                          ),
                          const SizedBox(width: 2),
                          Expanded(
                            flex: ((1 - hRatio) * 100).round().clamp(1, 99),
                            child: Container(height: 7, color: EflColors.navy),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// 5. FANTASY MATCH PERFORMANCE TAB
// ============================================================

class MatchFantasyView extends StatefulWidget {
  const MatchFantasyView({
    super.key,
    required this.playerPoints,
    required this.mySquadPlayerIds,
    required this.strings,
  });

  final List<dynamic> playerPoints;
  final Set<String> mySquadPlayerIds;
  final EflStrings strings;

  @override
  State<MatchFantasyView> createState() => _MatchFantasyViewState();
}

class _MatchFantasyViewState extends State<MatchFantasyView> {
  String _filter = 'ALL'; // ALL | GK | DEF | MID | FWD | MINE
  String _sort = 'points'; // points | goals | assists | minutes

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    final list = widget.playerPoints.cast<Map<String, dynamic>>().where((pp) {
      final p = pp['player'] as Map<String, dynamic>?;
      final pos = p?['position']?.toString() ?? 'MID';
      final pid = pp['playerId']?.toString() ?? p?['id']?.toString() ?? '';
      if (_filter == 'MINE') return widget.mySquadPlayerIds.contains(pid);
      if (_filter != 'ALL') return pos == _filter;
      return true;
    }).toList();

    list.sort((a, b) {
      num av = 0, bv = 0;
      switch (_sort) {
        case 'goals':
          av = (a['goals'] as num?) ?? 0;
          bv = (b['goals'] as num?) ?? 0;
          break;
        case 'assists':
          av = (a['assists'] as num?) ?? 0;
          bv = (b['assists'] as num?) ?? 0;
          break;
        case 'minutes':
          av = (a['minutes'] as num?) ?? 0;
          bv = (b['minutes'] as num?) ?? 0;
          break;
        default:
          av = (a['totalPoints'] as num?) ?? 0;
          bv = (b['totalPoints'] as num?) ?? 0;
      }
      return bv.compareTo(av);
    });

    final filters = [
      ('ALL', s.tr('All', 'الكل')),
      ('GK', 'GK'),
      ('DEF', 'DEF'),
      ('MID', 'MID'),
      ('FWD', 'FWD'),
      ('MINE', s.tr('My Players', 'لاعبي فريقي')),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: filters.map((f) {
              final active = _filter == f.$1;
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text(f.$2),
                  selected: active,
                  selectedColor: f.$1 == 'MINE' ? EflColors.gold : EflColors.navy,
                  labelStyle: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: active ? (f.$1 == 'MINE' ? EflColors.navyDark : Colors.white) : null,
                  ),
                  onSelected: (_) => setState(() => _filter = f.$1),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Text(
              '${list.length} ${s.tr('Players', 'لاعب')}',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: EflColors.lightMuted),
            ),
            const Spacer(),
            DropdownButton<String>(
              value: _sort,
              underline: const SizedBox.shrink(),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Theme.of(context).colorScheme.onSurface,
              ),
              items: [
                DropdownMenuItem(value: 'points', child: Text(s.tr('Highest Points', 'الأعلى نقاطاً'))),
                DropdownMenuItem(value: 'goals', child: Text(s.tr('Goals', 'الأهداف'))),
                DropdownMenuItem(value: 'assists', child: Text(s.tr('Assists', 'الصناعة'))),
                DropdownMenuItem(value: 'minutes', child: Text(s.tr('Minutes', 'الدقائق'))),
              ],
              onChanged: (v) => setState(() => _sort = v ?? 'points'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (list.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: Text(
                  _filter == 'MINE'
                      ? s.tr('None of your fantasy squad players appeared in this match.', 'لا يوجد لاعبون من فريقك في هذه المباراة.')
                      : s.tr('Fantasy points will appear once match events are recorded.', 'ستظهر نقاط الفانتازي فور تسجيل أحداث المباراة.'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: EflColors.lightMuted, fontSize: 13),
                ),
              ),
            ),
          )
        else
          ...list.map((pp) {
            final p = pp['player'] as Map<String, dynamic>?;
            final club = p?['club'] as Map<String, dynamic>?;
            final pid = pp['playerId']?.toString() ?? p?['id']?.toString() ?? '';
            final isMine = widget.mySquadPlayerIds.contains(pid);
            final pts = (pp['totalPoints'] as num?)?.toInt() ?? 0;

            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: isMine ? EflColors.gold : Theme.of(context).colorScheme.outline,
                  width: isMine ? 1.8 : 1,
                ),
              ),
              child: ListTile(
                onTap: pid.startsWith('ev-') ? null : () => context.push('/player/$pid'),
                leading: PlayerAvatar(
                  photoUrl: p?['photoUrl']?.toString(),
                  clubCode: club?['shortCode']?.toString() ?? 'EFL',
                  clubColorHex: club?['primaryColor']?.toString(),
                  clubLogoUrl: club?['logoUrl']?.toString(),
                  size: 42,
                ),
                title: Row(
                  children: [
                    Expanded(
                      child: Text(
                        p?['name']?.toString() ?? '',
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (isMine) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: EflColors.gold,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          s.tr('MY TEAM', 'فريقي'),
                          style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w900, color: EflColors.navyDark),
                        ),
                      ),
                    ],
                  ],
                ),
                subtitle: Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('${p?['position'] ?? ''} · ${club?['shortCode'] ?? ''}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                    if ((pp['goals'] ?? 0) > 0) _statTag('⚽ ${pp['goals']}', EflColors.green),
                    if ((pp['assists'] ?? 0) > 0) _statTag('🅰️ ${pp['assists']}', EflColors.navy),
                    if (pp['cleanSheet'] == true) _statTag('CS', EflColors.green),
                    if ((pp['yellowCards'] ?? 0) > 0) _statTag('YC ${pp['yellowCards']}', const Color(0xFFD49A00)),
                    if ((pp['redCards'] ?? 0) > 0) _statTag('RC ${pp['redCards']}', EflColors.red),
                    if (pp['minutes'] != null) _statTag("${pp['minutes']}'", EflColors.lightMuted),
                  ],
                ),
                trailing: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: pts > 0
                        ? EflColors.greenSoft
                        : pts < 0
                            ? EflColors.redSoft
                            : EflColors.lightSurfaceAlt,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$pts ${s.tr('pts', 'ن')}',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 12.5,
                      color: pts > 0
                          ? EflColors.green
                          : pts < 0
                              ? EflColors.red
                              : EflColors.navy,
                    ),
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _statTag(String text, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(text, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: color)),
      );
}

// ============================================================
// 6. LOADING SKELETON
// ============================================================

class MatchCenterSkeleton extends StatelessWidget {
  const MatchCenterSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).brightness == Brightness.dark
        ? EflColors.darkSurfaceAlt
        : EflColors.lightSurfaceAlt;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(height: 190, decoration: BoxDecoration(color: base, borderRadius: BorderRadius.circular(20))),
        const SizedBox(height: 14),
        Container(height: 44, decoration: BoxDecoration(color: base, borderRadius: BorderRadius.circular(24))),
        const SizedBox(height: 14),
        ...List.generate(
          4,
          (_) => Container(
            height: 62,
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(color: base, borderRadius: BorderRadius.circular(14)),
          ),
        ),
      ],
    );
  }
}
