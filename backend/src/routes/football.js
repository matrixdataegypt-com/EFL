const express = require('express');
const env = require('../config/env');
const prisma = require('../config/prisma');
const apiFootball = require('../services/apiFootball');
const soccerDataApi = require('../services/soccerDataApi');
const { authenticate, optionalAuth, requireAdmin } = require('../middleware/auth');
const { AppError } = require('../middleware/errorHandler');
const { calculatePlayerPoints } = require('../services/scoringEngine');

const router = express.Router();

// Clubs & Standings
router.get('/clubs', async (req, res, next) => {
  try {
    const clubs = await prisma.club.findMany({
      orderBy: [{ rank: 'asc' }, { name: 'asc' }],
    });
    res.json({ success: true, data: clubs });
  } catch (err) {
    next(err);
  }
});

router.get('/standings', async (req, res, next) => {
  try {
    const standings = await prisma.club.findMany({
      orderBy: [{ rank: 'asc' }, { points: 'desc' }, { name: 'asc' }],
    });
    res.json({ success: true, data: standings });
  } catch (err) {
    next(err);
  }
});

// Players with search, filter, sort, pagination
router.get('/players', async (req, res, next) => {
  try {
    const {
      search,
      position,
      clubId,
      sort = 'totalPoints',
      order = 'desc',
      page = '1',
      limit = '30',
    } = req.query;

    const pageNum = Math.max(1, parseInt(page, 10) || 1);
    const limitNum = Math.min(100, Math.max(1, parseInt(limit, 10) || 30));
    const skip = (pageNum - 1) * limitNum;

    const where = { isActive: true };
    if (position && ['GK', 'DEF', 'MID', 'FWD'].includes(position)) {
      where.position = position;
    }
    if (clubId) {
      where.clubId = String(clubId);
    }
    if (search && String(search).trim().length > 0) {
      const q = String(search).trim();
      where.OR = [
        { name: { contains: q } },
        { displayName: { contains: q } },
        { club: { name: { contains: q } } },
        { club: { shortCode: { contains: q } } },
      ];
    }

    const sortMap = {
      totalPoints: 'totalPoints',
      price: 'price',
      form: 'form',
      ownership: 'ownershipPct',
      name: 'name',
    };
    const sortField = sortMap[sort] || 'totalPoints';
    const sortDir = order === 'asc' ? 'asc' : 'desc';

    const [players, total] = await Promise.all([
      prisma.player.findMany({
        where,
        include: { club: true, statistics: true },
        orderBy: { [sortField]: sortDir },
        skip,
        take: limitNum,
      }),
      prisma.player.count({ where }),
    ]);

    res.json({
      success: true,
      data: {
        items: players,
        pagination: {
          page: pageNum,
          limit: limitNum,
          total,
          totalPages: Math.ceil(total / limitNum),
        },
      },
    });
  } catch (err) {
    next(err);
  }
});

// Compare two players head-to-head
router.get('/players/compare', async (req, res, next) => {
  try {
    const { playerA, playerB } = req.query;
    if (!playerA || !playerB) {
      throw new AppError('playerA and playerB query parameters are required.', 400, 'MISSING_PARAMS');
    }

    const [a, b] = await Promise.all([
      prisma.player.findUnique({
        where: { id: String(playerA) },
        include: {
          club: true,
          statistics: true,
          gwPoints: {
            include: { gameweek: true },
            orderBy: { gameweek: { number: 'desc' } },
            take: 5,
          },
        },
      }),
      prisma.player.findUnique({
        where: { id: String(playerB) },
        include: {
          club: true,
          statistics: true,
          gwPoints: {
            include: { gameweek: true },
            orderBy: { gameweek: { number: 'desc' } },
            take: 5,
          },
        },
      }),
    ]);

    if (!a || !b) {
      throw new AppError('One or both players not found.', 404, 'PLAYER_NOT_FOUND');
    }

    const getUpcoming = async (clubId) =>
      prisma.fixture.findMany({
        where: {
          status: 'NS',
          OR: [{ homeClubId: clubId }, { awayClubId: clubId }],
        },
        include: { homeClub: true, awayClub: true, gameweek: true },
        orderBy: { kickoff: 'asc' },
        take: 3,
      });

    const [fixturesA, fixturesB] = await Promise.all([getUpcoming(a.clubId), getUpcoming(b.clubId)]);

    res.json({
      success: true,
      data: {
        playerA: { ...a, upcomingFixtures: fixturesA },
        playerB: { ...b, upcomingFixtures: fixturesB },
      },
    });
  } catch (err) {
    next(err);
  }
});

// Top Scorers from API-Football V3 (must be before /players/:id)
router.get('/players/topscorers', async (req, res, next) => {
  try {
    const { data, cached } = await apiFootball.fetchTopScorers();
    res.json({
      success: true,
      cached,
      data: data?.response || [],
    });
  } catch (err) {
    next(err);
  }
});

