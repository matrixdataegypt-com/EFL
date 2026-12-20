/**
 * SoccerDataAPI (https://api.soccerdataapi.com) Integration Service
 * Egyptian Premier League: League ID 227, Season 2026-2027
 * Reads auth token strictly from backend/.env (APISPORTS_API_KEY).
 * Requires `Accept-Encoding: gzip` per SoccerDataAPI docs.
 */

const axios = require('axios');
const env = require('../config/env');
const prisma = require('../config/prisma');
const { AppError } = require('../middleware/errorHandler');
const { syncPointsFromFixtures } = require('./pointsSync');

const CLUB_COLOR_MAP = {
  'Al Ahly': '#C62828',
  Zamalek: '#FFFFFF',
  Pyramids: '#1565C0',
  'Al Masry': '#007B4F',
  'Al Ittihad': '#1E3A5F',
  Ismaily: '#D6A63C',
  'Ceramica Cleopatra': '#6A1B9A',
  'Modern Sport': '#00838F',
  ENPPI: '#0277BD',
  Smouha: '#0288D1',
  ZED: '#2E7D32',
  'Wadi Degla': '#F9A825',
  Pharco: '#EF6C00',
  'Al Mokawloon': '#FBC02D',
  'Tala\'ea El Gaish': '#AD1457',
  'National Bank': '#00695C',
  'Ghazl El Mahalla': '#1B5E20',
  'El Gouna': '#283593',
  'Haras El Hodood': '#37474F',
  'Petrojet': '#D84315',
};

function makeShortCode(name) {
  const map = {
    'Al Ahly': 'AHL',
    Zamalek: 'ZAM',
    Pyramids: 'PYR',
    'Al Masry': 'MAS',
    'Al Ittihad': 'ITH',
    Ismaily: 'ISM',
    'Ceramica Cleopatra': 'CER',
    'Modern Sport': 'MOD',
    ENPPI: 'ENP',
    Smouha: 'SMO',
    ZED: 'ZED',
    'Wadi Degla': 'WDG',
    Pharco: 'PHA',
    'National Bank': 'NBE',
    'El Gouna': 'GOU',
    'Petrojet': 'PET',
  };
  if (map[name]) return map[name];
  const clean = String(name || 'EFL')
    .replace(/^Al\s+/i, '')
    .replace(/[^A-Za-z]/g, '')
    .toUpperCase();
  return clean.slice(0, 3) || 'EFL';
}

function parseMatchDate(dateStr, timeStr) {
  // dateStr format: "DD/MM/YYYY", timeStr format: "HH:mm"
  const [dd, mm, yyyy] = String(dateStr || '01/01/2026').split('/').map((n) => parseInt(n, 10));
  const [hh, min] = String(timeStr || '16:00').split(':').map((n) => parseInt(n, 10));
  return new Date(Date.UTC(yyyy || 2026, (mm || 1) - 1, dd || 1, hh || 16, min || 0));
}

function mapStatus(raw) {
  const s = String(raw || '').toLowerCase();
  if (s === 'finished' || s === 'ft') return 'FT';
  if (s === 'live' || s === 'inprogress' || s === '1h' || s === '2h') return 'LIVE';
  if (s === 'ht' || s === 'halftime') return 'HT';
  if (s === 'postponed') return 'PST';
  if (s === 'cancelled' || s === 'canceled') return 'CANC';
  return 'NS';
}

function inferPositionFromNameAndRole(stats) {
  // Deterministic balanced inference only when API doesn't return position
  if (stats.goals >= 2) return 'FWD';
  if (stats.goals >= 1 || stats.assists >= 1) return 'MID';
  return null;
}

class SoccerDataApiService {
  get baseUrl() {
    return (env.apiSports.baseUrl || 'https://api.soccerdataapi.com').replace(/\/$/, '');
  }

  get token() {
    return env.apiSports.key || '';
  }

