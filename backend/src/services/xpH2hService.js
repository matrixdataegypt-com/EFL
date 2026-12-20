const prisma = require('../config/prisma');
const { AppError } = require('../middleware/errorHandler');
const {
  DEFAULT_XP_LEVELS,
  DEFAULT_XP_H2H_RULES,
  calculateLevelProgress,
  evaluateMatchOutcome,
  sortH2hStandings,
  detectSuspiciousMatchup,
} = require('./xpH2hEngine');

async function ensureDefaults() {
  const levelCount = await prisma.xpLevel.count();
  if (levelCount === 0) {
    for (const lvl of DEFAULT_XP_LEVELS) {
      await prisma.xpLevel.upsert({
        where: { level: lvl.level },
        create: lvl,
        update: {},
      });
    }
  }

  let cfg = await prisma.xpH2hConfig.findUnique({ where: { id: 'default' } });
  if (!cfg) {
    cfg = await prisma.xpH2hConfig.create({
      data: {
        id: 'default',
        rulesJson: DEFAULT_XP_H2H_RULES,
        activeSeasonNumber: 2026,
      },
    });
  }

  let season = await prisma.h2hSeason.findUnique({
    where: { seasonNumber: cfg.activeSeasonNumber },
  });
  if (!season) {
    season = await prisma.h2hSeason.create({
      data: {
        seasonNumber: cfg.activeSeasonNumber,
        name: `EFL H2H Season ${cfg.activeSeasonNumber}/${String(cfg.activeSeasonNumber + 1).slice(-2)}`,
        status: 'ACTIVE',
      },
    });
  }

  return { cfg, season };
}

async function getConfigAndLevels() {
  const { cfg, season } = await ensureDefaults();
  const levels = await prisma.xpLevel.findMany({ orderBy: { level: 'asc' } });
  const rules = cfg.rulesJson || DEFAULT_XP_H2H_RULES;
  return { cfg, season, levels, rules };
}

async function getOrCreateProfile(userId, seasonNumber) {
  let profile = await prisma.userXpProfile.findUnique({ where: { userId } });
  if (!profile) {
    profile = await prisma.userXpProfile.create({
      data: { userId, seasonNumber },
    });
  }
  return profile;
}

async function getUserXpSummary(userId) {
  const { season, levels } = await getConfigAndLevels();
  const profile = await getOrCreateProfile(userId, season.seasonNumber);
  const levelInfo = calculateLevelProgress(profile.lifetimeXp, levels);
  const achievements = await prisma.userAchievement.findMany({
    where: { userId },
    orderBy: { unlockedAt: 'desc' },
  });
  const transactions = await prisma.xpTransaction.findMany({
    where: { userId },
    orderBy: { createdAt: 'desc' },
    take: 30,
  });

  return {
    profile,
    levelInfo,
    levels,
    achievements,
    transactions,
    activeSeason: season,
  };
}

async function createH2hMatch({ gameweekId, playerAId, playerBId }) {
  if (!playerAId || !playerBId || playerAId === playerBId) {
    throw new AppError('Self-matches are not allowed.', 400, 'SELF_MATCH_FORBIDDEN');
  }
  const { season, rules } = await getConfigAndLevels();

  const pairCount = await prisma.h2hMatch.count({
    where: {
      seasonId: season.id,
      OR: [
        { playerAId, playerBId },
        { playerAId: playerBId, playerBId: playerAId },
      ],
    },
  });

  const suspicion = detectSuspiciousMatchup({ matchCountBetweenPair: pairCount + 1, rules });

  const match = await prisma.h2hMatch.create({
    data: {
      seasonId: season.id,
      gameweekId,
      playerAId,
      playerBId,
      status: 'SCHEDULED',
      isSuspicious: suspicion.isSuspicious,
      suspiciousReason: suspicion.reason,
    },
  });

  return match;
}

