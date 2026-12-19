const test = require('node:test');
const assert = require('node:assert/strict');
const { aggregateEntities, rankIndividuals, paginate } = require('../src/services/regionalWars');

test('aggregates totalPoints and averagePoints independently', () => {
  const rows = [
    { areaId: 'a1', areaName: 'Maadi', points: 85, gwPoints: 85 },
    { areaId: 'a1', areaName: 'Maadi', points: 72, gwPoints: 72 },
    { areaId: 'a1', areaName: 'Maadi', points: 63, gwPoints: 63 },
    { areaId: 'a2', areaName: 'Zamalek', points: 95, gwPoints: 95 },
  ];

  // Sorted by TOTAL: Maadi (220) beats Zamalek (95)
  const byTotal = aggregateEntities(
    rows,
    (r) => r.areaId,
    (r) => ({ id: r.areaId, name: r.areaName }),
    'total'
  );
  assert.equal(byTotal[0].id, 'a1');
  assert.equal(byTotal[0].totalPoints, 220);
  assert.equal(byTotal[0].memberCount, 3);
  assert.equal(byTotal[0].averagePoints, 73.3);
  assert.equal(byTotal[0].rank, 1);

  // Sorted by AVERAGE: Zamalek (95.0) beats Maadi (73.3)
  const byAvg = aggregateEntities(
    rows,
    (r) => r.areaId,
    (r) => ({ id: r.areaId, name: r.areaName }),
    'average'
  );
  assert.equal(byAvg[0].id, 'a2');
  assert.equal(byAvg[0].averagePoints, 95);
  assert.equal(byAvg[0].rank, 1);
  assert.equal(byAvg[1].id, 'a1');
  assert.equal(byAvg[1].rank, 2);
});

test('ranks individuals and highlights current user', () => {
  const rows = [
    { userId: 'u1', username: 'karim', teamName: 'Nile', points: 60, seasonPoints: 100 },
    { userId: 'u2', username: 'omar', teamName: 'Cairo', points: 88, seasonPoints: 120 },
    { userId: 'u3', username: 'tarek', teamName: 'ZED', points: 75, seasonPoints: 110 },
  ];
  const { ranked, myEntry } = rankIndividuals(rows, 'u3');
  assert.equal(ranked[0].userId, 'u2');
  assert.equal(ranked[0].rank, 1);
  assert.equal(myEntry.userId, 'u3');
  assert.equal(myEntry.rank, 2);
  assert.equal(myEntry.isYou, true);
});

test('paginates leaderboard safely', () => {
  const items = Array.from({ length: 12 }, (_, i) => ({ rank: i + 1 }));
  const p = paginate(items, 2, 5);
  assert.equal(p.items.length, 5);
  assert.equal(p.items[0].rank, 6);
  assert.equal(p.pagination.totalPages, 3);
});
