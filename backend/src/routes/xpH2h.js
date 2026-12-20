const express = require('express');
const { z } = require('zod');
const prisma = require('../config/prisma');
const { authenticate, requireAdmin } = require('../middleware/auth');
const { AppError } = require('../middleware/errorHandler');
const {
  getConfigAndLevels,
  getUserXpSummary,
  createH2hMatch,
  officializeH2hMatch,
  reverseH2hMatch,
  adminAdjustXp,
  startNewSeason,
} = require('../services/xpH2hService');

const router = express.Router();

// ─── USER XP & LEVEL ──────────────────────────────────────────

router.get('/me', authenticate, async (req, res, next) => {
  try {
    const summary = await getUserXpSummary(req.user.id);
    res.json({ success: true, data: summary });
  } catch (err) {
    next(err);
  }
});

router.get('/users/:userId', authenticate, async (req, res, next) => {
  try {
    const summary = await getUserXpSummary(req.params.userId);
    const user = await prisma.user.findUnique({
      where: { id: req.params.userId },
      select: {
        id: true,
        profile: { select: { fullName: true, avatarUrl: true, favoriteClub: true } },
        regionalMembership: {
          include: {
            country: { select: { name: true, nameAr: true } },
            governorate: { select: { id: true, name: true, nameAr: true } },
            area: { select: { id: true, name: true, nameAr: true } },
          },
        },
        fantasyTeam: {
          select: {
            id: true,
            name: true,
            formation: true,
            totalPoints: true,
            overallRank: true,
            captainId: true,
            viceCaptainId: true,
            players: {
              include: {
                player: { include: { club: true } },
              },
              orderBy: [{ isStarting: 'desc' }, { benchOrder: 'asc' }],
            },
          },
        },
      },
    });
    if (!user) throw new AppError('User not found.', 404, 'USER_NOT_FOUND');

    const myPts = user.fantasyTeam?.totalPoints ?? 0;
    const globalRank =
      user.fantasyTeam?.overallRank ??
      (await prisma.fantasyTeam.count({ where: { totalPoints: { gt: myPts } } })) + 1;

    let governorateRank = null;
    let areaRank = null;
    if (user.regionalMembership) {
      const govPeers = await prisma.regionalMembership.findMany({
        where: { governorateId: user.regionalMembership.governorateId },
        select: { userId: true },
      });
      governorateRank =
        (await prisma.fantasyTeam.count({
          where: {
            userId: { in: govPeers.map((p) => p.userId) },
            totalPoints: { gt: myPts },
          },
        })) + 1;

      const areaPeers = await prisma.regionalMembership.findMany({
        where: { areaId: user.regionalMembership.areaId },
        select: { userId: true },
      });
      areaRank =
        (await prisma.fantasyTeam.count({
          where: {
            userId: { in: areaPeers.map((p) => p.userId) },
            totalPoints: { gt: myPts },
          },
        })) + 1;
    }

    res.json({
      success: true,
      data: {
        user,
        profile: summary.profile,
        levelInfo: summary.levelInfo,
        achievements: summary.achievements,
        ranks: {
          globalRank,
          governorateRank,
          governorate: user.regionalMembership?.governorate || null,
          areaRank,
          area: user.regionalMembership?.area || null,
        },
      },
    });
  } catch (err) {
    next(err);
  }
});

// ─── HEAD-TO-HEAD (H2H) ───────────────────────────────────────

router.get('/h2h/matches', authenticate, async (req, res, next) => {
  try {
    const { season } = await getConfigAndLevels();
    const matches = await prisma.h2hMatch.findMany({
      where: {
        seasonId: season.id,
        OR: [{ playerAId: req.user.id }, { playerBId: req.user.id }],
      },
      orderBy: { createdAt: 'desc' },
      take: 40,
    });

    const userIds = new Set();
    const gwIds = new Set();
    for (const m of matches) {
      userIds.add(m.playerAId);
      userIds.add(m.playerBId);
      gwIds.add(m.gameweekId);
    }

    const [users, gws] = await Promise.all([
      prisma.user.findMany({
        where: { id: { in: [...userIds] } },
        select: {
          id: true,
          profile: { select: { fullName: true } },
          fantasyTeam: { select: { name: true } },
        },
      }),
      prisma.gameweek.findMany({
        where: { id: { in: [...gwIds] } },
        select: { id: true, number: true, name: true },
      }),
    ]);

    const userMap = new Map(users.map((u) => [u.id, u]));
    const gwMap = new Map(gws.map((g) => [g.id, g]));

    const enriched = matches.map((m) => ({
      ...m,
      gameweek: gwMap.get(m.gameweekId) || null,
      playerA: userMap.get(m.playerAId) || null,
      playerB: userMap.get(m.playerBId) || null,
    }));

    res.json({ success: true, data: { season, matches: enriched } });
  } catch (err) {
    next(err);
  }
});

