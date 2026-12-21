const express = require('express');
const prisma = require('../config/prisma');

const router = express.Router();
const MAX_LIMIT = 100;
const ranks = [
  { level: 1, name: 'Rookie', nameAr: 'مبتدئ', minXp: 0 },
  { level: 2, name: 'Contender', nameAr: 'منافس', minXp: 250 },
  { level: 3, name: 'Rising Star', nameAr: 'نجم صاعد', minXp: 700 },
  { level: 4, name: 'Playmaker', nameAr: 'صانع ألعاب', minXp: 1500 },
  { level: 5, name: 'Tactician', nameAr: 'تكتيكي', minXp: 2800 },
  { level: 6, name: 'Elite', nameAr: 'نخبة', minXp: 4500 },
  { level: 7, name: 'Master', nameAr: 'خبير', minXp: 7000 },
  { level: 8, name: 'Legend', nameAr: 'أسطورة', minXp: 10500 },
  { level: 9, name: 'EFL Unreal', nameAr: 'أسطورة EFL', minXp: 15000 },
];
const limitFrom = (value) => Math.min(MAX_LIMIT, Math.max(1, Number.parseInt(value, 10) || 50));
const rankFor = (xp) => [...ranks].reverse().find((rank) => xp >= rank.minXp) || ranks[0];

const publicManagerSelect = {
  username: true,
  profile: {
    select: {
      fullName: true,
      avatarUrl: true,
      favoriteClub: {
        select: { name: true, nameAr: true, shortCode: true, logoUrl: true },
      },
    },
  },
};

router.get('/fantasy', async (req, res, next) => {
  try {
    const gameweekNumber = req.query.gameweek ? Number.parseInt(req.query.gameweek, 10) : null;
    if (req.query.gameweek && (!Number.isInteger(gameweekNumber) || gameweekNumber < 1)) {
      return res.status(400).json({ success: false, error: { code: 'INVALID_GAMEWEEK', message: 'gameweek must be a positive integer.' } });
    }
    const gameweek = gameweekNumber
      ? await prisma.gameweek.findFirst({ where: { number: gameweekNumber }, select: { id: true, number: true, name: true, status: true } })
      : null;
    if (gameweekNumber && !gameweek) {
      return res.status(404).json({ success: false, error: { code: 'GAMEWEEK_NOT_FOUND', message: 'Gameweek not found.' } });
    }

    const publicTeamWhere = {
      isConfirmed: true,
      user: {
        isSuspended: false,
        profile: { is: { publicVisibility: true } },
      },
    };

    let rows;
    if (gameweek) {
      const scores = await prisma.fantasyTeamGameweekScore.findMany({
        where: { gameweekId: gameweek.id, fantasyTeam: publicTeamWhere },
        orderBy: [{ netPoints: 'desc' }, { id: 'asc' }],
        take: limitFrom(req.query.limit),
        select: {
          netPoints: true,
          rawPoints: true,
          fantasyTeam: {
            select: {
              name: true,
              user: { select: publicManagerSelect },
            },
          },
        },
      });
      rows = scores.map((score, index) => ({
        rank: index + 1,
        teamName: score.fantasyTeam.name,
        manager: score.fantasyTeam.user.profile?.fullName || score.fantasyTeam.user.username || 'EFL Manager',
        username: score.fantasyTeam.user.username,
        avatarUrl: score.fantasyTeam.user.profile?.avatarUrl || null,
        favoriteClub: score.fantasyTeam.user.profile?.favoriteClub || null,
        points: score.netPoints,
        rawPoints: score.rawPoints,
      }));
    } else {
      const teams = await prisma.fantasyTeam.findMany({
        where: publicTeamWhere,
        select: {
          name: true,
          totalPoints: true,
          user: { select: publicManagerSelect },
        },
        orderBy: [{ totalPoints: 'desc' }, { id: 'asc' }],
        take: limitFrom(req.query.limit),
      });
      rows = teams.map((team, index) => ({
        rank: index + 1,
        teamName: team.name,
        manager: team.user.profile?.fullName || team.user.username || 'EFL Manager',
        username: team.user.username,
        avatarUrl: team.user.profile?.avatarUrl || null,
        favoriteClub: team.user.profile?.favoriteClub || null,
        points: team.totalPoints,
      }));
    }
    res.json({ success: true, data: { scope: gameweek ? 'GAMEWEEK' : 'OVERALL', gameweek, items: rows } });
  } catch (error) {
    next(error);
  }
});

