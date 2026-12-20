const express = require('express');
const { z } = require('zod');
const prisma = require('../config/prisma');
const env = require('../config/env');
const { authenticate } = require('../middleware/auth');
const { AppError } = require('../middleware/errorHandler');
const {
  DEFAULT_SCORING_RULES,
  validateSquad,
  validateFormation,
  calculateTeamGameweekPoints,
  calculateTransferCost,
} = require('../services/scoringEngine');

const router = express.Router();

const createTeamSchema = z.object({
  name: z.string().min(2).max(50),
  favoriteClubId: z.string().uuid().optional(),
  playerIds: z.array(z.string().uuid()).length(15),
  captainId: z.string().uuid(),
  viceCaptainId: z.string().uuid(),
  formation: z.string().default('3-4-3'),
});

const lineupSchema = z.object({
  startingPlayerIds: z.array(z.string().uuid()).length(11),
  benchOrderIds: z.array(z.string().uuid()).length(4),
  captainId: z.string().uuid(),
  viceCaptainId: z.string().uuid(),
});

const confirmTransfersSchema = z.object({
  transfers: z
    .array(
      z.object({
        playerOutId: z.string().uuid(),
        playerInId: z.string().uuid(),
      })
    )
    .min(1)
    .max(15),
});

const activateChipSchema = z.object({
  chipCode: z.enum(['WILDCARD', 'FREE_HIT', 'TRIPLE_CAPTAIN', 'BENCH_BOOST']),
});

async function getCurrentGameweek() {
  return (
    (await prisma.gameweek.findFirst({ where: { isCurrent: true } })) ||
    (await prisma.gameweek.findFirst({ orderBy: { number: 'desc' } }))
  );
}

// Get authenticated user's fantasy team
router.get('/team', authenticate, async (req, res, next) => {
  try {
    const team = await prisma.fantasyTeam.findUnique({
      where: { userId: req.user.id },
      include: {
        captain: { include: { club: true } },
        viceCaptain: { include: { club: true } },
        players: {
          include: {
            player: {
              include: {
                club: true,
                statistics: true,
              },
            },
          },
          orderBy: [{ isStarting: 'desc' }, { benchOrder: 'asc' }],
        },
        gameweekScores: {
          include: { gameweek: true },
          orderBy: { gameweek: { number: 'desc' } },
          take: 5,
        },
      },
    });

    if (!team) {
      return res.json({ success: true, data: null });
    }

    const currentGw = await getCurrentGameweek();
    let gwPointsMap = {};
    if (currentGw) {
      const pts = await prisma.gameweekPlayerPoints.findMany({
        where: {
          gameweekId: currentGw.id,
          playerId: { in: team.players.map((s) => s.playerId) },
        },
      });
      gwPointsMap = Object.fromEntries(pts.map((p) => [p.playerId, p]));
    }

    const enrichedPlayers = team.players.map((slot) => ({
      ...slot,
      currentGwPoints: gwPointsMap[slot.playerId] || null,
    }));

    const activeChip = currentGw
      ? await prisma.userChip.findFirst({
          where: { userId: req.user.id, gameweekId: currentGw.id, isUsed: true },
          include: { chip: true },
        })
      : null;

    res.json({
      success: true,
      data: {
        ...team,
        players: enrichedPlayers,
        currentGameweek: currentGw,
        activeChip: activeChip?.chip || null,
      },
    });
  } catch (err) {
    next(err);
  }
});

