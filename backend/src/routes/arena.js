const express = require('express');
const crypto = require('crypto');
const { z } = require('zod');
const prisma = require('../config/prisma');
const { authenticate } = require('../middleware/auth');
const { AppError } = require('../middleware/errorHandler');
const { getUserXpSummary, awardArenaMatchXp } = require('../services/xpH2hService');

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
const QUESTION_COUNT = 10;
const MAX_PLAYERS = 4;

function getArenaRankInfo(lifetimeXp) {
  const xp = Math.max(0, lifetimeXp || 0);
  let current = ARENA_RANKS[0];
  let next = null;
  for (let i = 0; i < ARENA_RANKS.length; i++) {
    if (xp >= ARENA_RANKS[i].minXp) {
      current = ARENA_RANKS[i];
      next = ARENA_RANKS[i + 1] || null;
    } else break;
  }
  const span = next ? Math.max(1, next.minXp - current.minXp) : 1;
  const pct = next ? Math.min(1, Math.max(0, (xp - current.minXp) / span)) : 1;
  return {
    level: current.level, name: current.name, nameAr: current.nameAr,
    sublevel: SUBLEVELS[Math.min(4, Math.floor(pct * 5))],
    lifetimeXp: xp, nextRank: next, xpToNext: next ? Math.max(0, next.minXp - xp) : 0,
    progressPct: Math.round(pct * 1000) / 1000,
  };
}

function shuffle(items) {
  const copy = [...items];
  for (let i = copy.length - 1; i > 0; i--) {
    const j = crypto.randomInt(i + 1);
    [copy[i], copy[j]] = [copy[j], copy[i]];
  }
  return copy;
}

function serializeMatch(match, participant, includeAnswers = true) {
  const answers = includeAnswers ? participant.answers || [] : [];
  const answerMap = new Map(answers.map((a) => [a.questionId, a]));
  const questions = (match.questions || []).map((q) => ({
    id: q.id,
    questionId: q.questionId,
    position: q.position,
    type: q.category,
    typeAr: q.categoryAr,
    question: q.question,
    questionAr: q.questionAr,
    options: q.options,
    maxPoints: q.maxPoints,
    answered: answerMap.has(q.id) ? {
      selectedIndex: answerMap.get(q.id).selectedIndex,
      ...(participant.status === 'FINISHED' || match.status === 'COMPLETED'
        ? {
            isCorrect: answerMap.get(q.id).isCorrect,
            pointsEarned: answerMap.get(q.id).pointsEarned,
          }
        : {}),
    } : null,
  }));
  return {
    id: match.id, code: match.code, mode: match.mode, status: match.status,
    challengePoints: participant.score || 0,
    answeredCount: answers.length,
    totalChallenges: match.questions?.length || QUESTION_COUNT,
    maxPlayers: match.maxPlayers,
    participants: (match.participants || []).map((p) => ({
      userId: p.userId, status: p.status, score: p.score, correctCount: p.correctCount,
      xpAwarded: p.xpAwarded,
    })),
    challenges: questions,
  };
}

async function loadMatchForUser(matchId, userId) {
  const match = await prisma.arenaMatch.findUnique({
    where: { id: matchId },
    include: {
      questions: { orderBy: { position: 'asc' } },
      participants: { include: { answers: true } },
    },
  });
  if (!match) throw new AppError('Arena match not found.', 404, 'MATCH_NOT_FOUND');
  const participant = match.participants.find((p) => p.userId === userId);
  if (!participant) throw new AppError('You are not a participant in this match.', 403, 'NOT_A_MATCH_PARTICIPANT');
  return { match, participant };
}

async function awardCompletedParticipant(matchId, participantId, userId, score) {
  const xpAmount = Math.round(20 + (Math.max(0, score) / (QUESTION_COUNT * 150)) * 80);
  const result = await awardArenaMatchXp({
    userId, matchId, xpAmount,
    description: `Arena ${matchId} completion (${score} points)`,
  });
  await prisma.arenaRewardJob.updateMany({
    where: { matchId, participantId, status: { not: 'AWARDED' } },
    data: { status: 'AWARDED', processedAt: new Date(), attempts: { increment: 1 } },
  });
  await prisma.arenaParticipant.update({
    where: { id: participantId },
    data: { xpAwarded: result.amount },
  });
  return result.amount;
}