router.get('/clubs', async (_req, res, next) => {
  try {
    const clubs = await prisma.club.findMany({
      orderBy: [{ rank: 'asc' }, { points: 'desc' }, { goalsFor: 'desc' }],
      select: {
        id: true, name: true, nameAr: true, shortCode: true, logoUrl: true,
        rank: true, played: true, won: true, drawn: true, lost: true,
        goalsFor: true, goalsAgainst: true, points: true, season: true,
      },
    });
    res.json({ success: true, data: clubs });
  } catch (error) {
    next(error);
  }
});

router.get('/fixtures', async (req, res, next) => {
  try {
    const page = Math.max(1, Number.parseInt(req.query.page, 10) || 1);
    const limit = limitFrom(req.query.limit);
    const where = {};
    if (req.query.status && ['NS', 'LIVE', 'HT', 'FT', 'PST', 'CANC', 'SUSP'].includes(String(req.query.status))) {
      where.status = String(req.query.status);
    }
    if (req.query.gameweek) {
      const number = Number.parseInt(req.query.gameweek, 10);
      if (!Number.isInteger(number) || number < 1) {
        return res.status(400).json({ success: false, error: { code: 'INVALID_GAMEWEEK', message: 'gameweek must be a positive integer.' } });
      }
      const gw = await prisma.gameweek.findFirst({ where: { number }, select: { id: true } });
      if (!gw) {
        return res.status(404).json({ success: false, error: { code: 'GAMEWEEK_NOT_FOUND', message: 'Gameweek not found.' } });
      }
      where.gameweekId = gw.id;
    }
    const [items, total] = await Promise.all([
      prisma.fixture.findMany({
        where,
        orderBy: { kickoff: 'asc' },
        skip: (page - 1) * limit,
        take: limit,
        select: {
          id: true, kickoff: true, status: true, minute: true,
          homeScore: true, awayScore: true, venue: true,
          gameweek: { select: { number: true, name: true } },
          homeClub: { select: { name: true, nameAr: true, shortCode: true, logoUrl: true } },
          awayClub: { select: { name: true, nameAr: true, shortCode: true, logoUrl: true } },
        },
      }),
      prisma.fixture.count({ where }),
    ]);
    res.json({ success: true, data: { items, pagination: { page, limit, total, totalPages: Math.ceil(total / limit) } } });
  } catch (error) {
    next(error);
  }
});

router.get('/arena', async (req, res, next) => {
  try {
    const seasonNumber = Number.parseInt(req.query.season, 10) || 2026;
    const xpField = req.query.scope === 'lifetime' ? 'lifetimeXp' : 'seasonXp';
    const profiles = await prisma.userXpProfile.findMany({
      where: xpField === 'seasonXp' ? { seasonNumber } : {},
      orderBy: [{ [xpField]: 'desc' }, { updatedAt: 'asc' }],
      take: MAX_LIMIT,
      select: {
        userId: true, lifetimeXp: true, seasonXp: true, currentLevel: true,
        currentStreak: true, totalH2hWins: true, totalH2hDraws: true, totalH2hLosses: true,
      },
    });
    const users = await prisma.user.findMany({
      where: {
        id: { in: profiles.map((profile) => profile.userId) },
        isSuspended: false,
        profile: { is: { publicVisibility: true } },
      },
      select: {
        id: true,
        username: true,
        profile: { select: { fullName: true, avatarUrl: true } },
      },
    });
    const userMap = new Map(users.map((user) => [user.id, user]));
    const visibleProfiles = profiles.filter((profile) => userMap.has(profile.userId)).slice(0, limitFrom(req.query.limit));
    const items = visibleProfiles.map((profile, index) => {
      const xp = profile[xpField];
      const user = userMap.get(profile.userId);
      return {
        rank: index + 1,
        manager: user.profile?.fullName || user.username || 'EFL Player',
        username: user.username,
        avatarUrl: user.profile?.avatarUrl || null,
        xp,
        lifetimeXp: profile.lifetimeXp,
        seasonXp: profile.seasonXp,
        currentLevel: profile.currentLevel,
        rankInfo: rankFor(xp),
        currentStreak: profile.currentStreak,
        wins: profile.totalH2hWins,
        draws: profile.totalH2hDraws,
        losses: profile.totalH2hLosses,
      };
    });
    res.json({ success: true, data: { scope: xpField === 'lifetimeXp' ? 'LIFETIME' : 'SEASON', season: seasonNumber, items } });
  } catch (error) {
    next(error);
  }
});

router.get('/gameweeks', async (_req, res, next) => {
  try {
    const items = await prisma.gameweek.findMany({
      orderBy: { number: 'asc' },
      select: { number: true, name: true, status: true, isCurrent: true },
    });
    res.json({ success: true, data: items });
  } catch (error) {
    next(error);
  }
});

module.exports = router;
