/**
 * Configurable EFL Fantasy Football Scoring Engine
 * Independent business logic module — zero Express/HTTP coupling.
 */

const DEFAULT_SCORING_RULES = {
  minutes: {
    played1To59: 1,
    played60OrMore: 2,
  },
  goal: {
    GK: 6,
    DEF: 6,
    MID: 5,
    FWD: 4,
  },
  assist: 3,
  cleanSheet: {
    GK: 4,
    DEF: 4,
    MID: 1,
    FWD: 0,
  },
  goalsConceded: {
    positions: ['GK', 'DEF'],
    perGoals: 2,
    penalty: -1,
  },
  saves: {
    positions: ['GK'],
    perSaves: 3,
    points: 1,
  },
  penaltySaved: 5,
  penaltyMissed: -2,
  yellowCard: -1,
  redCard: -3,
  ownGoal: -2,
  captainMultiplier: 2,
  tripleCaptainMultiplier: 3,
};

const VALID_FORMATIONS = [
  { code: '3-4-3', GK: 1, DEF: 3, MID: 4, FWD: 3 },
  { code: '3-5-2', GK: 1, DEF: 3, MID: 5, FWD: 2 },
  { code: '4-3-3', GK: 1, DEF: 4, MID: 3, FWD: 3 },
  { code: '4-4-2', GK: 1, DEF: 4, MID: 4, FWD: 2 },
  { code: '4-5-1', GK: 1, DEF: 4, MID: 5, FWD: 1 },
  { code: '5-3-2', GK: 1, DEF: 5, MID: 3, FWD: 2 },
  { code: '5-4-1', GK: 1, DEF: 5, MID: 4, FWD: 1 },
];

const SQUAD_POSITION_LIMITS = {
  GK: 2,
  DEF: 5,
  MID: 5,
  FWD: 3,
};

/**
 * Calculate a player's fantasy points for a single fixture/gameweek.
 * @param {'GK'|'DEF'|'MID'|'FWD'} position
 * @param {Object} stats
 * @param {Object} rules - Optional custom scoring rules override
 */