router.get('/home', authenticate, async (req, res, next) => {
  try {
    const summary = await getUserXpSummary(req.user.id);
    const rankInfo = getArenaRankInfo(summary.profile.lifetimeXp);
    const topProfiles = await prisma.userXpProfile.findMany({ orderBy: { lifetimeXp: 'desc' }, take: 5 });
    const users = await prisma.user.findMany({
      where: { id: { in: topProfiles.map((p) => p.userId) } },
      select: { id: true, profile: { select: { fullName: true, avatarUrl: true } } },
    });
    const uMap = new Map(users.map((u) => [u.id, u]));
    res.json({ success: true, data: {
      season: summary.activeSeason, rankInfo, seasonXp: summary.profile.seasonXp,
      arenaRating: 1000 + summary.profile.totalH2hWins * 25 - summary.profile.totalH2hLosses * 10,
      dailyChallenges: [
        { id: 'dc-1', title: 'Play 1 Arena Match', titleAr: 'العب مباراة أرينا واحدة', rewardXp: 50 },
        { id: 'dc-2', title: 'Score 300+ Challenge Points', titleAr: 'احصل على 300+ نقطة تحدي', rewardXp: 75 },
      ],
      leaderboardPreview: topProfiles.map((p, i) => ({
        rank: i + 1, userId: p.userId, lifetimeXp: p.lifetimeXp,
        rankInfo: getArenaRankInfo(p.lifetimeXp), user: uMap.get(p.userId) || null,
      })),
    } });
  } catch (err) { next(err); }
});

async function tryJoinQueue(userId, mode) {
  const candidates = await prisma.arenaMatch.findMany({
    where: {
      mode,
      status: 'WAITING',
      hostUserId: { not: userId },
      expiresAt: { gt: new Date() },
    },
    orderBy: { createdAt: 'asc' },
    take: 10,
    select: { id: true },
  });

  for (const candidate of candidates) {
    try {
      const joined = await prisma.$transaction(async (tx) => {
        await tx.$queryRaw`SELECT id FROM arena_matches WHERE id = ${candidate.id} FOR UPDATE`;
        const current = await tx.arenaMatch.findUnique({ where: { id: candidate.id } });
        if (!current || current.status !== 'WAITING' || (current.expiresAt && current.expiresAt <= new Date())) return null;
        const existing = await tx.arenaParticipant.findUnique({
          where: { matchId_userId: { matchId: current.id, userId } },
        });
        if (existing) return null;
        const count = await tx.arenaParticipant.count({
          where: { matchId: current.id, status: { not: 'LEFT' } },
        });
        if (count >= current.maxPlayers) return null;

        await tx.arenaParticipant.create({
          data: { id: crypto.randomUUID(), matchId: current.id, userId, status: 'JOINED' },
        });
        if (count + 1 >= 2) {
          await tx.arenaMatch.update({
            where: { id: current.id },
            data: { status: 'ACTIVE', startedAt: new Date() },
          });
        }
        return tx.arenaMatch.findUnique({
          where: { id: current.id },
          include: {
            questions: { orderBy: { position: 'asc' } },
            participants: { include: { answers: true } },
          },
        });
      });

      if (joined) {
        const participant = joined.participants.find((p) => p.userId === userId);
        return { match: joined, participant };
      }
    } catch (err) {
      if (err.code !== 'P2034' && err.code !== 'P2002') throw err;
    }
  }
  return null;
}

