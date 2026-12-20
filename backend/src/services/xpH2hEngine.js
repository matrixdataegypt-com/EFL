/**
 * EFL Hybrid XP & Head-to-Head (H2H) Pure Calculation Engine
 * Zero Express/Prisma coupling — 100% deterministic & unit-testable.
 */

const DEFAULT_XP_LEVELS = [
  { level: 1, name: 'Beginner', nameAr: 'مبتدئ', minXp: 0, badgeColor: '#64748B', badgeIcon: 'shield' },
  { level: 2, name: 'Amateur', nameAr: 'هاوٍ', minXp: 250, badgeColor: '#007B4F', badgeIcon: 'sports_soccer' },
  { level: 3, name: 'Semi-Pro', nameAr: 'شبه محترف', minXp: 700, badgeColor: '#0288D1', badgeIcon: 'trending_up' },
  { level: 4, name: 'Professional', nameAr: 'محترف', minXp: 1500, badgeColor: '#1565C0', badgeIcon: 'workspace_premium' },
  { level: 5, name: 'Elite', nameAr: 'نخبة', minXp: 2800, badgeColor: '#6A1B9A', badgeIcon: 'military_tech' },
  { level: 6, name: 'Master', nameAr: 'خبير', minXp: 4500, badgeColor: '#C62828', badgeIcon: 'local_fire_department' },
  { level: 7, name: 'Champion', nameAr: 'بطل', minXp: 7000, badgeColor: '#D6A63C', badgeIcon: 'emoji_events' },
  { level: 8, name: 'Legend', nameAr: 'أسطورة', minXp: 10500, badgeColor: '#B8860B', badgeIcon: 'auto_awesome' },
  { level: 9, name: 'EFL Icon', nameAr: 'أيقونة الدوري', minXp: 15000, badgeColor: '#172B45', badgeIcon: 'diamond' },
];

const DEFAULT_XP_H2H_RULES = {
  matchResultXp: {
    win: 100,
    draw: 50,
    loss: 20,
  },
  performanceBonus: [
    { minDiff: 0, maxDiff: 9, xp: 0 },
    { minDiff: 10, maxDiff: 19, xp: 10 },
    { minDiff: 20, maxDiff: 29, xp: 20 },
    { minDiff: 30, maxDiff: 39, xp: 30 },
    { minDiff: 40, maxDiff: 49, xp: 40 },
    { minDiff: 50, maxDiff: 999999, xp: 50 },
  ],
  achievements: {
    FIRST_H2H_WIN: { xp: 50, repeatable: false, name: 'First H2H Win', nameAr: 'أول فوز مباشر' },
    STREAK_3: { xp: 75, repeatable: false, name: '3 Wins Streak', nameAr: 'سلسلة 3 انتصارات' },
    STREAK_5: { xp: 150, repeatable: false, name: '5 Wins Streak', nameAr: 'سلسلة 5 انتصارات' },
    STREAK_10: { xp: 300, repeatable: false, name: '10 Wins Streak', nameAr: 'سلسلة 10 انتصارات' },
    COMEBACK: { xp: 50, repeatable: true, name: 'Comeback Victory', nameAr: 'عودة قوية' },
    SEASON_CHAMPION: { xp: 500, repeatable: false, name: 'Season Champion', nameAr: 'بطل الموسم' },
  },
  h2hLeaguePoints: {
    win: 3,
    draw: 1,
    loss: 0,
  },
  antiCheat: {
    maxRepeatedMatchupsPerSeason: 4,
    winTradeAlternationThreshold: 4,
  },
};

function calculatePerformanceBonus(pointsDiff, rules = DEFAULT_XP_H2H_RULES) {
  const diff = Math.max(0, Math.abs(Math.round(pointsDiff || 0)));
  const tiers = rules.performanceBonus || DEFAULT_XP_H2H_RULES.performanceBonus;
  for (const tier of tiers) {
    if (diff >= tier.minDiff && diff <= tier.maxDiff) {
      return tier.xp;
    }
  }
  return 0;
}

