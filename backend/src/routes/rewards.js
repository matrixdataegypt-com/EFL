const express = require('express');
const crypto = require('crypto');
const prisma = require('../config/prisma');
const { authenticate } = require('../middleware/auth');
const { AppError } = require('../middleware/errorHandler');

const router = express.Router();

router.get('/', authenticate, async (req, res, next) => {
  try {
    const rewards = await prisma.reward.findMany({
      orderBy: { deadline: 'asc' },
      include: {
        userRewards: { where: { userId: req.user.id } },
      },
    });

    const data = rewards.map((r) => ({
      ...r,
      userStatus: r.userRewards[0] || null,
      userRewards: undefined,
    }));

    res.json({ success: true, data });
  } catch (err) {
    next(err);
  }
});

router.get('/:id', authenticate, async (req, res, next) => {
  try {
    const reward = await prisma.reward.findUnique({
      where: { id: req.params.id },
      include: { userRewards: { where: { userId: req.user.id } } },
    });
    if (!reward) throw new AppError('Reward not found.', 404, 'REWARD_NOT_FOUND');

    res.json({
      success: true,
      data: {
        ...reward,
        userStatus: reward.userRewards[0] || null,
        userRewards: undefined,
      },
    });
  } catch (err) {
    next(err);
  }
});

router.post('/:id/claim', authenticate, async (req, res, next) => {
  try {
    const reward = await prisma.reward.findUnique({ where: { id: req.params.id } });
    if (!reward) throw new AppError('Reward not found.', 404, 'REWARD_NOT_FOUND');

    const claimCode = `EFL-RWD-${crypto.randomBytes(3).toString('hex').toUpperCase()}`;
    const userReward = await prisma.userReward.upsert({
      where: { userId_rewardId: { userId: req.user.id, rewardId: reward.id } },
      create: {
        userId: req.user.id,
        rewardId: reward.id,
        isEnrolled: true,
        isClaimed: true,
        claimCode,
        claimedAt: new Date(),
      },
      update: {
        isClaimed: true,
        claimCode,
        claimedAt: new Date(),
      },
    });

    res.json({ success: true, data: userReward });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