async function createOrJoinQueuedMatch({ userId, mode, maxPlayers, selected }) {
  return prisma.$transaction(async (tx) => {
    // Serialize queue decisions per mode so simultaneous requests cannot create parallel empty rooms.
    await tx.$queryRaw`SELECT pg_advisory_xact_lock(hashtext(${`arena-queue:${mode}`}))`;

    const candidates = await tx.arenaMatch.findMany({
      where: {
        mode,
        status: 'WAITING',
        hostUserId: { not: userId },
        expiresAt: { gt: new Date() },
      },
      orderBy: { createdAt: 'asc' },
      take: 10,
      select: { id: true },
    });

    for (const candidate of candidates) {
      await tx.$queryRaw`SELECT id FROM arena_matches WHERE id = ${candidate.id} FOR UPDATE`;
      const current = await tx.arenaMatch.findUnique({ where: { id: candidate.id } });
      if (!current || current.status !== 'WAITING' || (current.expiresAt && current.expiresAt <= new Date())) continue;
      const existing = await tx.arenaParticipant.findUnique({
        where: { matchId_userId: { matchId: current.id, userId } },
      });
      if (existing) continue;
      const count = await tx.arenaParticipant.count({
        where: { matchId: current.id, status: { not: 'LEFT' } },
      });
      if (count >= current.maxPlayers) continue;

      await tx.arenaParticipant.create({
        data: { id: crypto.randomUUID(), matchId: current.id, userId, status: 'JOINED' },
      });
      if (count + 1 >= 2) {
        await tx.arenaMatch.update({
          where: { id: current.id },
          data: { status: 'ACTIVE', startedAt: new Date() },
        });
      }
      const match = await tx.arenaMatch.findUnique({
        where: { id: current.id },
        include: { questions: { orderBy: { position: 'asc' } }, participants: { include: { answers: true } } },
      });
      return { match, created: false };
    }

    const matchId = crypto.randomUUID();
    await tx.arenaMatch.create({
      data: {
        id: matchId, mode, status: 'WAITING', hostUserId: userId,
        maxPlayers, questionCount: QUESTION_COUNT,
        expiresAt: new Date(Date.now() + 15 * 60 * 1000),
      },
    });
    await tx.arenaParticipant.create({
      data: { id: crypto.randomUUID(), matchId, userId, status: 'JOINED' },
    });
    await tx.arenaMatchQuestion.createMany({
      data: selected.map((q, position) => ({
        id: crypto.randomUUID(), matchId, questionId: q.id, position,
        questionVersion: q.version, category: q.category, categoryAr: q.categoryAr,
        question: q.question, questionAr: q.questionAr, options: q.options,
        correctIndex: q.correctIndex, difficulty: q.difficulty, maxPoints: 100,
      })),
    });
    const match = await tx.arenaMatch.findUnique({
      where: { id: matchId },
      include: { questions: { orderBy: { position: 'asc' } }, participants: { include: { answers: true } } },
    });
    return { match, created: true };
  });
}

async function createMatch(req, res, next, mode) {
  try {
    const input = z.object({
      maxPlayers: z.number().int().min(2).max(MAX_PLAYERS).optional().default(MAX_PLAYERS),
    }).parse(req.body || {});

    const bank = await prisma.arenaQuestion.findMany({
      where: { status: 'PUBLISHED' },
      select: {
        id: true, code: true, category: true, categoryAr: true, question: true,
        questionAr: true, options: true, correctIndex: true, difficulty: true, version: true,
      },
    });
    if (bank.length < QUESTION_COUNT) {
      throw new AppError(
        `Arena needs at least ${QUESTION_COUNT} published questions; currently ${bank.length} are available.`,
        503, 'ARENA_QUESTION_BANK_INSUFFICIENT'
      );
    }
    const selected = shuffle(bank).slice(0, QUESTION_COUNT);
    const code = mode === 'PRIVATE' ? crypto.randomBytes(4).toString('hex').toUpperCase() : null;
    if (mode === 'QUICK' || mode === 'RANKED') {
      const queued = await createOrJoinQueuedMatch({
        userId: req.user.id, mode, maxPlayers: input.maxPlayers, selected,
      });
      const participant = queued.match.participants.find((p) => p.userId === req.user.id);
      return res.status(queued.created ? 201 : 200).json({
        success: true, data: serializeMatch(queued.match, participant),
        matchmaking: queued.created ? 'WAITING' : 'JOINED',
      });
    }

    const matchId = crypto.randomUUID();
    const participantId = crypto.randomUUID();
    const match = await prisma.$transaction(async (tx) => {
      await tx.arenaMatch.create({
        data: {
          id: matchId, code, mode, status: 'WAITING', hostUserId: req.user.id,
          maxPlayers: input.maxPlayers, questionCount: QUESTION_COUNT,
          expiresAt: new Date(Date.now() + 15 * 60 * 1000),
        },
      });
      await tx.arenaParticipant.create({
        data: { id: participantId, matchId, userId: req.user.id, status: 'JOINED' },
      });
      await tx.arenaMatchQuestion.createMany({
        data: selected.map((q, position) => ({
          id: crypto.randomUUID(), matchId, questionId: q.id, position,
          questionVersion: q.version, category: q.category, categoryAr: q.categoryAr,
          question: q.question, questionAr: q.questionAr, options: q.options,
          correctIndex: q.correctIndex, difficulty: q.difficulty, maxPoints: 100,
        })),
      });
      return tx.arenaMatch.findUnique({
        where: { id: matchId },
        include: { questions: { orderBy: { position: 'asc' } }, participants: { include: { answers: true } } },
      });
    });
    const participant = match.participants[0];
    res.status(201).json({ success: true, data: serializeMatch(match, participant) });
  } catch (err) { next(err); }
}