// Create & confirm initial 15-player fantasy squad (Onboarding)
router.post('/team', authenticate, async (req, res, next) => {
  try {
    const data = createTeamSchema.parse(req.body);
    if (data.captainId === data.viceCaptainId) {
      throw new AppError('Captain and Vice-Captain must be different players.', 400, 'SAME_CAPTAIN');
    }

    const players = await prisma.player.findMany({
      where: { id: { in: data.playerIds }, isActive: true },
    });

    const validation = validateSquad(players, {
      budget: env.fantasy.initialBudget,
      maxPerClub: env.fantasy.maxPlayersPerClub,
      squadSize: env.fantasy.squadSize,
    });

    if (!validation.valid) {
      throw new AppError('Invalid squad selection.', 400, 'INVALID_SQUAD', validation.errors);
    }

    if (!data.playerIds.includes(data.captainId) || !data.playerIds.includes(data.viceCaptainId)) {
      throw new AppError('Captain and Vice-Captain must be in your squad.', 400, 'CAPTAIN_NOT_IN_SQUAD');
    }

    // Auto-assign initial starting XI matching 3-4-3 (or available)
    const byPos = {
      GK: players.filter((p) => p.position === 'GK'),
      DEF: players.filter((p) => p.position === 'DEF'),
      MID: players.filter((p) => p.position === 'MID'),
      FWD: players.filter((p) => p.position === 'FWD'),
    };
    const [dCount, mCount, fCount] = data.formation.split('-').map((n) => parseInt(n, 10));
    const starters = [
      ...byPos.GK.slice(0, 1),
      ...byPos.DEF.slice(0, dCount || 3),
      ...byPos.MID.slice(0, mCount || 4),
      ...byPos.FWD.slice(0, fCount || 3),
    ];
    const starterIds = new Set(starters.map((p) => p.id));
    const bench = players.filter((p) => !starterIds.has(p.id));

    const existing = await prisma.fantasyTeam.findUnique({ where: { userId: req.user.id } });
    if (existing) {
      await prisma.fantasyTeamPlayer.deleteMany({ where: { fantasyTeamId: existing.id } });
    }

    const team = await prisma.$transaction(async (tx) => {
      if (data.favoriteClubId) {
        await tx.userProfile.update({
          where: { userId: req.user.id },
          data: { favoriteClubId: data.favoriteClubId },
        });
      }

      const savedTeam = await tx.fantasyTeam.upsert({
        where: { userId: req.user.id },
        create: {
          userId: req.user.id,
          name: data.name,
          formation: data.formation,
          squadValue: validation.totalCost,
          bank: validation.remainingBudget,
          freeTransfers: 2,
          captainId: data.captainId,
          viceCaptainId: data.viceCaptainId,
          isConfirmed: true,
        },
        update: {
          name: data.name,
          formation: data.formation,
          squadValue: validation.totalCost,
          bank: validation.remainingBudget,
          captainId: data.captainId,
          viceCaptainId: data.viceCaptainId,
          isConfirmed: true,
        },
      });

      await tx.fantasyTeamPlayer.createMany({
        data: [
          ...starters.map((p) => ({
            fantasyTeamId: savedTeam.id,
            playerId: p.id,
            isStarting: true,
            benchOrder: null,
            purchasePrice: p.price,
          })),
          ...bench.map((p, idx) => ({
            fantasyTeamId: savedTeam.id,
            playerId: p.id,
            isStarting: false,
            benchOrder: idx + 1,
            purchasePrice: p.price,
          })),
        ],
      });

      return savedTeam;
    });

    res.status(201).json({ success: true, data: team });
  } catch (err) {
    next(err);
  }
});

// Update Starting XI, bench order, formation, captain & vice-captain
router.put('/team/lineup', authenticate, async (req, res, next) => {
  try {
    const data = lineupSchema.parse(req.body);
    if (data.captainId === data.viceCaptainId) {
      throw new AppError('Captain and Vice-Captain must be different.', 400, 'SAME_CAPTAIN');
    }

    const team = await prisma.fantasyTeam.findUnique({
      where: { userId: req.user.id },
      include: { players: { include: { player: true } } },
    });
    if (!team) throw new AppError('Fantasy team not found.', 404, 'TEAM_NOT_FOUND');

    const squadIds = new Set(team.players.map((s) => s.playerId));
    const allSubmitted = [...data.startingPlayerIds, ...data.benchOrderIds];
    if (new Set(allSubmitted).size !== 15 || allSubmitted.some((id) => !squadIds.has(id))) {
      throw new AppError('Submitted lineup must match your 15 squad players.', 400, 'INVALID_LINEUP');
    }

    const startingPlayers = team.players
      .filter((s) => data.startingPlayerIds.includes(s.playerId))
      .map((s) => s.player);

    const formCheck = validateFormation(startingPlayers);
    if (!formCheck.valid) {
      throw new AppError(formCheck.error, 400, 'INVALID_FORMATION');
    }

    if (!data.startingPlayerIds.includes(data.captainId) || !data.startingPlayerIds.includes(data.viceCaptainId)) {
      throw new AppError('Captain and Vice-Captain must be in the Starting XI.', 400, 'CAPTAIN_ON_BENCH');
    }

    await prisma.$transaction(async (tx) => {
      await tx.fantasyTeam.update({
        where: { id: team.id },
        data: {
          formation: formCheck.formation,
          captainId: data.captainId,
          viceCaptainId: data.viceCaptainId,
        },
      });

      for (const playerId of data.startingPlayerIds) {
        await tx.fantasyTeamPlayer.update({
          where: { fantasyTeamId_playerId: { fantasyTeamId: team.id, playerId } },
          data: { isStarting: true, benchOrder: null },
        });
      }

      for (let i = 0; i < data.benchOrderIds.length; i++) {
        await tx.fantasyTeamPlayer.update({
          where: { fantasyTeamId_playerId: { fantasyTeamId: team.id, playerId: data.benchOrderIds[i] } },
          data: { isStarting: false, benchOrder: i + 1 },
        });
      }
    });

    res.json({ success: true, data: { formation: formCheck.formation, saved: true } });
  } catch (err) {
    next(err);
  }
});