// Single Player Profile
router.get('/players/:id', async (req, res, next) => {
  try {
    const player = await prisma.player.findUnique({
      where: { id: req.params.id },
      include: {
        club: true,
        statistics: true,
        gwPoints: {
          include: { gameweek: true },
          orderBy: { gameweek: { number: 'asc' } },
        },
      },
    });
    if (!player) throw new AppError('Player not found.', 404, 'PLAYER_NOT_FOUND');

    const upcomingFixtures = await prisma.fixture.findMany({
      where: {
        status: 'NS',
        OR: [{ homeClubId: player.clubId }, { awayClubId: player.clubId }],
      },
      include: { homeClub: true, awayClub: true, gameweek: true },
      orderBy: { kickoff: 'asc' },
      take: 3,
    });

    res.json({ success: true, data: { ...player, upcomingFixtures } });
  } catch (err) {
    next(err);
  }
});

// Gameweeks
router.get('/gameweeks', async (req, res, next) => {
  try {
    const gameweeks = await prisma.gameweek.findMany({
      orderBy: { number: 'asc' },
      include: { _count: { select: { fixtures: true } } },
    });
    res.json({ success: true, data: gameweeks });
  } catch (err) {
    next(err);
  }
});

router.get('/gameweeks/current', async (req, res, next) => {
  try {
    let gw = await prisma.gameweek.findFirst({
      where: { isCurrent: true },
      include: {
        fixtures: {
          include: { homeClub: true, awayClub: true },
          orderBy: { kickoff: 'asc' },
        },
      },
    });
    if (!gw) {
      gw = await prisma.gameweek.findFirst({
        orderBy: { number: 'desc' },
        include: {
          fixtures: {
            include: { homeClub: true, awayClub: true },
            orderBy: { kickoff: 'asc' },
          },
        },
      });
    }
    res.json({ success: true, data: gw });
  } catch (err) {
    next(err);
  }
});

// Fixtures & Match Details
router.get('/fixtures', async (req, res, next) => {
  try {
    const { gameweekId, status } = req.query;
    const where = {};
    if (gameweekId) where.gameweekId = String(gameweekId);
    if (status) where.status = String(status);

    const fixtures = await prisma.fixture.findMany({
      where,
      include: { homeClub: true, awayClub: true, gameweek: true },
      orderBy: { kickoff: 'asc' },
    });
    res.json({ success: true, data: fixtures });
  } catch (err) {
    next(err);
  }
});