function calculatePlayerPoints(position, stats, rules = DEFAULT_SCORING_RULES) {
  const breakdown = [];
  const minutes = stats.minutes || 0;
  const goals = stats.goals || 0;
  const assists = stats.assists || 0;
  const cleanSheet = Boolean(stats.cleanSheet);
  const goalsConceded = stats.goalsConceded || 0;
  const saves = stats.saves || 0;
  const penaltiesSaved = stats.penaltiesSaved || 0;
  const penaltiesMissed = stats.penaltiesMissed || 0;
  const yellowCards = stats.yellowCards || 0;
  const redCards = stats.redCards || 0;
  const ownGoals = stats.ownGoals || 0;
  const bonusPoints = stats.bonusPoints || 0;

  let total = 0;

  // Minutes played
  if (minutes >= 60) {
    const pts = rules.minutes.played60OrMore;
    total += pts;
    breakdown.push({ event: 'Minutes played (60+)', value: minutes, points: pts });
  } else if (minutes > 0) {
    const pts = rules.minutes.played1To59;
    total += pts;
    breakdown.push({ event: 'Minutes played (1-59)', value: minutes, points: pts });
  }

  // Goals
  if (goals > 0) {
    const pts = goals * (rules.goal[position] || 4);
    total += pts;
    breakdown.push({ event: 'Goals scored', value: goals, points: pts });
  }

  // Assists
  if (assists > 0) {
    const pts = assists * rules.assist;
    total += pts;
    breakdown.push({ event: 'Assists', value: assists, points: pts });
  }

  // Clean sheet (requires 60+ minutes)
  if (cleanSheet && minutes >= 60 && (rules.cleanSheet[position] || 0) > 0) {
    const pts = rules.cleanSheet[position];
    total += pts;
    breakdown.push({ event: 'Clean sheet', value: 1, points: pts });
  }

  // Goals conceded
  if (
    rules.goalsConceded.positions.includes(position) &&
    goalsConceded >= rules.goalsConceded.perGoals
  ) {
    const chunks = Math.floor(goalsConceded / rules.goalsConceded.perGoals);
    const pts = chunks * rules.goalsConceded.penalty;
    total += pts;
    breakdown.push({ event: 'Goals conceded', value: goalsConceded, points: pts });
  }

  // Saves
  if (rules.saves.positions.includes(position) && saves >= rules.saves.perSaves) {
    const chunks = Math.floor(saves / rules.saves.perSaves);
    const pts = chunks * rules.saves.points;
    total += pts;
    breakdown.push({ event: 'Saves', value: saves, points: pts });
  }

  // Penalties saved
  if (penaltiesSaved > 0) {
    const pts = penaltiesSaved * rules.penaltySaved;
    total += pts;
    breakdown.push({ event: 'Penalties saved', value: penaltiesSaved, points: pts });
  }

  // Penalties missed
  if (penaltiesMissed > 0) {
    const pts = penaltiesMissed * rules.penaltyMissed;
    total += pts;
    breakdown.push({ event: 'Penalties missed', value: penaltiesMissed, points: pts });
  }

  // Yellow cards
  if (yellowCards > 0) {
    const pts = yellowCards * rules.yellowCard;
    total += pts;
    breakdown.push({ event: 'Yellow card', value: yellowCards, points: pts });
  }

  // Red cards
  if (redCards > 0) {
    const pts = redCards * rules.redCard;
    total += pts;
    breakdown.push({ event: 'Red card', value: redCards, points: pts });
  }

  // Own goals
  if (ownGoals > 0) {
    const pts = ownGoals * rules.ownGoal;
    total += pts;
    breakdown.push({ event: 'Own goal', value: ownGoals, points: pts });
  }

  // Bonus points
  if (bonusPoints > 0) {
    total += bonusPoints;
    breakdown.push({ event: 'Bonus points (BPS)', value: bonusPoints, points: bonusPoints });
  }

  return { totalPoints: total, breakdown };
}

/**
 * Validate a 15-player squad against EFL Fantasy rules.
 */
function validateSquad(players, { budget = 120.0, maxPerClub = 3, squadSize = 15 } = {}) {
  const errors = [];

  if (players.length !== squadSize) {
    errors.push(`Squad must contain exactly ${squadSize} players (currently ${players.length}).`);
  }

  const uniqueIds = new Set(players.map((p) => p.id));
  if (uniqueIds.size !== players.length) {
    errors.push('Squad contains duplicate players.');
  }

  const posCounts = { GK: 0, DEF: 0, MID: 0, FWD: 0 };
  const clubCounts = {};
  let totalCost = 0;

  for (const p of players) {
    posCounts[p.position] = (posCounts[p.position] || 0) + 1;
    clubCounts[p.clubId] = (clubCounts[p.clubId] || 0) + 1;
    totalCost += Number(p.price || 0);
  }

  for (const [pos, limit] of Object.entries(SQUAD_POSITION_LIMITS)) {
    if (posCounts[pos] !== limit) {
      errors.push(`Squad must have exactly ${limit} ${pos} players (currently ${posCounts[pos] || 0}).`);
    }
  }

  for (const [clubId, count] of Object.entries(clubCounts)) {
    if (count > maxPerClub) {
      errors.push(`Maximum ${maxPerClub} players allowed per club (club ${clubId} has ${count}).`);
    }
  }

  const roundedCost = Math.round(totalCost * 10) / 10;
  if (roundedCost > budget + 0.001) {
    errors.push(`Squad value (EGP ${roundedCost.toFixed(1)}M) exceeds budget (EGP ${budget.toFixed(1)}M).`);
  }

  return {
    valid: errors.length === 0,
    errors,
    totalCost: roundedCost,
    remainingBudget: Math.round((budget - roundedCost) * 10) / 10,
    positionCounts: posCounts,
  };
}

/**
 * Validate a starting XI formation.
 */
