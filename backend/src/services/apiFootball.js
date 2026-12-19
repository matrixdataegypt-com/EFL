/**
 * API-Football (API-Sports) V3 Integration Service
 * Egyptian Premier League: League ID 233, Season 2026
 * API key is strictly kept on the backend (process.env.APISPORTS_API_KEY).
 */

const axios = require('axios');
const env = require('../config/env');
const prisma = require('../config/prisma');
const { AppError } = require('../middleware/errorHandler');

const POSITION_MAP = {
  Goalkeeper: 'GK',
  Defender: 'DEF',
  Midfielder: 'MID',
  Attacker: 'FWD',
};

const FIXTURE_STATUS_MAP = {
  TBD: 'NS',
  NS: 'NS',
  '1H': 'LIVE',
  HT: 'HT',
  '2H': 'LIVE',
  ET: 'LIVE',
  BT: 'HT',
  P: 'LIVE',
  LIVE: 'LIVE',
  FT: 'FT',
  AET: 'FT',
  PEN: 'FT',
  PST: 'PST',
  CANC: 'CANC',
  ABD: 'SUSP',
  AWD: 'FT',
  WO: 'FT',
  SUSP: 'SUSP',
  INT: 'SUSP',
};

class ApiFootballService {
  constructor() {
    this.client = axios.create({
      baseURL: env.apiSports.baseUrl,
      timeout: 15000,
    });
    this.lastRequestAt = 0;
    this.minIntervalMs = 250; // gentle throttle to respect rate limits
  }

  get isConfigured() {
    return Boolean(env.apiSports.key && env.apiSports.key !== 'YOUR_API_KEY');
  }

  async _throttle() {
    const now = Date.now();
    const wait = this.minIntervalMs - (now - this.lastRequestAt);
    if (wait > 0) {
      await new Promise((r) => setTimeout(r, wait));
    }
    this.lastRequestAt = Date.now();
  }

