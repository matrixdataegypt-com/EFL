const test = require('node:test');
const assert = require('node:assert/strict');
const {
  calculatePlayerPoints,
  validateSquad,
  validateFormation,
  calculateTeamGameweekPoints,
  calculateTransferCost,
} = require('../src/services/scoringEngine');

test('calculates MID points with goal, assist, clean sheet, and 60+ minutes', () => {
  const result = calculatePlayerPoints('MID', {
    minutes: 90,
    goals: 1,
    assists: 1,
    cleanSheet: true,
    bonusPoints: 3,
  });
  // 2 (min) + 5 (goal) + 3 (assist) + 1 (CS) + 3 (BPS) = 14
  assert.equal(result.totalPoints, 14);
});

test('calculates DEF points with clean sheet, yellow card, and goals conceded', () => {
  const result = calculatePlayerPoints('DEF', {
    minutes: 90,
    goalsConceded: 2,
    yellowCards: 1,
  });
  // 2 (min) - 1 (2 GC) - 1 (YC) = 0
  assert.equal(result.totalPoints, 0);
});

test('calculates GK points with saves and penalty save', () => {
  const result = calculatePlayerPoints('GK', {
    minutes: 90,
    cleanSheet: true,
    saves: 6,
    penaltiesSaved: 1,
  });
  // 2 (min) + 4 (CS) + 2 (6 saves) + 5 (pen save) = 13
  assert.equal(result.totalPoints, 13);
});

test('validates 15-player squad budget, positions, and max 3 per club', () => {
  const mk = (id, pos, club, price) => ({ id, position: pos, clubId: club, price });
  const squad = [
    mk('g1', 'GK', 'c1', 5.0),
    mk('g2', 'GK', 'c2', 4.5),
    mk('d1', 'DEF', 'c1', 5.5),
    mk('d2', 'DEF', 'c2', 5.0),
    mk('d3', 'DEF', 'c3', 5.0),
    mk('d4', 'DEF', 'c4', 4.5),
    mk('d5', 'DEF', 'c5', 4.5),
    mk('m1', 'MID', 'c1', 9.0),
    mk('m2', 'MID', 'c2', 8.5),
    mk('m3', 'MID', 'c3', 7.0),
    mk('m4', 'MID', 'c4', 6.5),
    mk('m5', 'MID', 'c5', 5.5),
    mk('f1', 'FWD', 'c3', 8.5),
    mk('f2', 'FWD', 'c4', 7.5),
    mk('f3', 'FWD', 'c6', 6.5),
  ];
  const valid = validateSquad(squad);
  assert.equal(valid.valid, true);
  assert.equal(valid.errors.length, 0);
});

test('rejects squad with 4 players from same club', () => {
  const mk = (id, pos, club, price) => ({ id, position: pos, clubId: club, price });
  const squad = [
    mk('g1', 'GK', 'c1', 5.0),
    mk('g2', 'GK', 'c2', 4.5),
    mk('d1', 'DEF', 'c1', 5.5),
    mk('d2', 'DEF', 'c1', 5.0),
    mk('d3', 'DEF', 'c1', 5.0),
    mk('d4', 'DEF', 'c4', 4.5),
    mk('d5', 'DEF', 'c5', 4.5),
    mk('m1', 'MID', 'c2', 8.0),
    mk('m2', 'MID', 'c2', 7.5),
    mk('m3', 'MID', 'c3', 7.0),
    mk('m4', 'MID', 'c4', 6.5),
    mk('m5', 'MID', 'c5', 5.5),
    mk('f1', 'FWD', 'c3', 8.5),
    mk('f2', 'FWD', 'c4', 7.5),
    mk('f3', 'FWD', 'c6', 6.5),
  ];
  const result = validateSquad(squad);
  assert.equal(result.valid, false);
  assert.ok(result.errors.some((e) => e.includes('Maximum 3')));
});

test('validates starting XI formation', () => {
  const mk = (pos) => ({ position: pos });
  const xi = [
    mk('GK'),
    mk('DEF'), mk('DEF'), mk('DEF'),
    mk('MID'), mk('MID'), mk('MID'), mk('MID'),
    mk('FWD'), mk('FWD'), mk('FWD'),
  ];
  const res = validateFormation(xi);
  assert.equal(res.valid, true);
  assert.equal(res.formation, '3-4-3');
});

