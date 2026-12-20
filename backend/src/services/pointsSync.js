const prisma = require('../config/prisma');
const { deriveParticipation } = require('./matchParticipation');
const {
  DEFAULT_SCORING_RULES,
  calculatePlayerPoints,
  calculateTeamGameweekPoints,
} = require('./scoringEngine');

/**
 * Derive per-player match stats from a fixture's eventsJson and score,
 * then upsert GameweekPlayerPoints idempotently (no duplicate points).
 */
async function syncPointsFromFixtures() {
  const cfg = await prisma.scoringConfig.findUnique({ where: { id: 'default' } });
  const rules = cfg?.rulesJson || DEFAULT_SCORING_RULES;

  // 1. Update Gameweek statuses based on their fixtures
  const gameweeks = await prisma.gameweek.findMany({
    include: { fixtures: { select: { id: true, status: true } } },
    orderBy: { number: 'asc' },
  });

  for (const gw of gameweeks) {
    const statuses = gw.fixtures.map((f) => f.status);
    let nextStatus = 'UPCOMING';
    if (statuses.some((s) => s === 'LIVE' || s === 'HT')) {
      nextStatus = 'LIVE';
    } else if (statuses.length > 0 && statuses.every((s) => s === 'FT')) {
      nextStatus = 'FINISHED';
    }
    if (gw.status !== nextStatus) {
      await prisma.gameweek.update({
        where: { id: gw.id },
        data: { status: nextStatus },
      });
    }
  }

  // 2. Process all FT, LIVE, HT fixtures to populate GameweekPlayerPoints
  const fixtures = await prisma.fixture.findMany({
    where: { status: { in: ['FT', 'LIVE', 'HT'] } },
    orderBy: { kickoff: 'asc' },
  });

  const dbPlayers = await prisma.player.findMany({
    where: { apiPlayerId: { not: null } },
    select: { id: true, apiPlayerId: true, position: true, clubId: true },
  });
  const playerByApiId = new Map(dbPlayers.map((p) => [p.apiPlayerId, p]));

  let gwPointsUpserted = 0;

  for (const fixture of fixtures) {
    const events = Array.isArray(fixture.eventsJson) ? fixture.eventsJson : [];
    const participation = deriveParticipation(fixture.lineupsJson, events, fixture.status);

    const perPlayer = new Map();
    const touch = (pl, side) => {
      if (!pl?.id) return null;
      const apiId = Number(pl.id);
      const dbPlayer = playerByApiId.get(apiId);
      if (!dbPlayer) return null;
      if (!perPlayer.has(dbPlayer.id)) {
        perPlayer.set(dbPlayer.id, {
          player: dbPlayer,
          side,
          goals: 0,
          assists: 0,
          yellowCards: 0,
          redCards: 0,
          ownGoals: 0,
          penaltiesSaved: 0,
          penaltiesMissed: 0,
          minutes: participation.get(apiId)?.minutes ?? 0,
          subbedIn: false,
          subbedOut: false,
        });
      }
      const record = perPlayer.get(dbPlayer.id);
      const appearance = participation.get(apiId);
      if (appearance?.minutes !== null && appearance?.minutes !== undefined) record.minutes = appearance.minutes;
      return record;
    };

    // Include confirmed starters and substitutes even when they have no goal/card event.
    for (const [apiId, appearance] of participation) {
      const dbPlayer = playerByApiId.get(apiId);
      if (!dbPlayer) continue;
      const record = touch({ id: apiId }, appearance.side);
      if (record && appearance.minutes !== null) record.minutes = appearance.minutes;
    }

    for (const ev of events) {
      const side = ev.team === 'away' ? 'away' : 'home';
      const type = String(ev.event_type || '').toLowerCase();

      if (ev.player) {
        const rec = touch(ev.player, side);
        if (rec) {
          if (type === 'goal' || type === 'penalty_goal') rec.goals++;
          if (type === 'yellow_card') rec.yellowCards++;
          if (type === 'red_card' || type === 'yellow_red_card') rec.redCards++;
          if (type === 'own_goal') rec.ownGoals++;
          if (type === 'penalty_saved') rec.penaltiesSaved++;
          if (type === 'penalty_missed') rec.penaltiesMissed++;
        }
      }
      if (ev.assist_player || ev.assist) {
        const rec = touch(ev.assist_player || ev.assist, side);
        if (rec) rec.assists++;
      }
      if (ev.player_in) {
        const rec = touch(ev.player_in, side);
        if (rec) rec.subbedIn = true;
      }
      if (ev.player_out) {
        const rec = touch(ev.player_out, side);
        if (rec) rec.subbedOut = true;
      }
    }

    const homeClean = fixture.status === 'FT' && fixture.awayScore === 0;
    const awayClean = fixture.status === 'FT' && fixture.homeScore === 0;

    const ops = [];
    for (const rec of perPlayer.values()) {
      const isHome = rec.side === 'home';
      const cleanSheet = isHome ? homeClean : awayClean;
      const goalsConceded = isHome ? (fixture.awayScore || 0) : (fixture.homeScore || 0);
      // Never invent minutes: unknown participation receives 0 until provider-confirmed data exists.
      const minutes = Number.isFinite(rec.minutes) ? rec.minutes : 0;

      const scored = calculatePlayerPoints(
        rec.player.position,
        {
          minutes,
          goals: rec.goals,
          assists: rec.assists,
          cleanSheet,
          goalsConceded,
          penaltiesSaved: rec.penaltiesSaved,
          penaltiesMissed: rec.penaltiesMissed,
          yellowCards: rec.yellowCards,
          redCards: rec.redCards,
          ownGoals: rec.ownGoals,
        },
        rules
      );

      ops.push(
        prisma.gameweekPlayerPoints.upsert({
          where: {
            gameweekId_playerId: {
              gameweekId: fixture.gameweekId,
              playerId: rec.player.id,
            },
          },
          create: {
            gameweekId: fixture.gameweekId,
            playerId: rec.player.id,
            fixtureId: fixture.id,
            minutes,
            goals: rec.goals,
            assists: rec.assists,
            cleanSheet: cleanSheet && minutes >= 60,
            goalsConceded,
            penaltiesSaved: rec.penaltiesSaved,
            penaltiesMissed: rec.penaltiesMissed,
            yellowCards: rec.yellowCards,
            redCards: rec.redCards,
            ownGoals: rec.ownGoals,
            totalPoints: scored.totalPoints,
            isProvisional: fixture.status !== 'FT',
            breakdownJson: scored.breakdown,
          },
          update: {
            fixtureId: fixture.id,
            minutes,
            goals: rec.goals,
            assists: rec.assists,
            cleanSheet: cleanSheet && minutes >= 60,
            goalsConceded,
            penaltiesSaved: rec.penaltiesSaved,
            penaltiesMissed: rec.penaltiesMissed,
            yellowCards: rec.yellowCards,
            redCards: rec.redCards,
            ownGoals: rec.ownGoals,
            totalPoints: scored.totalPoints,
            isProvisional: fixture.status !== 'FT',
            breakdownJson: scored.breakdown,
          },
        })
      );
      gwPointsUpserted++;
    }
    if (ops.length > 0) {
      await prisma.$transaction(ops);
    }
  }

  // 3. Recompute each player's season totalPoints & form from GameweekPlayerPoints (source of truth)
  const sums = await prisma.gameweekPlayerPoints.groupBy({
    by: ['playerId'],
    _sum: { totalPoints: true },
    _count: { id: true },
  });

  if (sums.length > 0) {
    await prisma.$transaction(
      sums.map((row) => {
        const total = row._sum.totalPoints || 0;
        const apps = row._count.id || 1;
        const form = Math.round((total / apps) * 10) / 10;
        return prisma.player.update({
          where: { id: row.playerId },
          data: {
            totalPoints: total,
            form,
          },
        });
      })
    );
  }

  // 4. Recompute FantasyTeamGameweekScore & FantasyTeam.totalPoints idempotently
  const teams = await prisma.fantasyTeam.findMany({
    include: {
      players: { include: { player: true } },
    },
  });

  for (const team of teams) {
    let seasonTotal = 0;
    const scoredGws = await prisma.gameweek.findMany({
      where: { status: { in: ['LIVE', 'FINISHED'] } },
      orderBy: { number: 'asc' },
    });

    for (const gw of scoredGws) {
      const pts = await prisma.gameweekPlayerPoints.findMany({
        where: {
          gameweekId: gw.id,
          playerId: { in: team.players.map((s) => s.playerId) },
        },
      });
      const ptsMap = new Map(pts.map((p) => [p.playerId, p]));
      const activeChip = await prisma.userChip.findFirst({
        where: { userId: team.userId, gameweekId: gw.id, isUsed: true },
        include: { chip: true },
      });

      const slots = team.players.map((s) => {
        const gp = ptsMap.get(s.playerId);
        return {
          playerId: s.playerId,
          position: s.player.position,
          isStarting: s.isStarting,
          benchOrder: s.benchOrder,
          basePoints: gp?.totalPoints || 0,
          minutes: gp?.minutes || 0,
        };
      });

      const summary = calculateTeamGameweekPoints({
        slots,
        captainId: team.captainId,
        viceCaptainId: team.viceCaptainId,
        activeChip: activeChip?.chip?.code || null,
        rules,
      });

      const gwTransfers = await prisma.transfer.findMany({
        where: { fantasyTeamId: team.id, gameweekId: gw.id },
        select: { pointCost: true },
      });
      const transferHits = gwTransfers.reduce((acc, t) => acc + (t.pointCost || 0), 0);
      const netPoints = summary.rawPoints + transferHits;
      seasonTotal += netPoints;

      await prisma.fantasyTeamGameweekScore.upsert({
        where: {
          fantasyTeamId_gameweekId: {
            fantasyTeamId: team.id,
            gameweekId: gw.id,
          },
        },
        create: {
          fantasyTeamId: team.id,
          gameweekId: gw.id,
          rawPoints: summary.rawPoints,
          benchPoints: summary.benchPoints,
          transferHits,
          netPoints,
          chipUsed: activeChip?.chip?.code || null,
        },
        update: {
          rawPoints: summary.rawPoints,
          benchPoints: summary.benchPoints,
          transferHits,
          netPoints,
          chipUsed: activeChip?.chip?.code || null,
        },
      });
    }

    await prisma.fantasyTeam.update({
      where: { id: team.id },
      data: { totalPoints: seasonTotal },
    });
  }

  return { gwPointsUpserted, teamsUpdated: teams.length };
}

module.exports = { syncPointsFromFixtures };