async function officializeH2hMatch(matchId, { teamAFantasyPoints, teamBFantasyPoints } = {}) {
  const { season, levels, rules } = await getConfigAndLevels();
  const match = await prisma.h2hMatch.findUnique({ where: { id: matchId } });
  if (!match) throw new AppError('H2H match not found.', 404, 'MATCH_NOT_FOUND');
  if (match.xpProcessed || match.status === 'OFFICIAL') {
    throw new AppError('Match already officialized (duplicate XP prevented).', 409, 'ALREADY_OFFICIALIZED');
  }
  if (match.playerAId === match.playerBId) {
    throw new AppError('Self-matches cannot be officialized.', 400, 'SELF_MATCH_FORBIDDEN');
  }

  const ptsA = teamAFantasyPoints !== undefined ? Number(teamAFantasyPoints) : match.teamAFantasyPoints;
  const ptsB = teamBFantasyPoints !== undefined ? Number(teamBFantasyPoints) : match.teamBFantasyPoints;

  const outcome = evaluateMatchOutcome({
    playerAId: match.playerAId,
    playerBId: match.playerBId,
    teamAFantasyPoints: ptsA,
    teamBFantasyPoints: ptsB,
    rules,
  });

  const result = await prisma.$transaction(async (tx) => {
    const updatedMatch = await tx.h2hMatch.update({
      where: { id: match.id },
      data: {
        teamAFantasyPoints: ptsA,
        teamBFantasyPoints: ptsB,
        winnerId: outcome.winnerId,
        isDraw: outcome.isDraw,
        status: 'OFFICIAL',
        xpProcessed: true,
        officializedAt: new Date(),
      },
    });

    const players = [
      {
        userId: match.playerAId,
        oppId: match.playerBId,
        ptsFor: ptsA,
        ptsAgainst: ptsB,
        h2hPts: outcome.h2hPointsA,
        resultXp: outcome.resultXpA,
        bonusXp: match.isSuspicious ? 0 : outcome.bonusXpA,
        isWin: outcome.winnerId === match.playerAId,
        isDraw: outcome.isDraw,
      },
      {
        userId: match.playerBId,
        oppId: match.playerAId,
        ptsFor: ptsB,
        ptsAgainst: ptsA,
        h2hPts: outcome.h2hPointsB,
        resultXp: outcome.resultXpB,
        bonusXp: match.isSuspicious ? 0 : outcome.bonusXpB,
        isWin: outcome.winnerId === match.playerBId,
        isDraw: outcome.isDraw,
      },
    ];

    const xpSummary = {};

    for (const p of players) {
      let profile = await tx.userXpProfile.findUnique({ where: { userId: p.userId } });
      if (!profile) {
        profile = await tx.userXpProfile.create({
          data: { userId: p.userId, seasonNumber: season.seasonNumber },
        });
      }

      const oldLevel = profile.currentLevel;
      let totalGained = 0;

      // 1. Match Result XP
      await tx.xpTransaction.create({
        data: {
          userId: p.userId,
          amount: p.resultXp,
          type: 'MATCH_RESULT',
          category: 'LIFETIME_AND_SEASON',
          seasonNumber: season.seasonNumber,
          referenceType: 'H2H_MATCH',
          referenceId: match.id,
          idempotencyKey: `match:${match.id}:result:${p.userId}`,
          description: p.isDraw ? 'H2H Draw XP' : p.isWin ? 'H2H Win XP' : 'H2H Loss XP',
        },
      });
      totalGained += p.resultXp;

      // 2. Performance Bonus XP (only for winner, if not suspicious)
      if (p.bonusXp > 0) {
        await tx.xpTransaction.create({
          data: {
            userId: p.userId,
            amount: p.bonusXp,
            type: 'PERFORMANCE_BONUS',
            category: 'LIFETIME_AND_SEASON',
            seasonNumber: season.seasonNumber,
            referenceType: 'H2H_MATCH',
            referenceId: match.id,
            idempotencyKey: `match:${match.id}:bonus:${p.userId}`,
            description: `Performance Bonus (+${outcome.diff} pts margin)`,
          },
        });
        totalGained += p.bonusXp;
      }

      // 3. Streak & Achievements
      const nextStreak = p.isWin ? profile.currentStreak + 1 : 0;
      const nextBestStreak = Math.max(profile.bestStreak, nextStreak);
      const achRules = rules.achievements || DEFAULT_XP_H2H_RULES.achievements;

      const unlockIfEligible = async (code, seasonNum = 0) => {
        const def = achRules[code];
        if (!def || def.xp <= 0) return;
        const exists = await tx.userAchievement.findUnique({
          where: { userId_code_seasonNumber: { userId: p.userId, code, seasonNumber: seasonNum } },
        });
        if (exists) return;

        await tx.userAchievement.create({
          data: {
            userId: p.userId,
            code,
            seasonNumber: seasonNum,
            xpAwarded: def.xp,
            matchId: match.id,
          },
        });
        await tx.xpTransaction.create({
          data: {
            userId: p.userId,
            amount: def.xp,
            type: 'ACHIEVEMENT',
            category: 'LIFETIME_AND_SEASON',
            seasonNumber: season.seasonNumber,
            referenceType: 'ACHIEVEMENT',
            referenceId: `${code}:${match.id}`,
            idempotencyKey: `ach:${p.userId}:${code}:${seasonNum}:${match.id}`,
            description: `Achievement Unlocked: ${def.name}`,
          },
        });
        totalGained += def.xp;
      };

      if (p.isWin && !match.isSuspicious) {
        if (profile.totalH2hWins === 0) await unlockIfEligible('FIRST_H2H_WIN', 0);
        if (nextStreak >= 3) await unlockIfEligible('STREAK_3', season.seasonNumber);
        if (nextStreak >= 5) await unlockIfEligible('STREAK_5', season.seasonNumber);
        if (nextStreak >= 10) await unlockIfEligible('STREAK_10', season.seasonNumber);
      }

      const newLifetime = profile.lifetimeXp + totalGained;
      const newSeason = profile.seasonXp + totalGained;
      const levelInfo = calculateLevelProgress(newLifetime, levels);

      await tx.userXpProfile.update({
        where: { userId: p.userId },
        data: {
          lifetimeXp: newLifetime,
          seasonXp: newSeason,
          currentLevel: levelInfo.currentLevel,
          currentStreak: nextStreak,
          bestStreak: nextBestStreak,
          totalH2hWins: profile.totalH2hWins + (p.isWin ? 1 : 0),
          totalH2hDraws: profile.totalH2hDraws + (p.isDraw ? 1 : 0),
          totalH2hLosses: profile.totalH2hLosses + (!p.isWin && !p.isDraw ? 1 : 0),
        },
      });

      if (levelInfo.currentLevel > oldLevel) {
        await tx.notification.create({
          data: {
            userId: p.userId,
            type: 'SYSTEM',
            title: `Level Up! You reached ${levelInfo.levelName}`,
            titleAr: `ترقية مستوى! وصلت إلى ${levelInfo.levelNameAr}`,
            body: `Congratulations! You reached Level ${levelInfo.currentLevel} (${levelInfo.levelName}) with ${newLifetime} Lifetime XP.`,
            bodyAr: `مبروك! وصلت إلى المستوى ${levelInfo.currentLevel} (${levelInfo.levelNameAr}) برصيد ${newLifetime} XP.`,
          },
        });
      }

      // 4. Update H2H Standing
      const existingStanding = await tx.h2hStanding.findUnique({
        where: { seasonId_userId: { seasonId: season.id, userId: p.userId } },
      });

      if (!existingStanding) {
        await tx.h2hStanding.create({
          data: {
            seasonId: season.id,
            userId: p.userId,
            played: 1,
            wins: p.isWin ? 1 : 0,
            draws: p.isDraw ? 1 : 0,
            losses: !p.isWin && !p.isDraw ? 1 : 0,
            h2hPoints: p.h2hPts,
            fantasyPointsFor: p.ptsFor,
            fantasyPointsAgainst: p.ptsAgainst,
            pointsDiff: p.ptsFor - p.ptsAgainst,
          },
        });
      } else {
        const newFor = existingStanding.fantasyPointsFor + p.ptsFor;
        const newAgainst = existingStanding.fantasyPointsAgainst + p.ptsAgainst;
        await tx.h2hStanding.update({
          where: { id: existingStanding.id },
          data: {
            played: existingStanding.played + 1,
            wins: existingStanding.wins + (p.isWin ? 1 : 0),
            draws: existingStanding.draws + (p.isDraw ? 1 : 0),
            losses: existingStanding.losses + (!p.isWin && !p.isDraw ? 1 : 0),
            h2hPoints: existingStanding.h2hPoints + p.h2hPts,
            fantasyPointsFor: newFor,
            fantasyPointsAgainst: newAgainst,
            pointsDiff: newFor - newAgainst,
          },
        });
      }

      xpSummary[p.userId] = { gained: totalGained, newLifetime, newLevel: levelInfo.currentLevel };
    }

    // Recompute H2H ranks
    const allStandings = await tx.h2hStanding.findMany({ where: { seasonId: season.id } });
    const sorted = sortH2hStandings(allStandings);
    for (let i = 0; i < sorted.length; i++) {
      await tx.h2hStanding.update({
        where: { id: sorted[i].id },
        data: { rank: i + 1 },
      });
    }

    return { match: updatedMatch, xpSummary };
  });

  return result;
}

