const express = require('express');
const crypto = require('crypto');
const { z } = require('zod');
const prisma = require('../config/prisma');
const { authenticate } = require('../middleware/auth');
const { AppError } = require('../middleware/errorHandler');

const router = express.Router();

const createLeagueSchema = z.object({
  name: z.string().min(2).max(60),
  type: z.enum(['PRIVATE', 'H2H']).default('PRIVATE'),
  description: z.string().max(200).optional(),
});

const joinLeagueSchema = z.object({
  code: z.string().min(4).max(20),
});

function generateInviteCode() {
  const token = crypto.randomBytes(3).toString('hex').toUpperCase();
  return `EFL-${token}`;
}

router.get('/', authenticate, async (req, res, next) => {
  try {
    const { type } = req.query;
    const where = {};
    if (type && ['PRIVATE', 'GLOBAL', 'H2H'].includes(type)) {
      where.type = type;
    }

    const leagues = await prisma.fantasyLeague.findMany({
      where: {
        ...where,
        OR: [
          { type: 'GLOBAL' },
          { members: { some: { userId: req.user.id } } },
        ],
      },
      include: {
        _count: { select: { members: true } },
        members: {
          include: {
            user: {
              select: {
                id: true,
                profile: { select: { fullName: true } },
                fantasyTeam: { select: { id: true, name: true, totalPoints: true, overallRank: true } },
              },
            },
          },
          orderBy: { user: { fantasyTeam: { totalPoints: 'desc' } } },
          take: 10,
        },
      },
      orderBy: { createdAt: 'desc' },
    });

    res.json({ success: true, data: leagues });
  } catch (err) {
    next(err);
  }
});

router.post('/', authenticate, async (req, res, next) => {
  try {
    const data = createLeagueSchema.parse(req.body);
    const code = generateInviteCode();

    const league = await prisma.fantasyLeague.create({
      data: {
        name: data.name,
        type: data.type,
        description: data.description || null,
        code,
        adminId: req.user.id,
        members: {
          create: { userId: req.user.id, rank: 1 },
        },
      },
      include: { _count: { select: { members: true } } },
    });

    res.status(201).json({ success: true, data: league });
  } catch (err) {
    next(err);
  }
});

router.post('/join', authenticate, async (req, res, next) => {
  try {
    const { code } = joinLeagueSchema.parse(req.body);
    const league = await prisma.fantasyLeague.findUnique({
      where: { code: code.trim().toUpperCase() },
    });
    if (!league) throw new AppError('League code not found.', 404, 'LEAGUE_NOT_FOUND');

    const existing = await prisma.leagueMember.findUnique({
      where: { leagueId_userId: { leagueId: league.id, userId: req.user.id } },
    });
    if (existing) throw new AppError('You are already a member of this league.', 409, 'ALREADY_MEMBER');

    await prisma.leagueMember.create({
      data: { leagueId: league.id, userId: req.user.id },
    });

    res.json({ success: true, data: league });
  } catch (err) {
    next(err);
  }
});

router.get('/:id', authenticate, async (req, res, next) => {
  try {
    const league = await prisma.fantasyLeague.findUnique({
      where: { id: req.params.id },
      include: {
        admin: { select: { id: true, profile: { select: { fullName: true } } } },
        _count: { select: { members: true } },
        members: {
          include: {
            user: {
              select: {
                id: true,
                profile: { select: { fullName: true } },
                fantasyTeam: {
                  select: {
                    id: true,
                    name: true,
                    totalPoints: true,
                    gameweekScores: {
                      orderBy: { gameweek: { number: 'desc' } },
                      take: 1,
                    },
                  },
                },
              },
            },
          },
        },
      },
    });
    if (!league) throw new AppError('League not found.', 404, 'LEAGUE_NOT_FOUND');

    const sortedMembers = league.members
      .map((m) => ({
        userId: m.userId,
        managerName: m.user.profile?.fullName || 'Manager',
        teamName: m.user.fantasyTeam?.name || 'No Team',
        totalPoints: m.user.fantasyTeam?.totalPoints || 0,
        lastGwPoints: m.user.fantasyTeam?.gameweekScores?.[0]?.netPoints || 0,
        lastRank: m.lastRank,
        isAdmin: m.userId === league.adminId,
        isYou: m.userId === req.user.id,
      }))
      .sort((a, b) => b.totalPoints - a.totalPoints)
      .map((m, i) => ({ ...m, rank: i + 1 }));

    res.json({
      success: true,
      data: {
        ...league,
        members: sortedMembers,
        isCurrentUserAdmin: league.adminId === req.user.id,
      },
    });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