  get leagueId() {
    return env.apiSports.leagueId || 227;
  }

  get isConfigured() {
    return Boolean(this.token && this.token !== 'YOUR_NEW_API_KEY' && this.token !== 'YOUR_API_KEY');
  }

  async request(endpoint, params = {}) {
    if (!this.isConfigured) {
      throw new AppError('SoccerDataAPI token is missing in backend/.env.', 503, 'API_KEY_MISSING');
    }
    const res = await axios.get(`${this.baseUrl}${endpoint}`, {
      params: { ...params, auth_token: this.token },
      headers: {
        'Content-Type': 'application/json',
        'Accept-Encoding': 'gzip',
      },
      timeout: 25000,
    });
    return res.data;
  }

  async syncAll() {
    const report = {
      source: 'SoccerDataAPI',
      leagueId: this.leagueId,
      clubsSynced: 0,
      gameweeksSynced: 0,
      fixturesSynced: 0,
      playersSynced: 0,
      errors: [],
    };

    // 1. Sync Standings & Clubs
    const standingData = await this.request('/standing/', { league_id: this.leagueId });
    const stageList = standingData?.stage || [];
    const standingsRows = stageList.flatMap((st) => st.standings || []);
    const clubMap = new Map(); // apiTeamId -> Prisma club

    for (const row of standingsRows) {
      if (!row?.team_id || !row?.team_name) continue;
      const apiTeamId = Number(row.team_id);
      const name = String(row.team_name).trim();
      const shortCode = makeShortCode(name);
      const primaryColor = CLUB_COLOR_MAP[name] || '#172B45';

      const club = await prisma.club.upsert({
        where: { apiTeamId },
        create: {
          apiTeamId,
          name,
          shortCode,
          primaryColor,
          season: 2026,
          rank: row.position ?? null,
          played: row.games_played ?? 0,
          won: row.wins ?? 0,
          drawn: row.draws ?? 0,
          lost: row.losses ?? 0,
          goalsFor: row.goals_for ?? 0,
          goalsAgainst: row.goals_against ?? 0,
          points: row.points ?? 0,
        },
        update: {
          name,
          shortCode,
          rank: row.position ?? null,
          played: row.games_played ?? 0,
          won: row.wins ?? 0,
          drawn: row.draws ?? 0,
          lost: row.losses ?? 0,
          goalsFor: row.goals_for ?? 0,
          goalsAgainst: row.goals_against ?? 0,
          points: row.points ?? 0,
        },
      });
      clubMap.set(apiTeamId, club);
      report.clubsSynced++;
    }

    // 2. Sync Matches / Fixtures & Extract Real Players from Events
    const matchesData = await this.request('/matches/', { league_id: this.leagueId });
    const leaguesArr = Array.isArray(matchesData) ? matchesData : [matchesData];
    const allMatches = [];
    for (const lg of leaguesArr) {
      for (const st of lg?.stage || []) {
        for (const m of st?.matches || []) {
          allMatches.push(m);
        }
      }
    }

    // Sort matches chronologically
    allMatches.sort((a, b) => parseMatchDate(a.date, a.time) - parseMatchDate(b.date, b.time));

    // Group into Gameweeks (~9 matches per GW, matching Egyptian Premier League)
    const teamCount = Math.max(18, clubMap.size);
    const matchesPerGw = Math.max(1, Math.floor(teamCount / 2));

    const gwSet = new Map();
    const playerAgg = new Map(); // apiPlayerId -> { id, name, clubId, goals, assists, yellowCards, redCards, appearances: Set }

    for (let i = 0; i < allMatches.length; i++) {
      const m = allMatches[i];
      if (!m?.id || !m?.teams?.home?.id || !m?.teams?.away?.id) continue;

      const homeApiId = Number(m.teams.home.id);
      const awayApiId = Number(m.teams.away.id);

      // Ensure both clubs exist even if not in standings
      for (const [tid, tname] of [
        [homeApiId, m.teams.home.name],
        [awayApiId, m.teams.away.name],
      ]) {
        if (!clubMap.has(tid) && tname) {
          const name = String(tname).trim();
          const c = await prisma.club.upsert({
            where: { apiTeamId: tid },
            create: {
              apiTeamId: tid,
              name,
              shortCode: makeShortCode(name),
              primaryColor: CLUB_COLOR_MAP[name] || '#172B45',
              season: 2026,
            },
            update: { name },
          });
          clubMap.set(tid, c);
          report.clubsSynced++;
        }
      }

      const homeClub = clubMap.get(homeApiId);
      const awayClub = clubMap.get(awayApiId);
      if (!homeClub || !awayClub) continue;

      const kickoff = parseMatchDate(m.date, m.time);
      const gwNum = Math.floor(i / matchesPerGw) + 1;

      if (!gwSet.has(gwNum)) {
        const deadline = new Date(kickoff.getTime() - 90 * 60 * 1000);
        const gw = await prisma.gameweek.upsert({
          where: { number: gwNum },
          create: {
            number: gwNum,
            name: `Gameweek ${gwNum}`,
            season: 2026,
            deadline,
            status: 'UPCOMING',
            isCurrent: false,
          },
          update: {
            deadline,
          },
        });
        gwSet.set(gwNum, gw);
        report.gameweeksSynced++;
      }

      const gw = gwSet.get(gwNum);
      const status = mapStatus(m.status);
      const homeScore = m.goals?.home_ft_goals >= 0 ? m.goals.home_ft_goals : null;
      const awayScore = m.goals?.away_ft_goals >= 0 ? m.goals.away_ft_goals : null;
      const homeHt = m.goals?.home_ht_goals >= 0 ? m.goals.home_ht_goals : null;
      const awayHt = m.goals?.away_ht_goals >= 0 ? m.goals.away_ht_goals : null;

      await prisma.fixture.upsert({
        where: { apiFixtureId: Number(m.id) },
        create: {
          apiFixtureId: Number(m.id),
          gameweekId: gw.id,
          homeClubId: homeClub.id,
          awayClubId: awayClub.id,
          kickoff,
          status,
          minute: m.minute && m.minute > 0 ? m.minute : null,
          homeScore,
          awayScore,
          homeHtScore: homeHt,
          awayHtScore: awayHt,
          eventsJson: m.events || [],
          lineupsJson: m.lineups || null,
        },
        update: {
          gameweekId: gw.id,
          kickoff,
          status,
          minute: m.minute && m.minute > 0 ? m.minute : null,
          homeScore,
          awayScore,
          homeHtScore: homeHt,
          awayHtScore: awayHt,
          eventsJson: m.events || [],
          lineupsJson: m.lineups || null,
        },
      });
      report.fixturesSynced++;

      // Extract real players from match events
      const lineupEvents = [];
      const lineupType = String(m.lineups?.lineup_type || m.lineups?.type || '').toLowerCase();
      if (['live', 'confirmed', 'official'].includes(lineupType)) {
        for (const side of ['home', 'away']) {
          const sideData = m.lineups?.[side];
          const entries = Array.isArray(sideData) ? sideData : (sideData?.players || sideData?.lineup || sideData?.starting || []);
          for (const entry of entries) {
            const player = entry?.player || entry;
            if (player?.id && player?.name) lineupEvents.push({ team: side, player });
          }
        }
      }
      for (const ev of [...(m.events || []), ...lineupEvents]) {
        const clubObj = ev.team === 'away' ? awayClub : homeClub;
        const recordPlayer = (pl) => {
          if (!pl?.id || !pl?.name) return null;
          const pid = Number(pl.id);
          if (!playerAgg.has(pid)) {
            playerAgg.set(pid, {
              apiPlayerId: pid,
              name: String(pl.name).trim(),
              clubId: clubObj.id,
              goals: 0,
              assists: 0,
              yellowCards: 0,
              redCards: 0,
              matches: new Set(),
            });
          }
          const agg = playerAgg.get(pid);
          agg.clubId = clubObj.id;
          agg.matches.add(m.id);
          return agg;
        };

        const type = String(ev.event_type || '').toLowerCase();
        if (ev.player) {
          const agg = recordPlayer(ev.player);
          if (agg) {
            if (type === 'goal' || type === 'penalty_goal') agg.goals++;
            if (type === 'yellow_card') agg.yellowCards++;
            if (type === 'red_card' || type === 'yellow_red_card') agg.redCards++;
          }
        }
        if (ev.assist_player || ev.assist) {
          const agg = recordPlayer(ev.assist_player || ev.assist);
          if (agg) agg.assists++;
        }
        if (ev.player_in) recordPlayer(ev.player_in);
        if (ev.player_out) recordPlayer(ev.player_out);
      }
    }

    // Mark the current gameweek (latest one with finished/live matches, or next upcoming)
    const now = new Date();
    const gws = [...gwSet.values()].sort((a, b) => a.number - b.number);
    let currentGw = gws.find((g) => g.deadline >= now) || gws[gws.length - 1];
    if (currentGw) {
      await prisma.gameweek.updateMany({ data: { isCurrent: false } });
      await prisma.gameweek.update({ where: { id: currentGw.id }, data: { isCurrent: true } });
    }

    // 3. Upsert Extracted Real Players + Computed Stats/Ratings
    let idx = 0;
    const fallbackPositions = ['GK', 'DEF', 'DEF', 'MID', 'MID', 'FWD'];
    for (const agg of playerAgg.values()) {
      const appearances = agg.matches.size;
      const fantasyPts =
        appearances * 2 +
        agg.goals * 5 +
        agg.assists * 3 -
        agg.yellowCards -
        agg.redCards * 3;
      const inferredPos =
        inferPositionFromNameAndRole(agg) || fallbackPositions[idx % fallbackPositions.length];
      idx++;

      const rating = Math.min(92, Math.max(62, 66 + appearances + agg.goals * 3 + agg.assists * 2));
      const price = Math.round(Math.min(11.5, Math.max(4.5, 4.5 + (rating - 62) * 0.2)) * 2) / 2;
      const form = appearances > 0 ? Math.round((fantasyPts / appearances) * 10) / 10 : 0;

      const existing = await prisma.player.findUnique({ where: { apiPlayerId: agg.apiPlayerId } });
      const player = existing
        ? await prisma.player.update({
            where: { id: existing.id },
            data: {
              clubId: agg.clubId,
              totalPoints: Math.max(0, fantasyPts),
              form: Math.max(0, form),
            },
          })
        : await prisma.player.create({
            data: {
              apiPlayerId: agg.apiPlayerId,
              clubId: agg.clubId,
              name: agg.name,
              displayName: agg.name.split(' ').slice(-1)[0],
              position: inferredPos,
              rating,
              price,
              startPrice: price,
              totalPoints: Math.max(0, fantasyPts),
              form: Math.max(0, form),
            },
          });

      await prisma.playerStatistics.upsert({
        where: { playerId: player.id },
        create: {
          playerId: player.id,
          season: 2026,
          appearances,
          minutes: 0,
          goals: agg.goals,
          assists: agg.assists,
          yellowCards: agg.yellowCards,
          redCards: agg.redCards,
        },
        update: {
          appearances,
          minutes: 0,
          goals: agg.goals,
          assists: agg.assists,
          yellowCards: agg.yellowCards,
          redCards: agg.redCards,
        },
      });
      report.playersSynced++;
    }

    // 4. Populate GameweekPlayerPoints, Gameweek statuses, and Team scores using official ScoringEngine
    const pointsReport = await syncPointsFromFixtures();
    report.pointsSync = pointsReport;

    return report;
  }
}

module.exports = new SoccerDataApiService();