router.post('/matches/quick', authenticate, (req, res, next) => createMatch(req, res, next, 'QUICK'));
router.post('/matches/ranked', authenticate, (req, res, next) => createMatch(req, res, next, 'RANKED'));
router.post('/matches/private', authenticate, (req, res, next) => createMatch(req, res, next, 'PRIVATE'));

router.post('/matches/join', authenticate, async (req, res, next) => {
  try {
    const { code } = z.object({ code: z.string().trim().min(4).max(16) }).parse(req.body);
    const found = await prisma.arenaMatch.findUnique({ where: { code } });
    if (!found) throw new AppError('Room not found or no longer accepting players.', 404, 'ROOM_NOT_AVAILABLE');

    const updated = await prisma.$transaction(async (tx) => {
      await tx.$queryRaw`SELECT id FROM arena_matches WHERE id = ${found.id} FOR UPDATE`;
      const match = await tx.arenaMatch.findUnique({ where: { id: found.id } });
      if (!match || match.status !== 'WAITING' || (match.expiresAt && match.expiresAt <= new Date())) {
        throw new AppError('Room not found or no longer accepting players.', 404, 'ROOM_NOT_AVAILABLE');
      }

      let participant = await tx.arenaParticipant.findUnique({
        where: { matchId_userId: { matchId: match.id, userId: req.user.id } },
      });
      if (!participant) {
        const count = await tx.arenaParticipant.count({
          where: { matchId: match.id, status: { not: 'LEFT' } },
        });
        if (count >= match.maxPlayers) throw new AppError('This room is full.', 409, 'ROOM_FULL');
        participant = await tx.arenaParticipant.create({
          data: { id: crypto.randomUUID(), matchId: match.id, userId: req.user.id, status: 'JOINED' },
        });
        if (count + 1 >= 2) {
          await tx.arenaMatch.update({
            where: { id: match.id },
            data: { status: 'ACTIVE', startedAt: new Date() },
          });
        }
      }
      return tx.arenaMatch.findUnique({
        where: { id: match.id },
        include: { questions: { orderBy: { position: 'asc' } }, participants: { include: { answers: true } } },
      });
    }, { isolationLevel: 'Serializable' });

    const participant = updated.participants.find((p) => p.userId === req.user.id);
    res.json({ success: true, data: serializeMatch(updated, participant) });
  } catch (err) {
    if (err && err.code === 'P2002') return next(new AppError('You have already joined this room.', 409, 'DUPLICATE_PARTICIPANT'));
    next(err);
  }
});

router.get('/matches/:matchId', authenticate, async (req, res, next) => {
  try {
    const { match, participant } = await loadMatchForUser(req.params.matchId, req.user.id);
    res.json({ success: true, data: serializeMatch(match, participant) });
  } catch (err) { next(err); }
});