function validateFormation(startingPlayers) {
  if (startingPlayers.length !== 11) {
    return { valid: false, error: `Starting XI must have 11 players (got ${startingPlayers.length}).` };
  }
  const counts = { GK: 0, DEF: 0, MID: 0, FWD: 0 };
  for (const p of startingPlayers) {
    counts[p.position] = (counts[p.position] || 0) + 1;
  }
  const match = VALID_FORMATIONS.find(
    (f) => f.GK === counts.GK && f.DEF === counts.DEF && f.MID === counts.MID && f.FWD === counts.FWD
  );
  if (!match) {
    return {
      valid: false,
      error: `Invalid formation ${counts.DEF}-${counts.MID}-${counts.FWD} (GK: ${counts.GK}).`,
    };
  }
  return { valid: true, formation: match.code, counts };
}

/**
 * Apply captain / vice-captain multiplier and Bench Boost.
 */
function calculateTeamGameweekPoints({
  slots, // [{ playerId, position, isStarting, benchOrder, basePoints, minutes }]
  captainId,
  viceCaptainId,
  activeChip = null,
  rules = DEFAULT_SCORING_RULES,
}) {
  const isBenchBoost = activeChip === 'BENCH_BOOST';
  const isTripleCaptain = activeChip === 'TRIPLE_CAPTAIN';
  const capMultiplier = isTripleCaptain
    ? rules.tripleCaptainMultiplier
    : rules.captainMultiplier;

  const captainSlot = slots.find((s) => s.playerId === captainId);
  const captainPlayed = Boolean(captainSlot && (captainSlot.minutes || 0) > 0);
  const viceCaptainSlot = slots.find((s) => s.playerId === viceCaptainId);
  const viceCaptainPlayed = Boolean(viceCaptainSlot && (viceCaptainSlot.minutes || 0) > 0);
  // The vice-captain receives the multiplier only when the captain does not play
  // and the vice-captain appears. If neither plays, no captain bonus is awarded.
  const activeMultiplierPlayerId = captainPlayed
    ? captainId
    : viceCaptainPlayed
      ? viceCaptainId
      : null;

  let startingPoints = 0;
  let benchPoints = 0;
  let captainBonus = 0;

  for (const s of slots) {
    const base = s.basePoints || 0;
    if (s.isStarting) {
      startingPoints += base;
      if (s.playerId === activeMultiplierPlayerId) {
        captainBonus = base * (capMultiplier - 1);
      }
    } else {
      benchPoints += base;
      if (isBenchBoost && s.playerId === activeMultiplierPlayerId) {
        captainBonus = base * (capMultiplier - 1);
      }
    }
  }

  const rawPoints = startingPoints + captainBonus + (isBenchBoost ? benchPoints : 0);

  return {
    startingPoints,
    captainBonus,
    captainMultiplier: capMultiplier,
    activeCaptainId: activeMultiplierPlayerId,
    usedViceCaptain: !captainPlayed && activeMultiplierPlayerId === viceCaptainId,
    benchPoints,
    isBenchBoost,
    rawPoints,
  };
}

/**
 * Calculate transfer deduction cost.
 */
function calculateTransferCost({
  transferCount,
  freeTransfers,
  isWildcard = false,
  isFreeHit = false,
  hitPerExtra = -4,
}) {
  if (isWildcard || isFreeHit) {
    return { freeUsed: 0, extraTransfers: 0, pointCost: 0, remainingFree: freeTransfers };
  }
  const freeUsed = Math.min(transferCount, freeTransfers);
  const extraTransfers = Math.max(0, transferCount - freeTransfers);
  const pointCost = extraTransfers * hitPerExtra;
  return {
    freeUsed,
    extraTransfers,
    pointCost,
    remainingFree: Math.max(0, freeTransfers - freeUsed),
  };
}

module.exports = {
  DEFAULT_SCORING_RULES,
  VALID_FORMATIONS,
  SQUAD_POSITION_LIMITS,
  calculatePlayerPoints,
  validateSquad,
  validateFormation,
  calculateTeamGameweekPoints,
  calculateTransferCost,
};