  async _getCached(key) {
    try {
      const entry = await prisma.apiCache.findUnique({ where: { key } });
      if (entry && entry.expiresAt > new Date()) {
        return entry.payload;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  async _setCache(key, payload, ttlSeconds = env.apiSports.cacheTtlSeconds) {
    try {
      const expiresAt = new Date(Date.now() + ttlSeconds * 1000);
      await prisma.apiCache.upsert({
        where: { key },
        create: { key, payload, expiresAt },
        update: { payload, expiresAt },
      });
    } catch (_) {
      // Cache write errors should not break requests
    }
  }

  async request(endpoint, params = {}, { useCache = true, ttlSeconds } = {}) {
    if (!this.isConfigured) {
      throw new AppError(
        'API-Football key is not configured. Set APISPORTS_API_KEY in backend/.env.',
        503,
        'API_KEY_MISSING'
      );
    }

    const sortedParams = Object.keys(params)
      .sort()
      .map((k) => `${k}=${params[k]}`)
      .join('&');
    const cacheKey = `${endpoint}?${sortedParams}`;

    if (useCache) {
      const cached = await this._getCached(cacheKey);
      if (cached) {
        return { data: cached, cached: true };
      }
    }

    await this._throttle();

    try {
      const response = await this.client.get(endpoint, {
        params,
        headers: { 'x-apisports-key': env.apiSports.key },
      });

      const body = response.data;
      if (body?.errors && Object.keys(body.errors).length > 0) {
        const msg = typeof body.errors === 'object'
          ? Object.values(body.errors).join('; ')
          : String(body.errors);
        const isRateLimit = msg.toLowerCase().includes('limit');
        throw new AppError(
          `API-Football error: ${msg}`,
          isRateLimit ? 429 : 502,
          isRateLimit ? 'API_RATE_LIMIT' : 'API_UPSTREAM_ERROR'
        );
      }

      if (useCache) {
        await this._setCache(cacheKey, body, ttlSeconds);
      }

      return { data: body, cached: false };
    } catch (err) {
      if (err instanceof AppError) throw err;
      if (err.response?.status === 429) {
        throw new AppError('API-Football rate limit exceeded. Try again later.', 429, 'API_RATE_LIMIT');
      }
      throw new AppError(
        `Failed to reach API-Football: ${err.message}`,
        502,
        'API_NETWORK_ERROR'
      );
    }
  }

  async verifyLeagueCoverage(leagueId = env.apiSports.leagueId, season = env.apiSports.season) {
    const { data } = await this.request('/leagues', { id: leagueId, season });
    const leagueInfo = data?.response?.[0];
    if (!leagueInfo) {
      return {
        verified: false,
        leagueId,
        season,
        message: `League ${leagueId} for season ${season} was not returned by API-Football.`,
      };
    }
    if (leagueInfo.league?.id === 8636 || leagueInfo.league?.id !== 233) {
      return {
        verified: false,
        leagueId: leagueInfo.league?.id,
        season,
        message: `Expected API-Football V3 League ID 233 (Egyptian Premier League), received ${leagueInfo.league?.id}. Never use V2 ID 8636.`,
      };
    }
    const seasonInfo = leagueInfo.seasons?.find((s) => s.year === season) || null;
    if (!seasonInfo) {
      return {
        verified: false,
        leagueId: leagueInfo.league?.id,
        season,
        message: `Season ${season} was not found for league ${leagueId}.`,
      };
    }
    return {
      verified: true,
      leagueId: leagueInfo.league?.id,
      name: leagueInfo.league?.name,
      country: leagueInfo.country?.name,
      season: seasonInfo.year,
      start: seasonInfo.start,
      end: seasonInfo.end,
      current: Boolean(seasonInfo.current),
      coverage: seasonInfo.coverage || {},
    };
  }

  async fetchTeams(leagueId = env.apiSports.leagueId, season = env.apiSports.season) {
    return this.request('/teams', { league: leagueId, season });
  }

  async fetchStandings(leagueId = env.apiSports.leagueId, season = env.apiSports.season) {
    return this.request('/standings', { league: leagueId, season });
  }

  async fetchFixtures(leagueId = env.apiSports.leagueId, season = env.apiSports.season) {
    return this.request('/fixtures', { league: leagueId, season }, { ttlSeconds: 300 });
  }

  async fetchPlayersPage(leagueId = env.apiSports.leagueId, season = env.apiSports.season, page = 1) {
    return this.request('/players', { league: leagueId, season, page });
  }

  async fetchTopScorers(leagueId = env.apiSports.leagueId, season = env.apiSports.season) {
    return this.request('/players/topscorers', { league: leagueId, season });
  }

  async fetchSquadByTeam(teamId) {
    return this.request('/players/squads', { team: teamId });
  }

  /**
   * Sync Teams + Venues from API-Football into PostgreSQL.
   */
  async syncTeams(leagueId = env.apiSports.leagueId, season = env.apiSports.season) {
    const { data } = await this.fetchTeams(leagueId, season);
    const teams = data?.response || [];
    let synced = 0;
    const missing = { logos: 0, venues: 0 };

    for (const item of teams) {
      const t = item.team;
      const v = item.venue;
      if (!t?.id) continue;

      if (!t.logo) missing.logos++;
      if (!v?.name) missing.venues++;

      const shortCode = (t.code || t.name.replace(/[^A-Za-z]/g, '').slice(0, 3)).toUpperCase();
      await prisma.club.upsert({
        where: { apiTeamId: t.id },
        create: {
          apiTeamId: t.id,
          name: t.name,
          shortCode,
          logoUrl: t.logo || null,
          venue: v?.name || null,
          founded: t.founded || null,
          season,
        },
        update: {
          name: t.name,
          shortCode,
          logoUrl: t.logo || null,
          venue: v?.name || null,
          season,
        },
      });
      synced++;
    }

    return { synced, total: teams.length, missing };
  }

  /**
   * Sync Standings snapshot into Club rows.
   */
  async syncStandings(leagueId = env.apiSports.leagueId, season = env.apiSports.season) {
    const { data } = await this.fetchStandings(leagueId, season);
    const table = data?.response?.[0]?.league?.standings?.[0] || [];
    let updated = 0;

    for (const row of table) {
      if (!row.team?.id) continue;
      await prisma.club.updateMany({
        where: { apiTeamId: row.team.id },
        data: {
          rank: row.rank,
          played: row.all?.played || 0,
          won: row.all?.win || 0,
          drawn: row.all?.draw || 0,
          lost: row.all?.lose || 0,
          goalsFor: row.all?.goals?.for || 0,
          goalsAgainst: row.all?.goals?.against || 0,
          points: row.points || 0,
        },
      });
      updated++;
    }

    return { updated, total: table.length };
  }

  /**
   * Sync paginated Players & Statistics into PostgreSQL.
   * Tracks failed pages and missing data without inventing missing fields.
   */
  async syncPlayers({
    leagueId = env.apiSports.leagueId,
    season = env.apiSports.season,
    maxPages = 50,
  } = {}) {
    let page = 1;
    let totalPages = 1;
    let synced = 0;
    const failedPages = [];
    const missing = { photos: 0, statistics: 0, positions: 0 };

    while (page <= totalPages && page <= maxPages) {
      let data;
      try {
        const res = await this.fetchPlayersPage(leagueId, season, page);
        data = res.data;
      } catch (err) {
        failedPages.push({ endpoint: '/players', page, error: err.message });
        page++;
        continue;
      }

      totalPages = data?.paging?.total || 1;
      const items = data?.response || [];

      for (const item of items) {
        const p = item.player;
        const stat = item.statistics?.[0];
        if (!p?.id || !stat?.team?.id) continue;

        const club = await prisma.club.findUnique({
          where: { apiTeamId: stat.team.id },
        });
        if (!club) continue;

        if (!p.photo) missing.photos++;
        if (!stat.games?.position) missing.positions++;
        if (!item.statistics || item.statistics.length === 0) missing.statistics++;

        const position = POSITION_MAP[stat.games?.position] || 'MID';
        const goals = stat.goals?.total || 0;
        const assists = stat.goals?.assists || 0;
        const minutes = stat.games?.minutes || 0;
        const basePrice = estimatePlayerPrice(position, goals, assists, minutes);

        const player = await prisma.player.upsert({
          where: { apiPlayerId: p.id },
          create: {
            apiPlayerId: p.id,
            clubId: club.id,
            name: p.name,
            displayName: p.lastname || p.name,
            position,
            photoUrl: p.photo || null,
            nationality: p.nationality || null,
            age: p.age || null,
            price: basePrice,
            startPrice: basePrice,
            status: p.injured ? 'INJURED' : 'FIT',
            chanceOfPlaying: p.injured ? 0 : 100,
          },
          update: {
            clubId: club.id,
            name: p.name,
            displayName: p.lastname || p.name,
            position,
            photoUrl: p.photo || null,
            nationality: p.nationality || null,
            age: p.age || null,
            status: p.injured ? 'INJURED' : 'FIT',
            chanceOfPlaying: p.injured ? 0 : 100,
          },
        });

        await prisma.playerStatistics.upsert({
          where: { playerId: player.id },
          create: {
            playerId: player.id,
            season,
            appearances: stat.games?.appearences || 0,
            minutes,
            goals,
            assists,
            goalsConceded: stat.goals?.conceded || 0,
            saves: stat.goals?.saves || 0,
            penaltiesSaved: stat.penalty?.saved || 0,
            penaltiesMissed: stat.penalty?.missed || 0,
            yellowCards: stat.cards?.yellow || 0,
            redCards: stat.cards?.red || 0,
          },
          update: {
            season,
            appearances: stat.games?.appearences || 0,
            minutes,
            goals,
            assists,
            goalsConceded: stat.goals?.conceded || 0,
            saves: stat.goals?.saves || 0,
            penaltiesSaved: stat.penalty?.saved || 0,
            penaltiesMissed: stat.penalty?.missed || 0,
            yellowCards: stat.cards?.yellow || 0,
            redCards: stat.cards?.red || 0,
          },
        });
        synced++;
      }
      page++;
    }

    return { synced, pagesFetched: page - 1, totalPages, failedPages, missing };
  }

  /**
   * Sync Team Squads (/players/squads?team=TEAM_ID) for all stored clubs.
   * Updates shirt numbers, photos, and adds squad members without inventing missing stats.
   */
  async syncSquads({ season = env.apiSports.season } = {}) {
    const clubs = await prisma.club.findMany({ where: { season } });
    let squadsFetched = 0;
    let playersUpserted = 0;
    const failedRequests = [];
    const missing = { shirtNumbers: 0, photos: 0 };

    for (const club of clubs) {
      try {
        const { data } = await this.fetchSquadByTeam(club.apiTeamId);
        const squad = data?.response?.[0]?.players || [];
        squadsFetched++;

        for (const sp of squad) {
          if (!sp?.id) continue;
          if (sp.number == null) missing.shirtNumbers++;
          if (!sp.photo) missing.photos++;

          const position = POSITION_MAP[sp.position] || 'MID';
          await prisma.player.upsert({
            where: { apiPlayerId: sp.id },
            create: {
              apiPlayerId: sp.id,
              clubId: club.id,
              name: sp.name,
              displayName: sp.name,
              position,
              shirtNumber: sp.number ?? null,
              photoUrl: sp.photo || null,
              age: sp.age ?? null,
              price: estimatePlayerPrice(position, 0, 0, 0),
              startPrice: estimatePlayerPrice(position, 0, 0, 0),
            },
            update: {
              clubId: club.id,
              shirtNumber: sp.number ?? undefined,
              photoUrl: sp.photo || undefined,
              age: sp.age ?? undefined,
            },
          });
          playersUpserted++;
        }
      } catch (err) {
        failedRequests.push({
          endpoint: '/players/squads',
          teamId: club.apiTeamId,
          club: club.name,
          error: err.message,
        });
      }
    }

    return { squadsFetched, totalClubs: clubs.length, playersUpserted, failedRequests, missing };
  }

  /**
   * Sync Fixtures into Gameweeks & Fixtures tables.
   */
  async syncFixtures(leagueId = env.apiSports.leagueId, season = env.apiSports.season) {
    const { data } = await this.fetchFixtures(leagueId, season);
    const items = data?.response || [];
    let synced = 0;

    for (const item of items) {
      const f = item.fixture;
      const roundStr = item.league?.round || 'Regular Season - 1';
      const match = roundStr.match(/(\d+)/);
      const gwNumber = match ? parseInt(match[1], 10) : 1;

      const homeClub = await prisma.club.findUnique({ where: { apiTeamId: item.teams?.home?.id } });
      const awayClub = await prisma.club.findUnique({ where: { apiTeamId: item.teams?.away?.id } });
      if (!homeClub || !awayClub || !f?.id) continue;

      const kickoff = new Date(f.date);
      const deadline = new Date(kickoff.getTime() - 90 * 60 * 1000);

      const gw = await prisma.gameweek.upsert({
        where: { number: gwNumber },
        create: {
          number: gwNumber,
          name: `Gameweek ${gwNumber}`,
          season,
          deadline,
        },
        update: {},
      });

      const status = FIXTURE_STATUS_MAP[f.status?.short] || 'NS';

      await prisma.fixture.upsert({
        where: { apiFixtureId: f.id },
        create: {
          apiFixtureId: f.id,
          gameweekId: gw.id,
          homeClubId: homeClub.id,
          awayClubId: awayClub.id,
          kickoff,
          venue: f.venue?.name || homeClub.venue || null,
          status,
          minute: f.status?.elapsed || null,
          homeScore: item.goals?.home,
          awayScore: item.goals?.away,
          homeHtScore: item.score?.halftime?.home,
          awayHtScore: item.score?.halftime?.away,
        },
        update: {
          status,
          minute: f.status?.elapsed || null,
          homeScore: item.goals?.home,
          awayScore: item.goals?.away,
          homeHtScore: item.score?.halftime?.home,
          awayHtScore: item.score?.halftime?.away,
        },
      });
      synced++;
    }

    return { synced, total: items.length };
  }
}

function estimatePlayerPrice(position, goals, assists, minutes) {
  const base = { GK: 4.5, DEF: 4.5, MID: 5.5, FWD: 6.0 }[position] || 5.0;
  const outputBonus = Math.min(4.0, (goals * 0.25 + assists * 0.15));
  const minutesBonus = minutes >= 900 ? 0.5 : 0;
  return Math.round((base + outputBonus + minutesBonus) * 2) / 2;
}

module.exports = new ApiFootballService();