// Auto-Pick a valid 15-player squad respecting budget & max 3 per club
router.post('/team/auto-pick', authenticate, async (req, res, next) => {
  try {
    const allPlayers = await prisma.player.findMany({
      where: { isActive: true },
      include: { club: true },
      orderBy: [{ totalPoints: 'desc' }, { price: 'asc' }],
    });

    const limits = { GK: 2, DEF: 5, MID: 5, FWD: 3 };
    const picked = [];
    const posCount = { GK: 0, DEF: 0, MID: 0, FWD: 0 };
    const clubCount = {};
    let budgetLeft = env.fantasy.initialBudget;

    // Pick balanced squad: reserve minimum EGP 4.5M per remaining slot
    for (const pos of ['GK', 'DEF', 'MID', 'FWD']) {
      const candidates = allPlayers.filter((p) => p.position === pos);
      for (const p of candidates) {
        if (posCount[pos] >= limits[pos]) break;
        if ((clubCount[p.clubId] || 0) >= env.fantasy.maxPlayersPerClub) continue;
        const remainingSlots = 15 - picked.length - 1;
        if (budgetLeft - p.price < remainingSlots * 4.5) continue;

        picked.push(p);
        posCount[pos]++;
        clubCount[p.clubId] = (clubCount[p.clubId] || 0) + 1;
        budgetLeft = Math.round((budgetLeft - p.price) * 10) / 10;
      }
    }

    // Fallback with cheapest players if needed
    if (picked.length < 15) {
      const cheap = [...allPlayers].sort((a, b) => a.price - b.price);
      for (const pos of ['GK', 'DEF', 'MID', 'FWD']) {
        for (const p of cheap.filter((x) => x.position === pos)) {
          if (posCount[pos] >= limits[pos]) break;
          if (picked.some((x) => x.id === p.id)) continue;
          if ((clubCount[p.clubId] || 0) >= env.fantasy.maxPlayersPerClub) continue;
          if (budgetLeft - p.price < 0) continue;
          picked.push(p);
          posCount[pos]++;
          clubCount[p.clubId] = (clubCount[p.clubId] || 0) + 1;
          budgetLeft = Math.round((budgetLeft - p.price) * 10) / 10;
        }
      }
    }

    res.json({
      success: true,
      data: {
        players: picked,
        remainingBudget: budgetLeft,
        totalCost: Math.round((env.fantasy.initialBudget - budgetLeft) * 10) / 10,
      },
    });
  } catch (err) {
    next(err);
  }
});