async function reverseH2hMatch(matchId, adminId, reason) {
  if (!reason || reason.trim().length < 3) {
    throw new AppError('A valid reason is required to reverse a match.', 400, 'REASON_REQUIRED');
  }

  const { season, levels, rules } = await getConfigAndLevels();

  return prisma.$transaction(async (tx) => {
    // Lock the match so concurrent admin requests cannot reverse it twice.
    const locked = await tx.$queryRaw`SELECT id FROM h2h_matches WHERE id = ${matchId} FOR UPDATE`;
    if (!locked.length) throw new AppError('Match not found.', 404, 'MATCH_NOT_FOUND');

    const match = await tx.h2hMatch.findUnique({ where: { id: matchId } });
    if (!match) throw new AppError('Match not found.', 404, 'MATCH_NOT_FOUND');
    if (match.status !== 'OFFICIAL' || !match.xpProcessed) {
      throw new AppError('Only processed OFFICIAL matches can be reversed.', 400, 'NOT_OFFICIAL');
    }

    const originalTransactions = await tx.xpTransaction.findMany({
      where: {
        OR: [
          { referenceType: 'H2H_MATCH', referenceId: matchId },
          { referenceType: 'ACHIEVEMENT', referenceId: { endsWith: `:${matchId}` } },
        ],
      },
    });

    for (const original of originalTransactions) {
      const alreadyReversed = await tx.xpTransaction.findUnique({
        where: { idempotencyKey: `rev:${original.id}` },
      });
      if (alreadyReversed) continue;

      await tx.xpTransaction.create({
        data: {
          userId: original.userId,
          amount: -original.amount,
          type: 'REVERSAL',
          category: original.category,
          seasonNumber: original.seasonNumber,
          referenceType: 'H2H_MATCH',
          referenceId: matchId,
          idempotencyKey: `rev:${original.id}`,
          description: `Reversal of ${original.type}: ${reason}`,
          adminId,
          reason,
          reversedTxId: original.id,
        },
      });

      const profile = await tx.userXpProfile.findUnique({ where: { userId: original.userId } });
      if (profile) {
        const lifetimeDelta = original.category === 'LIFETIME_ONLY' || original.category === 'LIFETIME_AND_SEASON'
          ? original.amount : 0;
        const seasonDelta = original.category === 'LIFETIME_AND_SEASON' &&
          original.seasonNumber === profile.seasonNumber ? original.amount : 0;
        const nextLifetime = Math.max(0, profile.lifetimeXp - lifetimeDelta);
        const nextSeason = Math.max(0, profile.seasonXp - seasonDelta);
        const level = calculateLevelProgress(nextLifetime, levels);
        await tx.userXpProfile.update({
          where: { userId: original.userId },
          data: { lifetimeXp: nextLifetime, seasonXp: nextSeason, currentLevel: level.currentLevel },
        });
      }
    }

    // Remove achievements awarded by this match; their XP is reversed above.
    await tx.userAchievement.deleteMany({ where: { matchId } });

    const outcome = evaluateMatchOutcome({
      playerAId: match.playerAId,
      playerBId: match.playerBId,
      teamAFantasyPoints: match.teamAFantasyPoints,
      teamBFantasyPoints: match.teamBFantasyPoints,
      rules,
    });

    for (const player of [
      { userId: match.playerAId, pointsFor: match.teamAFantasyPoints || 0, pointsAgainst: match.teamBFantasyPoints || 0, h2hPoints: outcome.h2hPointsA },
      { userId: match.playerBId, pointsFor: match.teamBFantasyPoints || 0, pointsAgainst: match.teamAFantasyPoints || 0, h2hPoints: outcome.h2hPointsB },
    ]) {
      const standing = await tx.h2hStanding.findUnique({
        where: { seasonId_userId: { seasonId: match.seasonId, userId: player.userId } },
      });
      if (standing) {
        const nextPlayed = Math.max(0, standing.played - 1);
        const nextFor = standing.fantasyPointsFor - player.pointsFor;
        const nextAgainst = standing.fantasyPointsAgainst - player.pointsAgainst;
        if (nextPlayed === 0) {
          await tx.h2hStanding.delete({ where: { id: standing.id } });
        } else {
          await tx.h2hStanding.update({
            where: { id: standing.id },
            data: {
              played: nextPlayed,
              wins: Math.max(0, standing.wins - (match.winnerId === player.userId ? 1 : 0)),
              draws: Math.max(0, standing.draws - (match.isDraw ? 1 : 0)),
              losses: Math.max(0, standing.losses - (!match.isDraw && match.winnerId !== player.userId ? 1 : 0)),
              h2hPoints: Math.max(0, standing.h2hPoints - player.h2hPoints),
              fantasyPointsFor: nextFor,
              fantasyPointsAgainst: nextAgainst,
              pointsDiff: nextFor - nextAgainst,
            },
          });
        }
      }

      // Rebuild H2H record and streaks from remaining official matches.
      const remaining = await tx.h2hMatch.findMany({
        where: {
          status: 'OFFICIAL',
          NOT: { id: matchId },
          OR: [{ playerAId: player.userId }, { playerBId: player.userId }],
        },
        orderBy: [{ officializedAt: 'asc' }, { createdAt: 'asc' }],
        select: { seasonId: true, playerAId: true, playerBId: true, winnerId: true, isDraw: true },
      });
      let wins = 0, draws = 0, losses = 0, streak = 0, bestStreak = 0;
      for (const played of remaining) {
        const won = played.winnerId === player.userId;
        const drawn = Boolean(played.isDraw);
        if (won) wins++; else if (drawn) draws++; else losses++;
        if (played.seasonId === season.id) {
          if (won) streak++;
          else streak = 0;
        }
        if (won) bestStreak++;
        else bestStreak = 0;
      }
      // Keep the longest historical win streak, while current streak is scoped to the active season.
      let longestStreak = 0, runningStreak = 0;
      for (const played of remaining) {
        if (played.winnerId === player.userId) {
          runningStreak++;
          longestStreak = Math.max(longestStreak, runningStreak);
        } else runningStreak = 0;
      }
      const profile = await tx.userXpProfile.findUnique({ where: { userId: player.userId } });
      if (profile) {
        await tx.userXpProfile.update({
          where: { userId: player.userId },
          data: { totalH2hWins: wins, totalH2hDraws: draws, totalH2hLosses: losses, currentStreak: streak, bestStreak },
        });
      }
    }

    const updatedMatch = await tx.h2hMatch.update({
      where: { id: matchId },
      data: { status: 'REVERSED', xpProcessed: false },
    });

    const standings = await tx.h2hStanding.findMany({ where: { seasonId: match.seasonId } });
    const ranked = sortH2hStandings(standings);
    for (let index = 0; index < ranked.length; index++) {
      await tx.h2hStanding.update({
        where: { id: ranked[index].id },
        data: { rank: index + 1 },
      });
    }

    return { reversedMatch: updatedMatch, transactionsReversed: originalTransactions.length };
  }, { isolationLevel: 'Serializable' });
}