router.get('/fixtures/:id', optionalAuth, async (req, res, next) => {
  try {
    const fixture = await prisma.fixture.findUnique({
      where: { id: req.params.id },
      include: {
        homeClub: true,
        awayClub: true,
        gameweek: true,
        playerPoints: {
          include: { player: { include: { club: true } } },
          orderBy: { totalPoints: 'desc' },
        },
      },
    });
    if (!fixture) throw new AppError('Fixture not found.', 404, 'FIXTURE_NOT_FOUND');

    // Identify logged-in user's fantasy squad IDs to highlight "My Players"
    let mySquadPlayerIds = [];
    if (req.user?.id) {
      const team = await prisma.fantasyTeam.findUnique({
        where: { userId: req.user.id },
        select: { players: { select: { playerId: true } } },
      });
      if (team) mySquadPlayerIds = team.players.map((p) => p.playerId);
    }

    // If GameweekPlayerPoints has no rows yet for this fixture, derive real points
    // from the fixture's actual eventsJson using the official EFL scoringEngine.
    let computedPlayerPoints = fixture.playerPoints;
    if (
      computedPlayerPoints.length === 0 &&
      Array.isArray(fixture.eventsJson) &&
      fixture.eventsJson.length > 0
    ) {
      const eventPlayers = new Map();
      const touch = (pl, side) => {
        if (!pl?.id || !pl?.name) return null;
        const apiId = Number(pl.id);
        if (!eventPlayers.has(apiId)) {
          eventPlayers.set(apiId, {
            apiPlayerId: apiId,
            name: String(pl.name).trim(),
            side,
            goals: 0,
            assists: 0,
            yellowCards: 0,
            redCards: 0,
            ownGoals: 0,
          });
        }
        return eventPlayers.get(apiId);
      };

      for (const ev of fixture.eventsJson) {
        const side = ev.team === 'away' ? 'away' : 'home';
        const type = String(ev.event_type || '').toLowerCase();
        if (ev.player) {
          const rec = touch(ev.player, side);
          if (rec) {
            if (type === 'goal' || type === 'penalty_goal') rec.goals++;
            if (type === 'yellow_card') rec.yellowCards++;
            if (type === 'red_card' || type === 'yellow_red_card') rec.redCards++;
            if (type === 'own_goal') rec.ownGoals++;
          }
        }
        if (ev.assist_player || ev.assist) {
          const rec = touch(ev.assist_player || ev.assist, side);
          if (rec) rec.assists++;
        }
        if (ev.player_in) touch(ev.player_in, side);
        if (ev.player_out) touch(ev.player_out, side);
      }

      const apiIds = [...eventPlayers.keys()];
      const dbPlayers = await prisma.player.findMany({
        where: { apiPlayerId: { in: apiIds } },
        include: { club: true },
      });
      const dbMap = new Map(dbPlayers.map((p) => [p.apiPlayerId, p]));

      const isSoccerData = (env.apiSports.baseUrl || '').includes('soccerdataapi.com');
      const homeClean = fixture.status === 'FT' && fixture.awayScore === 0;
      const awayClean = fixture.status === 'FT' && fixture.homeScore === 0;

      computedPlayerPoints = [...eventPlayers.values()]
        .map((rec) => {
          const dbP = dbMap.get(rec.apiPlayerId);
          const pos = dbP?.position || 'MID';
          const club = dbP?.club || (rec.side === 'away' ? fixture.awayClub : fixture.homeClub);
          const cleanSheet = rec.side === 'away' ? awayClean : homeClean;
          const statsInput = {
            minutes: 0, // Provider events endpoint does not return exact minutes played
            goals: rec.goals,
            assists: rec.assists,
            cleanSheet: false,
            yellowCards: rec.yellowCards,
            redCards: rec.redCards,
            ownGoals: rec.ownGoals,
          };
          const scored = calculatePlayerPoints(pos, statsInput);
          return {
            id: dbP?.id || `ev-${rec.apiPlayerId}`,
            playerId: dbP?.id || `ev-${rec.apiPlayerId}`,
            minutes: null,
            goals: rec.goals,
            assists: rec.assists,
            cleanSheet,
            saves: null,
            yellowCards: rec.yellowCards,
            redCards: rec.redCards,
            ownGoals: rec.ownGoals,
            bonusPoints: null,
            totalPoints: scored.totalPoints,
            isProvisional: fixture.status !== 'FT',
            breakdownJson: scored.breakdown,
            source: isSoccerData ? 'soccerdata_events' : 'scoring_engine',
            player: dbP || {
              id: `ev-${rec.apiPlayerId}`,
              name: rec.name,
              position: pos,
              photoUrl: null,
              club,
            },
          };
        })
        .sort((a, b) => b.totalPoints - a.totalPoints);
    }

    const isSoccerData = (env.apiSports.baseUrl || '').includes('soccerdataapi.com');
    res.json({
      success: true,
      data: {
        ...fixture,
        playerPoints: computedPlayerPoints,
        mySquadPlayerIds,
        dataSource: isSoccerData ? 'SoccerDataAPI' : 'API-Football V3',
        lastUpdated: fixture.updatedAt,
      },
    });
  } catch (err) {
    next(err);
  }
});

// API-Football integration status, coverage, topscorers, squads & admin sync
router.get('/league/coverage', async (req, res, next) => {
  try {
    const coverage = await apiFootball.verifyLeagueCoverage();
    res.json({ success: true, data: coverage });
  } catch (err) {
    next(err);
  }
});

router.get('/clubs/:apiTeamId/squad', async (req, res, next) => {
  try {
    const teamId = parseInt(req.params.apiTeamId, 10);
    if (Number.isNaN(teamId)) {
      throw new AppError('Invalid team ID.', 400, 'INVALID_TEAM_ID');
    }
    const { data, cached } = await apiFootball.fetchSquadByTeam(teamId);
    res.json({
      success: true,
      cached,
      data: data?.response?.[0] || null,
    });
  } catch (err) {
    next(err);
  }
});

router.get('/sync/status', async (req, res) => {
  const isSoccerData = (env.apiSports.baseUrl || '').includes('soccerdataapi.com');
  res.json({
    success: true,
    data: {
      apiConfigured: isSoccerData ? soccerDataApi.isConfigured : apiFootball.isConfigured,
      leagueId: env.apiSports.leagueId,
      season: process.env.SEASON || env.apiSports.season,
      baseUrl: env.apiSports.baseUrl,
      source: isSoccerData ? 'SoccerDataAPI' : 'API-Football V3',
    },
  });
});

router.post('/sync/trigger', authenticate, requireAdmin, async (req, res, next) => {
  try {
    const isSoccerData = (env.apiSports.baseUrl || '').includes('soccerdataapi.com');
    if (isSoccerData) {
      const report = await soccerDataApi.syncAll();
      return res.json({ success: true, data: report });
    }
    const coverage = await apiFootball.verifyLeagueCoverage();
    const teams = await apiFootball.syncTeams();
    const standings = await apiFootball.syncStandings();
    const fixtures = await apiFootball.syncFixtures();
    const players = await apiFootball.syncPlayers({ maxPages: 3 });

    res.json({
      success: true,
      data: { coverage, teams, standings, fixtures, players },
    });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