// Confirm player transfers
router.post('/transfers', authenticate, async (req, res, next) => {
  try {
    const data = confirmTransfersSchema.parse(req.body);
    const { validateTransferRequest, assertTransferWindowOpen, runWithSerializableRetry } = require('../services/transferGuards');
    validateTransferRequest(data.transfers);

    // All mutable state is read after acquiring a per-team row lock. Serializable
    // isolation plus bounded retries protects against concurrent transfer requests.
    const result = await runWithSerializableRetry(() =>
      prisma.$transaction(async (tx) => {
        const lockedTeams = await tx.$queryRaw`SELECT id FROM fantasy_teams WHERE user_id = ${req.user.id} FOR UPDATE`;
        if (!lockedTeams.length) {
          throw new AppError('Create a fantasy team first.', 404, 'TEAM_NOT_FOUND');
        }

        const currentGw =
          (await tx.gameweek.findFirst({ where: { isCurrent: true } })) ||
          (await tx.gameweek.findFirst({ orderBy: { number: 'desc' } }));
        assertTransferWindowOpen(currentGw);

        const team = await tx.fantasyTeam.findUnique({
          where: { userId: req.user.id },
          include: { players: { include: { player: true } } },
        });
        if (!team) throw new AppError('Create a fantasy team first.', 404, 'TEAM_NOT_FOUND');

        const activeChip = await tx.userChip.findFirst({
          where: { userId: req.user.id, gameweekId: currentGw.id, isUsed: true },
          include: { chip: true },
        });
        const isWildcard = activeChip?.chip?.code === 'WILDCARD';
        const isFreeHit = activeChip?.chip?.code === 'FREE_HIT';

        const squadMap = new Map(team.players.map((slot) => [slot.playerId, slot]));
        const currentSquadIds = new Set(squadMap.keys());
        const incomingIds = data.transfers.map((transfer) => transfer.playerInId);
        if (incomingIds.some((id) => currentSquadIds.has(id))) {
          throw new AppError('Incoming player is already in your squad.', 400, 'PLAYER_ALREADY_IN_SQUAD');
        }

        const playersIn = await tx.player.findMany({
          where: { id: { in: incomingIds }, isActive: true },
        });
        const inMap = new Map(playersIn.map((player) => [player.id, player]));

        let bank = team.bank;
        const simulatedSquad = team.players.map((slot) => ({
          id: slot.player.id,
          position: slot.player.position,
          clubId: slot.player.clubId,
          price: slot.player.price,
        }));
        const recordsToCreate = [];

        for (const transfer of data.transfers) {
          const outSlot = squadMap.get(transfer.playerOutId);
          if (!outSlot) {
            throw new AppError('Outgoing player is not in your squad.', 400, 'PLAYER_NOT_IN_SQUAD');
          }
          const playerIn = inMap.get(transfer.playerInId);
          if (!playerIn) throw new AppError('Incoming player not found.', 404, 'PLAYER_NOT_FOUND');
          if (outSlot.player.position !== playerIn.position) {
            throw new AppError(
              `Position mismatch: cannot replace ${outSlot.player.position} with ${playerIn.position}.`,
              400,
              'POSITION_MISMATCH'
            );
          }

          const index = simulatedSquad.findIndex((player) => player.id === transfer.playerOutId);
          if (index < 0) {
            throw new AppError('Outgoing player was already used in this transfer request.', 400, 'DUPLICATE_TRANSFER_PLAYER');
          }

          simulatedSquad[index] = {
            id: playerIn.id,
            position: playerIn.position,
            clubId: playerIn.clubId,
            price: playerIn.price,
          };
          bank = Math.round((bank + outSlot.player.price - playerIn.price) * 10) / 10;
          recordsToCreate.push({
            outSlot,
            playerIn,
            priceOut: outSlot.player.price,
            priceIn: playerIn.price,
          });
        }

        if (bank < -0.001) {
          throw new AppError(`Insufficient budget. Short by EGP ${Math.abs(bank).toFixed(1)}M.`, 400, 'INSUFFICIENT_BUDGET');
        }

        const validation = validateSquad(simulatedSquad, {
          budget: 999.0,
          maxPerClub: env.fantasy.maxPlayersPerClub,
          squadSize: env.fantasy.squadSize,
        });
        if (!validation.valid) {
          throw new AppError('Transfer violates squad rules.', 400, 'INVALID_TRANSFER', validation.errors);
        }

        const cost = calculateTransferCost({
          transferCount: data.transfers.length,
          freeTransfers: team.freeTransfers,
          isWildcard,
          isFreeHit,
          hitPerExtra: env.fantasy.extraTransferHit,
        });

        for (let index = 0; index < recordsToCreate.length; index++) {
          const record = recordsToCreate[index];
          const pointCost = isWildcard || isFreeHit
            ? 0
            : index < cost.freeUsed
              ? 0
              : env.fantasy.extraTransferHit;

          await tx.fantasyTeamPlayer.update({
            where: { id: record.outSlot.id },
            data: { playerId: record.playerIn.id, purchasePrice: record.priceIn },
          });

          await tx.transfer.create({
            data: {
              fantasyTeamId: team.id,
              gameweekId: currentGw.id,
              playerOutId: record.outSlot.playerId,
              playerInId: record.playerIn.id,
              priceOut: record.priceOut,
              priceIn: record.priceIn,
              pointCost,
              isWildcard: isWildcard || isFreeHit,
            },
          });

          if (team.captainId === record.outSlot.playerId) {
            await tx.fantasyTeam.update({
              where: { id: team.id },
              data: { captainId: record.playerIn.id },
            });
          }
          if (team.viceCaptainId === record.outSlot.playerId) {
            await tx.fantasyTeam.update({
              where: { id: team.id },
              data: { viceCaptainId: record.playerIn.id },
            });
          }
        }

        await tx.fantasyTeam.update({
          where: { id: team.id },
          data: {
            bank: Math.max(0, bank),
            squadValue: validation.totalCost,
            freeTransfers: cost.remainingFree,
            transfersMade: { increment: data.transfers.length },
            totalHits: { increment: cost.pointCost },
            totalPoints: { increment: cost.pointCost },
          },
        });

        return {
          transfersCompleted: data.transfers.length,
          pointCost: cost.pointCost,
          remainingFree: cost.remainingFree,
          bank: Math.max(0, bank),
          squadValue: validation.totalCost,
        };
      }, { isolationLevel: 'Serializable', timeout: 15000 })
    );

    res.json({ success: true, data: result });
  } catch (err) {
    next(err);
  }
});