async function adminAdjustXp({ userId, amount, category = 'LIFETIME_AND_SEASON', reason, adminId }) {
  if (!reason || reason.trim().length < 3) {
    throw new AppError('Audit reason is required for XP adjustments.', 400, 'REASON_REQUIRED');
  }
  const { season, levels } = await getConfigAndLevels();
  const profile = await getOrCreateProfile(userId, season.seasonNumber);

  return prisma.$transaction(async (tx) => {
    const newLife = Math.max(0, profile.lifetimeXp + amount);
    const newSeas =
      category === 'LIFETIME_ONLY' ? profile.seasonXp : Math.max(0, profile.seasonXp + amount);
    const lvl = calculateLevelProgress(newLife, levels);

    await tx.xpTransaction.create({
      data: {
        userId,
        amount,
        type: 'ADMIN_ADJUSTMENT',
        category,
        seasonNumber: season.seasonNumber,
        referenceType: 'ADMIN',
        referenceId: adminId,
        idempotencyKey: `admin:${adminId}:${userId}:${Date.now()}`,
        description: `Admin XP Adjustment: ${reason}`,
        adminId,
        reason,
      },
    });

    const updated = await tx.userXpProfile.update({
      where: { userId },
      data: {
        lifetimeXp: newLife,
        seasonXp: newSeas,
        currentLevel: lvl.currentLevel,
      },
    });

    return updated;
  });
}