router.post('/matches/:matchId/answers', authenticate, async (req, res, next) => {
  try {
    const { challengeId, selectedIndex, answerTimeMs = 0 } = z.object({
      challengeId: z.string().min(1),
      selectedIndex: z.number().int().min(0).max(3),
      answerTimeMs: z.number().int().min(0).max(120000).optional(),
    }).parse(req.body);
    const { match, participant } = await loadMatchForUser(req.params.matchId, req.user.id);
    if (match.status !== 'ACTIVE') throw new AppError('Match is not active.', 409, 'MATCH_NOT_ACTIVE');
    if (participant.status === 'FINISHED' || participant.status === 'LEFT') {
      throw new AppError('You have already finished this match.', 409, 'MATCH_ALREADY_FINISHED');
    }
    const question = match.questions.find((q) => q.id === challengeId || q.questionId === challengeId);
    if (!question) throw new AppError('Question not found in this match.', 404, 'CHALLENGE_NOT_FOUND');
    const isCorrect = selectedIndex === question.correctIndex;
    const points = isCorrect ? question.maxPoints : 0;
    const answerId = crypto.randomUUID();

    await prisma.$transaction(async (tx) => {
      await tx.arenaAnswer.create({
        data: {
          id: answerId, matchId: match.id, participantId: participant.id,
          questionId: question.id, selectedIndex, isCorrect, pointsEarned: points,
          answerTimeMs: answerTimeMs || 0,
        },
      });
      await tx.arenaParticipant.update({
        where: { id: participant.id },
        data: {
          score: { increment: points },
          correctCount: { increment: isCorrect ? 1 : 0 },
          totalAnswerMs: { increment: answerTimeMs || 0 },
        },
      });
      const answeredCount = await tx.arenaAnswer.count({ where: { participantId: participant.id } });
      if (answeredCount === match.questions.length) {
        await tx.arenaParticipant.update({
          where: { id: participant.id },
          data: { status: 'FINISHED', finishedAt: new Date() },
        });
        await tx.arenaRewardJob.upsert({
          where: { matchId_participantId: { matchId: match.id, participantId: participant.id } },
          create: {
            id: crypto.randomUUID(), matchId: match.id, participantId: participant.id,
            userId: req.user.id, idempotencyKey: `arena:${match.id}:${req.user.id}:completion`,
            xpAmount: Math.round(20 + ((participant.score + points) / (QUESTION_COUNT * 150)) * 80),
            status: 'PENDING',
          },
          update: {},
        });
      }
    });

    const refreshed = await loadMatchForUser(match.id, req.user.id);
    let xpAwarded = 0;
    if (refreshed.participant.status === 'FINISHED') {
      const job = await prisma.arenaRewardJob.findUnique({
        where: { matchId_participantId: { matchId: match.id, participantId: participant.id } },
      });
      if (job && job.status !== 'AWARDED') {
        xpAwarded = await awardCompletedParticipant(match.id, participant.id, req.user.id, refreshed.participant.score);
      } else if (job) xpAwarded = job.xpAmount;
    }

    const finishedCount = await prisma.arenaParticipant.count({
      where: { matchId: match.id, status: 'FINISHED' },
    });
    const participantCount = await prisma.arenaParticipant.count({
      where: { matchId: match.id, status: { not: 'LEFT' } },
    });
    if (finishedCount === participantCount && participantCount >= 2) {
      await prisma.arenaMatch.updateMany({
        where: { id: match.id, status: 'ACTIVE' },
        data: { status: 'COMPLETED', completedAt: new Date() },
      });
    }

    const finalState = await loadMatchForUser(match.id, req.user.id);
    res.json({
      success: true,
      data: {
        ...(finalState.participant.status === 'FINISHED' || finalState.match.status === 'COMPLETED'
          ? { isCorrect, pointsEarned: points }
          : {}),
        xpAwarded,
        match: serializeMatch(finalState.match, finalState.participant),
      },
    });
  } catch (err) {
    if (err && err.code === 'P2002') return next(new AppError('Question already answered.', 409, 'DUPLICATE_ANSWER'));
    next(err);
  }
});

router.get('/leaderboards/global', authenticate, async (req, res, next) => {
  try {
    const profiles = await prisma.userXpProfile.findMany({ orderBy: { lifetimeXp: 'desc' }, take: 100 });
    const users = await prisma.user.findMany({
      where: { id: { in: profiles.map((p) => p.userId) } },
      select: { id: true, profile: { select: { fullName: true, avatarUrl: true } } },
    });
    const uMap = new Map(users.map((u) => [u.id, u]));
    res.json({ success: true, data: profiles.map((p, i) => ({
      rank: i + 1, userId: p.userId, lifetimeXp: p.lifetimeXp, seasonXp: p.seasonXp,
      rankInfo: getArenaRankInfo(p.lifetimeXp), user: uMap.get(p.userId) || null,
      isCurrentUser: p.userId === req.user.id,
    })) });
  } catch (err) { next(err); }
});

module.exports = router;