// Transfer history
router.get('/transfers/history', authenticate, async (req, res, next) => {
  try {
    const team = await prisma.fantasyTeam.findUnique({ where: { userId: req.user.id } });
    if (!team) return res.json({ success: true, data: { items: [], summary: { freeLeft: 0, totalMade: 0, seasonHits: 0 } } });

    const { filter = 'all' } = req.query;
    const where = { fantasyTeamId: team.id };
    if (filter === 'free') where.pointCost = 0;
    if (filter === 'hits') where.pointCost = { lt: 0 };

    const items = await prisma.transfer.findMany({
      where,
      include: {
        gameweek: true,
        playerOut: { include: { club: true } },
        playerIn: { include: { club: true } },
      },
      orderBy: { createdAt: 'desc' },
    });

    res.json({
      success: true,
      data: {
        items,
        summary: {
          freeLeft: team.freeTransfers,
          totalMade: team.transfersMade,
          seasonHits: team.totalHits,
        },
      },
    });
  } catch (err) {
    next(err);
  }
});

// Live Points Center
router.get('/points', authenticate, async (req, res, next) => {
  try {
    const team = await prisma.fantasyTeam.findUnique({
      where: { userId: req.user.id },
      include: {
        players: {
          include: { player: { include: { club: true } } },
          orderBy: [{ isStarting: 'desc' }, { benchOrder: 'asc' }],
        },
        gameweekScores: {
          include: { gameweek: true },
          orderBy: { gameweek: { number: 'asc' } },
          take: 5,
        },
      },
    });
    if (!team) return res.json({ success: true, data: null });

    const currentGw = await getCurrentGameweek();
    const gwPts = currentGw
      ? await prisma.gameweekPlayerPoints.findMany({
          where: {
            gameweekId: currentGw.id,
            playerId: { in: team.players.map((s) => s.playerId) },
          },
          include: { fixture: { include: { homeClub: true, awayClub: true } } },
        })
      : [];
    const ptsMap = new Map(gwPts.map((p) => [p.playerId, p]));

    const activeChip = currentGw
      ? await prisma.userChip.findFirst({
          where: { userId: req.user.id, gameweekId: currentGw.id, isUsed: true },
          include: { chip: true },
        })
      : null;

    const slotsForCalc = team.players.map((s) => {
      const p = ptsMap.get(s.playerId);
      return {
        playerId: s.playerId,
        position: s.player.position,
        isStarting: s.isStarting,
        benchOrder: s.benchOrder,
        basePoints: p?.totalPoints || 0,
        minutes: p?.minutes || 0,
      };
    });

    const summary = calculateTeamGameweekPoints({
      slots: slotsForCalc,
      captainId: team.captainId,
      viceCaptainId: team.viceCaptainId,
      activeChip: activeChip?.chip?.code || null,
      rules: DEFAULT_SCORING_RULES,
    });

    const breakdown = team.players.map((s) => {
      const gp = ptsMap.get(s.playerId);
      const isCaptain = s.playerId === summary.activeCaptainId;
      const mult = isCaptain ? summary.captainMultiplier : 1;
      return {
        player: s.player,
        isStarting: s.isStarting,
        benchOrder: s.benchOrder,
        isCaptain: s.playerId === team.captainId,
        isViceCaptain: s.playerId === team.viceCaptainId,
        multiplier: mult,
        basePoints: gp?.totalPoints || 0,
        finalPoints: (gp?.totalPoints || 0) * mult,
        minutes: gp?.minutes || 0,
        isProvisional: gp?.isProvisional ?? true,
        stats: gp || null,
        fixture: gp?.fixture || null,
      };
    });

    res.json({
      success: true,
      data: {
        gameweek: currentGw,
        summary: {
          ...summary,
          gwAverage: currentGw?.averageScore || 0,
          totalSeasonPoints: team.totalPoints,
        },
        activeChip: activeChip?.chip || null,
        players: breakdown,
        history: team.gameweekScores,
      },
    });
  } catch (err) {
    next(err);
  }
});