// Award Arena completion XP through the shared XP ledger.
// The idempotency key makes retries safe if a request or worker is repeated.
async function awardArenaMatchXp({ userId, matchId, xpAmount, description }) {
  if (!userId || !matchId || !Number.isInteger(xpAmount) || xpAmount < 0) {
    throw new AppError('Invalid Arena XP award payload.', 400, 'INVALID_XP_AWARD');
  }
  const { season, levels } = await getConfigAndLevels();
  const idempotencyKey = `arena:${matchId}:${userId}:completion`;

  return prisma.$transaction(async (tx) => {
    const existing = await tx.xpTransaction.findUnique({ where: { idempotencyKey } });
    if (existing) {
      return { awarded: false, amount: existing.amount, transactionId: existing.id };
    }

    await tx.xpTransaction.create({
      data: {
        userId,
        amount: xpAmount,
        type: 'MATCH_RESULT',
        category: 'LIFETIME_AND_SEASON',
        seasonNumber: season.seasonNumber,
        referenceType: 'ARENA_MATCH',
        referenceId: matchId,
        idempotencyKey,
        description: description || 'Arena match completion XP',
      },
    });

    const profile = await tx.userXpProfile.upsert({
      where: { userId },
      create: {
        userId,
        lifetimeXp: xpAmount,
        seasonXp: xpAmount,
        seasonNumber: season.seasonNumber,
      },
      update: {
        lifetimeXp: { increment: xpAmount },
        seasonXp: { increment: xpAmount },
        seasonNumber: season.seasonNumber,
      },
    });
    const levelInfo = calculateLevelProgress(profile.lifetimeXp, levels);
    const updatedProfile = await tx.userXpProfile.update({
      where: { userId },
      data: { currentLevel: levelInfo.currentLevel },
    });

    return { awarded: true, amount: xpAmount, transactionId: null, profile: updatedProfile };
  });
}