const createMatchSchema = z.object({
  gameweekId: z.string().uuid(),
  opponentId: z.string().uuid(),
});

router.post('/h2h/matches', authenticate, async (req, res, next) => {
  try {
    const data = createMatchSchema.parse(req.body);
    const match = await createH2hMatch({
      gameweekId: data.gameweekId,
      playerAId: req.user.id,
      playerBId: data.opponentId,
    });
    res.status(201).json({ success: true, data: match });
  } catch (err) {
    next(err);
  }
});

router.get('/h2h/standings', authenticate, async (req, res, next) => {
  try {
    const { season } = await getConfigAndLevels();
    const standings = await prisma.h2hStanding.findMany({
      where: { seasonId: season.id },
      orderBy: [{ h2hPoints: 'desc' }, { pointsDiff: 'desc' }, { fantasyPointsFor: 'desc' }],
      take: 100,
    });

    const users = await prisma.user.findMany({
      where: { id: { in: standings.map((s) => s.userId) } },
      select: {
        id: true,
        profile: { select: { fullName: true } },
        fantasyTeam: { select: { name: true } },
      },
    });
    const userMap = new Map(users.map((u) => [u.id, u]));

    const items = standings.map((s, idx) => ({
      ...s,
      rank: s.rank || idx + 1,
      user: userMap.get(s.userId) || null,
      isCurrentUser: s.userId === req.user.id,
    }));

    res.json({ success: true, data: { season, items } });
  } catch (err) {
    next(err);
  }
});

// ─── SEPARATE LEADERBOARDS ────────────────────────────────────

router.get('/leaderboards', authenticate, async (req, res, next) => {
  try {
    const { board = 'global_lifetime' } = req.query;
    const { season } = await getConfigAndLevels();

    if (board === 'h2h') {
      const standings = await prisma.h2hStanding.findMany({
        where: { seasonId: season.id },
        orderBy: [{ h2hPoints: 'desc' }, { pointsDiff: 'desc' }, { fantasyPointsFor: 'desc' }],
        take: 100,
      });
      const users = await prisma.user.findMany({
        where: { id: { in: standings.map((s) => s.userId) } },
        select: { id: true, profile: { select: { fullName: true } }, fantasyTeam: { select: { name: true } } },
      });
      const uMap = new Map(users.map((u) => [u.id, u]));
      return res.json({
        success: true,
        data: {
          board,
          items: standings.map((s, i) => ({
            rank: i + 1,
            userId: s.userId,
            score: s.h2hPoints,
            subtitle: `${s.wins}W-${s.draws}D-${s.losses}L · Diff ${s.pointsDiff >= 0 ? '+' : ''}${s.pointsDiff}`,
            user: uMap.get(s.userId) || null,
            isCurrentUser: s.userId === req.user.id,
          })),
        },
      });
    }

    if (board === 'weekly') {
      const weekAgo = new Date(Date.now() - 7 * 24 * 60 * 60 * 1000);
      const grouped = await prisma.xpTransaction.groupBy({
        by: ['userId'],
        where: { createdAt: { gte: weekAgo } },
        _sum: { amount: true },
        orderBy: { _sum: { amount: 'desc' } },
        take: 100,
      });
      const users = await prisma.user.findMany({
        where: { id: { in: grouped.map((g) => g.userId) } },
        select: { id: true, profile: { select: { fullName: true } }, fantasyTeam: { select: { name: true } } },
      });
      const uMap = new Map(users.map((u) => [u.id, u]));
      return res.json({
        success: true,
        data: {
          board,
          items: grouped.map((g, i) => ({
            rank: i + 1,
            userId: g.userId,
            score: g._sum.amount || 0,
            subtitle: 'Weekly XP',
            user: uMap.get(g.userId) || null,
            isCurrentUser: g.userId === req.user.id,
          })),
        },
      });
    }

    let filterUserIds = null;
    if (board === 'friends') {
      const myLeagues = await prisma.leagueMember.findMany({
        where: { userId: req.user.id },
        select: { leagueId: true },
      });
      const peers = await prisma.leagueMember.findMany({
        where: { leagueId: { in: myLeagues.map((l) => l.leagueId) } },
        select: { userId: true },
      });
      filterUserIds = [...new Set([req.user.id, ...peers.map((p) => p.userId)])];
    } else if (board === 'country') {
      const myReg = await prisma.regionalMembership.findUnique({ where: { userId: req.user.id } });
      if (myReg) {
        const peers = await prisma.regionalMembership.findMany({
          where: { countryId: myReg.countryId },
          select: { userId: true },
        });
        filterUserIds = peers.map((p) => p.userId);
      }
    }

    const orderField = board === 'season' || board === 'ranked' ? 'seasonXp' : 'lifetimeXp';
    const whereClause = board === 'ranked'
      ? { currentLevel: { gte: 9 } }
      : filterUserIds
          ? { userId: { in: filterUserIds } }
          : undefined;
    const profiles = await prisma.userXpProfile.findMany({
      where: whereClause,
      orderBy: [{ [orderField]: 'desc' }, { lifetimeXp: 'desc' }, { totalH2hWins: 'desc' }],
      take: 100,
    });

    const users = await prisma.user.findMany({
      where: { id: { in: profiles.map((p) => p.userId) } },
      select: { id: true, profile: { select: { fullName: true } }, fantasyTeam: { select: { name: true } } },
    });
    const uMap = new Map(users.map((u) => [u.id, u]));

    res.json({
      success: true,
      data: {
        board,
        items: profiles.map((p, i) => ({
          rank: i + 1,
          userId: p.userId,
          score: orderField === 'seasonXp' ? p.seasonXp : p.lifetimeXp,
          level: p.currentLevel,
          subtitle: `Level ${p.currentLevel} · ${p.totalH2hWins}W`,
          user: uMap.get(p.userId) || null,
          isCurrentUser: p.userId === req.user.id,
        })),
      },
    });
  } catch (err) {
    next(err);
  }
});

