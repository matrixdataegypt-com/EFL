'use strict';

/**
 * Conservative participation parser for SoccerDataAPI match payloads.
 * Only a provider-confirmed/live lineup is accepted. Minutes are returned
 * only when a completed fixture and sufficient substitution timing exist.
 */
function lineupPlayers(lineups, side) {
  if (!lineups || typeof lineups !== 'object') return [];
  const sideData = lineups[side];
  if (Array.isArray(sideData)) return sideData;
  if (!sideData || typeof sideData !== 'object') return [];
  if (Array.isArray(sideData.players)) return sideData.players;
  if (Array.isArray(sideData.lineup)) return sideData.lineup;
  if (Array.isArray(sideData.starting)) return sideData.starting;
  return [];
}

function playerId(entry) {
  const raw = entry?.player_id ?? entry?.id ?? entry?.player?.id;
  const id = Number(raw);
  return Number.isInteger(id) && id > 0 ? id : null;
}

function eventMinute(event) {
  const raw = event?.minute ?? event?.time ?? event?.elapsed;
  const value = Number(typeof raw === 'object' ? raw?.minute : raw);
  return Number.isFinite(value) && value >= 0 ? Math.floor(value) : null;
}

function deriveParticipation(lineups, events, status) {
  const type = String(lineups?.lineup_type || lineups?.type || '').toLowerCase();
  const confirmed = ['live', 'confirmed', 'official'].includes(type);
  const result = new Map();
  if (!confirmed) return result;

  for (const side of ['home', 'away']) {
    for (const entry of lineupPlayers(lineups, side)) {
      const id = playerId(entry);
      if (id) result.set(id, { side, started: true, minutes: null, appeared: true });
    }
  }

  if (!['ft', 'finished'].includes(String(status || '').toLowerCase())) return result;

  const substitutions = new Map();
  for (const event of Array.isArray(events) ? events : []) {
    const side = event?.team === 'away' ? 'away' : 'home';
    const minute = eventMinute(event);
    if (minute === null) continue;
    const incoming = playerId(event.player_in);
    const outgoing = playerId(event.player_out);
    const eventType = String(event.event_type || '').toLowerCase();
    const dismissed = ['red_card', 'yellow_red_card'].includes(eventType) ? playerId(event.player) : null;
    if (incoming) substitutions.set(incoming, { side, in: minute });
    if (outgoing) substitutions.set(outgoing, { side, out: minute });
    if (dismissed) substitutions.set(dismissed, { side, out: minute });
  }

  for (const [id, player] of result) {
    const sub = substitutions.get(id);
    if (sub?.out !== undefined) player.minutes = Math.max(0, sub.out);
    else player.minutes = 90;
  }
  for (const [id, sub] of substitutions) {
    if (sub.in !== undefined && !result.has(id)) {
      result.set(id, { side: sub.side, started: false, appeared: true, minutes: Math.max(0, 90 - sub.in) });
    }
  }
  return result;
}

module.exports = { deriveParticipation, lineupPlayers, playerId };
