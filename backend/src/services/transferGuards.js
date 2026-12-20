const { AppError } = require('../middleware/errorHandler');

function validateTransferRequest(transfers) {
  const outgoingIds = transfers.map((transfer) => transfer.playerOutId);
  const incomingIds = transfers.map((transfer) => transfer.playerInId);

  if (new Set(outgoingIds).size !== outgoingIds.length || new Set(incomingIds).size !== incomingIds.length) {
    throw new AppError('A player can only appear once in a transfer request.', 400, 'DUPLICATE_TRANSFER_PLAYER');
  }
  if (incomingIds.some((id) => outgoingIds.includes(id))) {
    throw new AppError('A player cannot be transferred both in and out in the same request.', 400, 'CONFLICTING_TRANSFER');
  }
}

function assertTransferWindowOpen(gameweek, now = new Date()) {
  if (!gameweek) throw new AppError('No active gameweek found.', 400, 'NO_GAMEWEEK');
  if (now >= new Date(gameweek.deadline)) {
    throw new AppError('The transfer deadline for this gameweek has passed.', 400, 'TRANSFER_DEADLINE_PASSED');
  }
}

function isRetryableTransactionError(error) {
  return error?.code === 'P2034' || error?.code === '40001' || error?.meta?.code === '40001';
}

async function runWithSerializableRetry(operation, maxAttempts = 3) {
  for (let attempt = 1; attempt <= maxAttempts; attempt++) {
    try {
      return await operation();
    } catch (error) {
      if (!isRetryableTransactionError(error) || attempt === maxAttempts) throw error;
    }
  }
}

module.exports = {
  validateTransferRequest,
  assertTransferWindowOpen,
  isRetryableTransactionError,
  runWithSerializableRetry,
};