// ─── ADMIN CONTROLS & AUDIT ───────────────────────────────────

router.get('/admin/config', authenticate, requireAdmin, async (req, res, next) => {
  try {
    const data = await getConfigAndLevels();
    res.json({ success: true, data });
  } catch (err) {
    next(err);
  }
});

router.put('/admin/config', authenticate, requireAdmin, async (req, res, next) => {
  try {
    const { rulesJson } = req.body;
    const updated = await prisma.xpH2hConfig.update({
      where: { id: 'default' },
      data: { rulesJson },
    });
    res.json({ success: true, data: updated });
  } catch (err) {
    next(err);
  }
});

router.put('/admin/levels', authenticate, requireAdmin, async (req, res, next) => {
  try {
    const levels = z
      .array(
        z.object({
          level: z.number().int().min(1).max(9),
          name: z.string().min(2),
          nameAr: z.string().min(2),
          minXp: z.number().int().min(0),
        })
      )
      .parse(req.body.levels);

    for (const l of levels) {
      await prisma.xpLevel.update({
        where: { level: l.level },
        data: { name: l.name, nameAr: l.nameAr, minXp: l.minXp },
      });
    }
    const all = await prisma.xpLevel.findMany({ orderBy: { level: 'asc' } });
    res.json({ success: true, data: all });
  } catch (err) {
    next(err);
  }
});

router.post('/admin/matches/:id/officialize', authenticate, requireAdmin, async (req, res, next) => {
  try {
    const result = await officializeH2hMatch(req.params.id, req.body);
    res.json({ success: true, data: result });
  } catch (err) {
    next(err);
  }
});

router.post('/admin/matches/:id/reverse', authenticate, requireAdmin, async (req, res, next) => {
  try {
    const result = await reverseH2hMatch(req.params.id, req.user.id, req.body.reason);
    res.json({ success: true, data: result });
  } catch (err) {
    next(err);
  }
});

router.post('/admin/adjust', authenticate, requireAdmin, async (req, res, next) => {
  try {
    const schema = z.object({
      userId: z.string().uuid(),
      amount: z.number().int(),
      category: z.enum(['LIFETIME_AND_SEASON', 'LIFETIME_ONLY']).default('LIFETIME_AND_SEASON'),
      reason: z.string().min(3),
    });
    const data = schema.parse(req.body);
    const updated = await adminAdjustXp({ ...data, adminId: req.user.id });
    res.json({ success: true, data: updated });
  } catch (err) {
    next(err);
  }
});

router.post('/admin/seasons/new', authenticate, requireAdmin, async (req, res, next) => {
  try {
    const season = await startNewSeason(Number(req.body.seasonNumber), req.body.name);
    res.json({ success: true, data: season });
  } catch (err) {
    next(err);
  }
});

router.get('/admin/suspicious', authenticate, requireAdmin, async (req, res, next) => {
  try {
    const [suspiciousMatches, recentAdjustments] = await Promise.all([
      prisma.h2hMatch.findMany({ where: { isSuspicious: true }, orderBy: { createdAt: 'desc' }, take: 50 }),
      prisma.xpTransaction.findMany({
        where: { type: { in: ['ADMIN_ADJUSTMENT', 'REVERSAL'] } },
        orderBy: { createdAt: 'desc' },
        take: 50,
      }),
    ]);
    res.json({ success: true, data: { suspiciousMatches, recentAdjustments } });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
