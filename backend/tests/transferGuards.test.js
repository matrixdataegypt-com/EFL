const test = require('node:test');
const assert = require('node:assert/strict');
const {
  validateTransferRequest,
  assertTransferWindowOpen,
  isRetryableTransactionError,
  runWithSerializableRetry,
} = require('../src/services/transferGuards');

test('rejects duplicate outgoing or incoming players', () => {
  assert.throws(
    () => validateTransferRequest([
      { playerOutId: 'out-1', playerInId: 'in-1' },
      { playerOutId: 'out-1', playerInId: 'in-2' },
    ]),
    (error) => error.code === 'DUPLICATE_TRANSFER_PLAYER'
  );
  assert.throws(
    () => validateTransferRequest([
      { playerOutId: 'out-1', playerInId: 'in-1' },
      { playerOutId: 'out-2', playerInId: 'in-1' },
    ]),
    (error) => error.code === 'DUPLICATE_TRANSFER_PLAYER'
  );
});

test('rejects a player appearing as both incoming and outgoing', () => {
  assert.throws(
    () => validateTransferRequest([
      { playerOutId: 'p1', playerInId: 'p2' },
      { playerOutId: 'p2', playerInId: 'p3' },
    ]),
    (error) => error.code === 'CONFLICTING_TRANSFER'
  );
});

test('allows transfers before deadline and rejects at or after deadline', () => {
  const gameweek = { deadline: '2026-12-20T18:00:00.000Z' };
  assert.doesNotThrow(() => assertTransferWindowOpen(gameweek, new Date('2026-12-20T17:59:59.999Z')));
  assert.throws(
    () => assertTransferWindowOpen(gameweek, new Date('2026-12-20T18:00:00.000Z')),
    (error) => error.code === 'TRANSFER_DEADLINE_PASSED'
  );
  assert.throws(
    () => assertTransferWindowOpen(gameweek, new Date('2026-12-20T18:00:01.000Z')),
    (error) => error.code === 'TRANSFER_DEADLINE_PASSED'
  );
});

test('recognizes Prisma/PostgreSQL serialization conflicts', () => {
  assert.equal(isRetryableTransactionError({ code: 'P2034' }), true);
  assert.equal(isRetryableTransactionError({ code: '40001' }), true);
  assert.equal(isRetryableTransactionError({ code: 'P2025' }), false);
});

test('retries serialization conflicts and returns the successful result', async () => {
  let attempts = 0;
  const result = await runWithSerializableRetry(async () => {
    attempts += 1;
    if (attempts === 1) throw { code: 'P2034' };
    return 'committed';
  });
  assert.equal(result, 'committed');
  assert.equal(attempts, 2);
});

test('does not retry non-serialization errors', async () => {
  let attempts = 0;
  await assert.rejects(
    () => runWithSerializableRetry(async () => {
      attempts += 1;
      throw { code: 'INSUFFICIENT_BUDGET' };
    }),
    (error) => error.code === 'INSUFFICIENT_BUDGET'
  );
  assert.equal(attempts, 1);
});