// Chips list & status
router.get('/chips', authenticate, async (req, res, next) => {
  try {
    const chips = await prisma.chip.findMany({ where: { isActive: true } });
    const userChips = await prisma.userChip.findMany({
      where: { userId: req.user.id },
      include: { chip: true, gameweek: true },
    });
    const ucMap = new Map(userChips.map((u) => [u.chipId, u]));

    const data = chips.map((c) => {
      const uc = ucMap.get(c.id);
      return {
        id: c.id,
        code: c.code,
        name: c.name,
        nameAr: c.nameAr,
        description: c.description,
        descAr: c.descAr,
        isUsed: uc?.isUsed || false,
        usedAt: uc?.usedAt || null,
        gameweek: uc?.gameweek || null,
        pointsGained: uc?.pointsGained || null,
      };
    });

    res.json({ success: true, data });
  } catch (err) {
    next(err);
  }
});

// Activate a chip for the current gameweek
router.post('/chips/activate', authenticate, async (req, res, next) => {
  try {
    const { chipCode } = activateChipSchema.parse(req.body);
    const currentGw = await getCurrentGameweek();
    if (!currentGw) throw new AppError('No active gameweek found.', 400, 'NO_GAMEWEEK');

    const chip = await prisma.chip.findUnique({ where: { code: chipCode } });
    if (!chip) throw new AppError('Chip not found.', 404, 'CHIP_NOT_FOUND');

    const alreadyActive = await prisma.userChip.findFirst({
      where: { userId: req.user.id, gameweekId: currentGw.id, isUsed: true },
    });
    if (alreadyActive) {
      throw new AppError('Only one chip can be activated per gameweek.', 400, 'CHIP_ALREADY_ACTIVE');
    }

    const existing = await prisma.userChip.findUnique({
      where: { userId_chipId: { userId: req.user.id, chipId: chip.id } },
    });
    if (existing?.isUsed) {
      throw new AppError(`${chip.name} has already been used this season.`, 400, 'CHIP_EXHAUSTED');
    }

    const updated = await prisma.userChip.upsert({
      where: { userId_chipId: { userId: req.user.id, chipId: chip.id } },
      create: {
        userId: req.user.id,
        chipId: chip.id,
        gameweekId: currentGw.id,
        isUsed: true,
        usedAt: new Date(),
      },
      update: {
        gameweekId: currentGw.id,
        isUsed: true,
        usedAt: new Date(),
      },
      include: { chip: true, gameweek: true },
    });

    res.json({ success: true, data: updated });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