test('applies captain 2x, triple captain 3x, and vice-captain fallback', () => {
  const slots = [
    { playerId: 'p1', isStarting: true, basePoints: 12, minutes: 90 },
    { playerId: 'p2', isStarting: true, basePoints: 10, minutes: 90 },
    { playerId: 'b1', isStarting: false, basePoints: 6, minutes: 90 },
  ];
  const normal = calculateTeamGameweekPoints({
    slots,
    captainId: 'p1',
    viceCaptainId: 'p2',
  });
  assert.equal(normal.rawPoints, 34); // 12*2 + 10

  const tc = calculateTeamGameweekPoints({
    slots,
    captainId: 'p1',
    viceCaptainId: 'p2',
    activeChip: 'TRIPLE_CAPTAIN',
  });
  assert.equal(tc.rawPoints, 46); // 12*3 + 10

  const bb = calculateTeamGameweekPoints({
    slots,
    captainId: 'p1',
    viceCaptainId: 'p2',
    activeChip: 'BENCH_BOOST',
  });
  assert.equal(bb.rawPoints, 40); // 12*2 + 10 + 6

  const vcSlots = [
    { playerId: 'p1', isStarting: true, basePoints: 0, minutes: 0 },
    { playerId: 'p2', isStarting: true, basePoints: 10, minutes: 90 },
  ];
  const vc = calculateTeamGameweekPoints({
    slots: vcSlots,
    captainId: 'p1',
    viceCaptainId: 'p2',
  });
  assert.equal(vc.usedViceCaptain, true);
  assert.equal(vc.rawPoints, 20);
});

test('calculates transfer cost with free transfers and wildcard', () => {
  const normal = calculateTransferCost({ transferCount: 3, freeTransfers: 2 });
  assert.equal(normal.extraTransfers, 1);
  assert.equal(normal.pointCost, -4);
  assert.equal(normal.remainingFree, 0);

  const wc = calculateTransferCost({ transferCount: 5, freeTransfers: 1, isWildcard: true });
  assert.equal(wc.pointCost, 0);
  assert.equal(wc.remainingFree, 1);
});

test('enforces 120M EGP initial budget and rejects over-budget squad', () => {
  const mk = (id, pos, club, price) => ({ id, position: pos, clubId: club, price });
  const withinBudget = [
    mk('g1', 'GK', 'c1', 6.0),
    mk('g2', 'GK', 'c2', 5.5),
    mk('d1', 'DEF', 'c1', 7.0),
    mk('d2', 'DEF', 'c2', 7.0),
    mk('d3', 'DEF', 'c3', 7.0),
    mk('d4', 'DEF', 'c4', 6.5),
    mk('d5', 'DEF', 'c5', 6.0),
    mk('m1', 'MID', 'c1', 10.5),
    mk('m2', 'MID', 'c2', 10.0),
    mk('m3', 'MID', 'c3', 9.0),
    mk('m4', 'MID', 'c4', 8.5),
    mk('m5', 'MID', 'c5', 8.0),
    mk('f1', 'FWD', 'c3', 10.5),
    mk('f2', 'FWD', 'c4', 9.5),
    mk('f3', 'FWD', 'c6', 9.0),
  ];
  const ok = validateSquad(withinBudget);
  assert.equal(ok.valid, true);
  assert.equal(ok.totalCost, 120.0);
  assert.equal(ok.remainingBudget, 0.0);

  const overBudget = [...withinBudget.slice(0, 14), mk('f3', 'FWD', 'c6', 9.5)];
  const fail = validateSquad(overBudget);
  assert.equal(fail.valid, false);
  assert.ok(fail.errors.some((e) => e.includes('EGP') && e.includes('120.0M')));
});

test('calculates GK/DEF/FWD goals and penalties/cards accurately', () => {
  const defGoal = calculatePlayerPoints('DEF', { minutes: 90, goals: 1, cleanSheet: true });
  assert.equal(defGoal.totalPoints, 12); // 2 + 6 + 4
  const fwdGoal = calculatePlayerPoints('FWD', { minutes: 90, goals: 1, yellowCards: 1, ownGoals: 1 });
  assert.equal(fwdGoal.totalPoints, 3); // 2 + 4 - 1 - 2
});


test('does not award captain multiplier when both captain and vice-captain do not play', () => {
  const result = calculateTeamGameweekPoints({
    slots: [
      { playerId: 'captain', isStarting: true, basePoints: 0, minutes: 0 },
      { playerId: 'vice', isStarting: true, basePoints: 0, minutes: 0 },
      { playerId: 'other', isStarting: true, basePoints: 7, minutes: 90 },
    ],
    captainId: 'captain',
    viceCaptainId: 'vice',
  });

  assert.equal(result.activeCaptainId, null);
  assert.equal(result.usedViceCaptain, false);
  assert.equal(result.captainBonus, 0);
  assert.equal(result.rawPoints, 7);
});

test('does not award vice-captain fallback when the vice-captain is absent from slots', () => {
  const result = calculateTeamGameweekPoints({
    slots: [
      { playerId: 'captain', isStarting: true, basePoints: 0, minutes: 0 },
      { playerId: 'other', isStarting: true, basePoints: 8, minutes: 90 },
    ],
    captainId: 'captain',
    viceCaptainId: 'missing-vice',
  });

  assert.equal(result.activeCaptainId, null);
  assert.equal(result.usedViceCaptain, false);
  assert.equal(result.rawPoints, 8);
});