function calculateLevelProgress(lifetimeXp, levels = DEFAULT_XP_LEVELS) {
  const xp = Math.max(0, Math.round(lifetimeXp || 0));
  const sorted = [...levels].sort((a, b) => a.minXp - b.minXp);
  let current = sorted[0];
  let next = null;

  for (let i = 0; i < sorted.length; i++) {
    if (xp >= sorted[i].minXp) {
      current = sorted[i];
      next = sorted[i + 1] || null;
    } else {
      break;
    }
  }

  if (!next) {
    return {
      currentLevel: current.level,
      levelName: current.name,
      levelNameAr: current.nameAr,
      badgeColor: current.badgeColor,
      badgeIcon: current.badgeIcon,
      totalXp: xp,
      nextLevel: null,
      xpToNext: 0,
      progressPct: 1.0,
      isMaxLevel: true,
    };
  }

  const span = Math.max(1, next.minXp - current.minXp);
  const gainedInLevel = Math.max(0, xp - current.minXp);
  const progressPct = Math.min(1.0, Math.max(0.0, gainedInLevel / span));

  return {
    currentLevel: current.level,
    levelName: current.name,
    levelNameAr: current.nameAr,
    badgeColor: current.badgeColor,
    badgeIcon: current.badgeIcon,
    totalXp: xp,
    nextLevel: {
      level: next.level,
      name: next.name,
      nameAr: next.nameAr,
      minXp: next.minXp,
    },
    xpToNext: Math.max(0, next.minXp - xp),
    progressPct: Math.round(progressPct * 1000) / 1000,
    isMaxLevel: false,
  };
}

function evaluateMatchOutcome({
  playerAId,
  playerBId,
  teamAFantasyPoints,
  teamBFantasyPoints,
  rules = DEFAULT_XP_H2H_RULES,
}) {
  if (!playerAId || !playerBId || playerAId === playerBId) {
    throw new Error('Self-matches are not allowed.');
  }

  const ptsA = Number(teamAFantasyPoints || 0);
  const ptsB = Number(teamBFantasyPoints || 0);
  const diff = Math.abs(ptsA - ptsB);
  const isDraw = ptsA === ptsB;
  const winnerId = isDraw ? null : ptsA > ptsB ? playerAId : playerBId;

  const bonus = isDraw ? 0 : calculatePerformanceBonus(diff, rules);
  const rXp = rules.matchResultXp || DEFAULT_XP_H2H_RULES.matchResultXp;
  const lPts = rules.h2hLeaguePoints || DEFAULT_XP_H2H_RULES.h2hLeaguePoints;

  return {
    winnerId,
    isDraw,
    diff,
    h2hPointsA: isDraw ? lPts.draw : winnerId === playerAId ? lPts.win : lPts.loss,
    h2hPointsB: isDraw ? lPts.draw : winnerId === playerBId ? lPts.win : lPts.loss,
    resultXpA: isDraw ? rXp.draw : winnerId === playerAId ? rXp.win : rXp.loss,
    resultXpB: isDraw ? rXp.draw : winnerId === playerBId ? rXp.win : rXp.loss,
    bonusXpA: winnerId === playerAId ? bonus : 0,
    bonusXpB: winnerId === playerBId ? bonus : 0,
  };
}

function sortH2hStandings(standings) {
  return [...standings].sort((a, b) => {
    if ((b.h2hPoints || 0) !== (a.h2hPoints || 0)) {
      return (b.h2hPoints || 0) - (a.h2hPoints || 0);
    }
    if ((b.pointsDiff || 0) !== (a.pointsDiff || 0)) {
      return (b.pointsDiff || 0) - (a.pointsDiff || 0);
    }
    if ((b.fantasyPointsFor || 0) !== (a.fantasyPointsFor || 0)) {
      return (b.fantasyPointsFor || 0) - (a.fantasyPointsFor || 0);
    }
    return (b.wins || 0) - (a.wins || 0);
  });
}

function detectSuspiciousMatchup({
  matchCountBetweenPair = 0,
  consecutiveAlternatingWins = 0,
  rules = DEFAULT_XP_H2H_RULES,
}) {
  const anti = rules.antiCheat || DEFAULT_XP_H2H_RULES.antiCheat;
  if (matchCountBetweenPair > anti.maxRepeatedMatchupsPerSeason) {
    return {
      isSuspicious: true,
      reason: `Repeated matchup count (${matchCountBetweenPair}) exceeded season limit (${anti.maxRepeatedMatchupsPerSeason}).`,
    };
  }
  if (consecutiveAlternatingWins >= anti.winTradeAlternationThreshold) {
    return {
      isSuspicious: true,
      reason: `Detected potential win-trading alternation pattern (${consecutiveAlternatingWins} consecutive alternating wins).`,
    };
  }
  return { isSuspicious: false, reason: null };
}

module.exports = {
  DEFAULT_XP_LEVELS,
  DEFAULT_XP_H2H_RULES,
  calculatePerformanceBonus,
  calculateLevelProgress,
  evaluateMatchOutcome,
  sortH2hStandings,
  detectSuspiciousMatchup,
};
