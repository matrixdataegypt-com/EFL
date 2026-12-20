const test = require('node:test');
const assert = require('node:assert/strict');
const {
  DEFAULT_XP_LEVELS,
  calculatePerformanceBonus,
  calculateLevelProgress,
  evaluateMatchOutcome,
  sortH2hStandings,
  detectSuspiciousMatchup,
} = require('../src/services/xpH2hEngine');

test('calculates performance bonus tiers accurately', () => {
  assert.equal(calculatePerformanceBonus(0), 0);
  assert.equal(calculatePerformanceBonus(9), 0);
  assert.equal(calculatePerformanceBonus(10), 10);
  assert.equal(calculatePerformanceBonus(19), 10);
  assert.equal(calculatePerformanceBonus(25), 20);
  assert.equal(calculatePerformanceBonus(35), 30);
  assert.equal(calculatePerformanceBonus(45), 40);
  assert.equal(calculatePerformanceBonus(50), 50);
  assert.equal(calculatePerformanceBonus(82), 50);
});

test('evaluates Win, Draw, Loss XP and H2H League Points', () => {
  const win = evaluateMatchOutcome({
    playerAId: 'u1',
    playerBId: 'u2',
    teamAFantasyPoints: 75,
    teamBFantasyPoints: 52,
  });
  assert.equal(win.winnerId, 'u1');
  assert.equal(win.isDraw, false);
  assert.equal(win.h2hPointsA, 3);
  assert.equal(win.h2hPointsB, 0);
  assert.equal(win.resultXpA, 100);
  assert.equal(win.resultXpB, 20);
  assert.equal(win.bonusXpA, 20); // diff = 23
  assert.equal(win.bonusXpB, 0);

  const draw = evaluateMatchOutcome({
    playerAId: 'u1',
    playerBId: 'u2',
    teamAFantasyPoints: 60,
    teamBFantasyPoints: 60,
  });
  assert.equal(draw.isDraw, true);
  assert.equal(draw.h2hPointsA, 1);
  assert.equal(draw.h2hPointsB, 1);
  assert.equal(draw.resultXpA, 50);
  assert.equal(draw.resultXpB, 50);
  assert.equal(draw.bonusXpA, 0);
});

test('rejects self-matches', () => {
  assert.throws(
    () =>
      evaluateMatchOutcome({
        playerAId: 'u1',
        playerBId: 'u1',
        teamAFantasyPoints: 50,
        teamBFantasyPoints: 40,
      }),
    /Self-matches are not allowed/
  );
});

test('calculates 9-level progression and max level', () => {
  assert.equal(DEFAULT_XP_LEVELS.length, 9);
  const lvl1 = calculateLevelProgress(100);
  assert.equal(lvl1.currentLevel, 1);
  assert.equal(lvl1.levelName, 'Beginner');
  assert.equal(lvl1.xpToNext, 150);

  const lvl9 = calculateLevelProgress(20000);
  assert.equal(lvl9.currentLevel, 9);
  assert.equal(lvl9.levelName, 'EFL Icon');
  assert.equal(lvl9.isMaxLevel, true);
  assert.equal(lvl9.progressPct, 1);
});

test('sorts H2H standings with tie-breakers (points -> diff -> total -> wins)', () => {
  const sorted = sortH2hStandings([
    { userId: 'a', h2hPoints: 9, pointsDiff: 10, fantasyPointsFor: 200, wins: 3 },
    { userId: 'b', h2hPoints: 9, pointsDiff: 15, fantasyPointsFor: 190, wins: 3 },
    { userId: 'c', h2hPoints: 9, pointsDiff: 15, fantasyPointsFor: 210, wins: 3 },
  ]);
  assert.deepEqual(
    sorted.map((s) => s.userId),
    ['c', 'b', 'a']
  );
});

test('detects suspicious repeated matchups and win-trading', () => {
  assert.equal(detectSuspiciousMatchup({ matchCountBetweenPair: 2 }).isSuspicious, false);
  assert.equal(detectSuspiciousMatchup({ matchCountBetweenPair: 5 }).isSuspicious, true);
  assert.equal(detectSuspiciousMatchup({ consecutiveAlternatingWins: 4 }).isSuspicious, true);
});
