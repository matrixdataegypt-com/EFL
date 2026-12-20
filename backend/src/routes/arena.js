const express = require('express');
const crypto = require('crypto');
const { z } = require('zod');
const prisma = require('../config/prisma');
const { authenticate } = require('../middleware/auth');
const { AppError } = require('../middleware/errorHandler');
const { getUserXpSummary } = require('../services/xpH2hService');

const router = express.Router();

const ARENA_RANKS = [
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

const SUBLEVELS = ['I', 'II', 'III', 'IV', 'V'];

function getArenaRankInfo(lifetimeXp) {
  const xp = Math.max(0, lifetimeXp || 0);
  let current = ARENA_RANKS[0];
  let next = null;
  for (let i = 0; i < ARENA_RANKS.length; i++) {
    if (xp >= ARENA_RANKS[i].minXp) {
      current = ARENA_RANKS[i];
      next = ARENA_RANKS[i + 1] || null;
    } else {
      break;
    }
  }
  const span = next ? Math.max(1, next.minXp - current.minXp) : 1;
  const pct = next ? Math.min(1, Math.max(0, (xp - current.minXp) / span)) : 1;
  const subIdx = Math.min(4, Math.floor(pct * 5));
  return {
    level: current.level,
    name: current.name,
    nameAr: current.nameAr,
    sublevel: SUBLEVELS[subIdx],
    lifetimeXp: xp,
    nextRank: next,
    xpToNext: next ? Math.max(0, next.minXp - xp) : 0,
    progressPct: Math.round(pct * 1000) / 1000,
  };
}

const CHALLENGE_BANK = [
  {
    id: 'ch-iq-1',
    type: 'Football IQ',
    typeAr: 'ذكاء كروي',
    question: 'Which club has won the most Egyptian Premier League titles?',
    questionAr: 'أي نادي فاز بأكبر عدد من ألقاب الدوري المصري الممتاز؟',
    options: ['Al Ahly', 'Zamalek', 'Ismaily', 'Pyramids'],
    correctIndex: 0,
    maxPoints: 100,
  },
  {
    id: 'ch-pred-1',
    type: 'Match Predictor',
    typeAr: 'توقع المباراة',
    question: 'In EFL Fantasy, how many points does a Defender earn for a Clean Sheet (60+ mins)?',
    questionAr: 'في فانتازي EFL، كم نقطة يحصل عليها المدافع عند الخروج بشباك نظيفة (60+ دقيقة)؟',
    options: ['2 pts', '4 pts', '5 pts', '6 pts'],
    correctIndex: 1,
    maxPoints: 100,
  },
  {
    id: 'ch-tac-1',
    type: 'Tactical Master',
    typeAr: 'المدير التكتيكي',
    question: 'Which formation allows 5 Midfielders and 1 Forward in EFL Starting XI?',
    questionAr: 'أي خطة تسمح بوجود 5 لاعبي وسط ومهاجم واحد في التشكيل الأساسي؟',
    options: ['3-4-3', '4-4-2', '4-5-1', '5-3-2'],
    correctIndex: 2,
    maxPoints: 100,
  },
  {
    id: 'ch-who-1',
    type: 'Who Am I?',
    typeAr: 'من أنا؟',
    question: 'I am the maximum number of players you can pick from a single Egyptian Premier League club.',
    questionAr: 'أنا الحد الأقصى لعدد اللاعبين المسموح باختيارهم من نفس النادي في تشكيلتك.',
    options: ['2 Players', '3 Players', '4 Players', '5 Players'],
    correctIndex: 1,
    maxPoints: 100,
  },
  {
    id: 'ch-live-1',
    type: 'Live Decisions',
    typeAr: 'قرارات مباشرة',
    question: 'Your Captain did not play any minutes this Gameweek. Who gets the 2x multiplier?',
    questionAr: 'لم يشارك الكابتن في هذه الجولة. من يحصل على مضاعف النقاط 2x؟',
    options: ['No one', 'Top scorer', 'Vice-Captain', 'Goalkeeper'],
    correctIndex: 2,
    maxPoints: 100,
  },
];

// In-memory active Arena matches (server-authoritative for answers & timing)
const activeMatches = new Map();

router.get('/home', authenticate, async (req, res, next) => {
  try {
    const summary = await getUserXpSummary(req.user.id);
    const rankInfo = getArenaRankInfo(summary.profile.lifetimeXp);
    const topProfiles = await prisma.userXpProfile.findMany({
      orderBy: { lifetimeXp: 'desc' },
      take: 5,
    });
    const users = await prisma.user.findMany({
      where: { id: { in: topProfiles.map((p) => p.userId) } },
      select: {
        id: true,
        profile: { select: { fullName: true, avatarUrl: true } },
      },
    });
    const uMap = new Map(users.map((u) => [u.id, u]));

    res.json({
      success: true,
      data: {
        season: summary.activeSeason,
        rankInfo,
        seasonXp: summary.profile.seasonXp,
        arenaRating: 1000 + summary.profile.totalH2hWins * 25 - summary.profile.totalH2hLosses * 10,
        dailyChallenges: [
          { id: 'dc-1', title: 'Play 1 Arena Match', titleAr: 'العب مباراة أرينا واحدة', rewardXp: 50 },
          { id: 'dc-2', title: 'Score 300+ Challenge Points', titleAr: 'احصل على 300+ نقطة تحدي', rewardXp: 75 },
        ],
        leaderboardPreview: topProfiles.map((p, i) => ({
          rank: i + 1,
          userId: p.userId,
          lifetimeXp: p.lifetimeXp,
          rankInfo: getArenaRankInfo(p.lifetimeXp),
          user: uMap.get(p.userId) || null,
        })),
      },
    });
  } catch (err) {
    next(err);
  }
});

function createArenaMatch(userId, mode) {
  const matchId = crypto.randomUUID();
  const match = {
    id: matchId,
    userId,
    mode,
    status: 'IN_PROGRESS',
    challenges: CHALLENGE_BANK,
    answers: {},
    challengePoints: 0,
    createdAt: new Date().toISOString(),
  };
  activeMatches.set(matchId, match);
  return match;
}

function sanitizeMatchForClient(match) {
  return {
    id: match.id,
    mode: match.mode,
    status: match.status,
    challengePoints: match.challengePoints,
    answeredCount: Object.keys(match.answers).length,
    totalChallenges: match.challenges.length,
    challenges: match.challenges.map((c) => ({
      id: c.id,
      type: c.type,
      typeAr: c.typeAr,
      question: c.question,
      questionAr: c.questionAr,
      options: c.options,
      maxPoints: c.maxPoints,
      answered: match.answers[c.id] || null,
    })),
  };
}

router.post('/matches/quick', authenticate, async (req, res) => {
  const match = createArenaMatch(req.user.id, 'QUICK');
  res.status(201).json({ success: true, data: sanitizeMatchForClient(match) });
});

router.post('/matches/ranked', authenticate, async (req, res) => {
  const match = createArenaMatch(req.user.id, 'RANKED');
  res.status(201).json({ success: true, data: sanitizeMatchForClient(match) });
});

router.get('/matches/:matchId', authenticate, async (req, res, next) => {
  try {
    const match = activeMatches.get(req.params.matchId);
    if (!match || match.userId !== req.user.id) {
      throw new AppError('Arena match not found.', 404, 'MATCH_NOT_FOUND');
    }
    res.json({ success: true, data: sanitizeMatchForClient(match) });
  } catch (err) {
    next(err);
  }
});

router.post('/matches/:matchId/answers', authenticate, async (req, res, next) => {
  try {
    const match = activeMatches.get(req.params.matchId);
    if (!match || match.userId !== req.user.id) {
      throw new AppError('Arena match not found.', 404, 'MATCH_NOT_FOUND');
    }
    const { challengeId, selectedIndex } = z
      .object({
        challengeId: z.string(),
        selectedIndex: z.number().int().min(0).max(3),
      })
      .parse(req.body);

    if (match.answers[challengeId]) {
      throw new AppError('Challenge already answered.', 409, 'DUPLICATE_ANSWER');
    }

    const ch = match.challenges.find((c) => c.id === challengeId);
    if (!ch) throw new AppError('Challenge not found.', 404, 'CHALLENGE_NOT_FOUND');

    const isCorrect = selectedIndex === ch.correctIndex;
    const points = isCorrect ? ch.maxPoints : 0;
    match.answers[challengeId] = { selectedIndex, isCorrect, points, correctIndex: ch.correctIndex };
    match.challengePoints += points;

    let xpAwarded = 0;
    if (Object.keys(match.answers).length === match.challenges.length && match.status !== 'COMPLETED') {
      match.status = 'COMPLETED';
      xpAwarded = Math.round(20 + (match.challengePoints / 500) * 80);

      await prisma.$transaction(async (tx) => {
        const key = `arena:${match.id}:${req.user.id}`;
        const existingTx = await tx.xpTransaction.findUnique({ where: { idempotencyKey: key } });
        if (!existingTx) {
          await tx.xpTransaction.create({
            data: {
              userId: req.user.id,
              amount: xpAwarded,
              type: 'MATCH_RESULT',
              category: 'LIFETIME_AND_SEASON',
              seasonNumber: 2026,
              referenceType: 'ARENA_MATCH',
              referenceId: match.id,
              idempotencyKey: key,
              description: `Arena ${match.mode} Match (${match.challengePoints}/500 pts)`,
            },
          });
          await tx.userXpProfile.upsert({
            where: { userId: req.user.id },
            create: {
              userId: req.user.id,
              lifetimeXp: xpAwarded,
              seasonXp: xpAwarded,
              seasonNumber: 2026,
            },
            update: {
              lifetimeXp: { increment: xpAwarded },
              seasonXp: { increment: xpAwarded },
            },
          });
        }
      });
    }

    res.json({
      success: true,
      data: {
        isCorrect,
        pointsEarned: points,
        xpAwarded,
        match: sanitizeMatchForClient(match),
      },
    });
  } catch (err) {
    next(err);
  }
});

router.get('/leaderboards/global', authenticate, async (req, res, next) => {
  try {
    const profiles = await prisma.userXpProfile.findMany({
      orderBy: { lifetimeXp: 'desc' },
      take: 100,
    });
    const users = await prisma.user.findMany({
      where: { id: { in: profiles.map((p) => p.userId) } },
      select: {
        id: true,
        profile: { select: { fullName: true, avatarUrl: true } },
      },
    });
    const uMap = new Map(users.map((u) => [u.id, u]));
    res.json({
      success: true,
      data: profiles.map((p, i) => ({
        rank: i + 1,
        userId: p.userId,
        lifetimeXp: p.lifetimeXp,
        seasonXp: p.seasonXp,
        rankInfo: getArenaRankInfo(p.lifetimeXp),
        user: uMap.get(p.userId) || null,
        isCurrentUser: p.userId === req.user.id,
      })),
    });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