async function startNewSeason(newSeasonNumber, name) {
  const { season } = await getConfigAndLevels();
  if (newSeasonNumber <= season.seasonNumber) {
    throw new AppError('New season number must be greater than current season.', 400, 'INVALID_SEASON');
  }

  return prisma.$transaction(async (tx) => {
    const topStanding = await tx.h2hStanding.findFirst({
      where: { seasonId: season.id },
      orderBy: [{ h2hPoints: 'desc' }, { pointsDiff: 'desc' }, { fantasyPointsFor: 'desc' }],
    });

    await tx.h2hSeason.update({
      where: { id: season.id },
      data: {
        status: 'FINISHED',
        championUserId: topStanding?.userId || null,
        endedAt: new Date(),
      },
    });

    const newSeason = await tx.h2hSeason.create({
      data: {
        seasonNumber: newSeasonNumber,
        name: name || `EFL H2H Season ${newSeasonNumber}/${String(newSeasonNumber + 1).slice(-2)}`,
        status: 'ACTIVE',
      },
    });

    await tx.xpH2hConfig.update({
      where: { id: 'default' },
      data: { activeSeasonNumber: newSeasonNumber },
    });

    // Reset Season XP ONLY — never touch Lifetime XP or currentLevel
    await tx.userXpProfile.updateMany({
      data: {
        seasonXp: 0,
        currentStreak: 0,
        seasonNumber: newSeasonNumber,
      },
    });

    return newSeason;
  });
}

module.exports = {
  ensureDefaults,
  getConfigAndLevels,
  getUserXpSummary,
  createH2hMatch,
  officializeH2hMatch,
  reverseH2hMatch,
  adminAdjustXp,
  awardArenaMatchXp,
  startNewSeason,
};
