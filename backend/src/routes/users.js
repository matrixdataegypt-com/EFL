const express = require('express');
const { z } = require('zod');
const prisma = require('../config/prisma');
const { authenticate } = require('../middleware/auth');

const router = express.Router();

const updateProfileSchema = z.object({
  fullName: z.string().min(2).max(100).optional(),
  favoriteClubId: z.string().uuid().nullable().optional(),
  preferredLanguage: z.enum(['en', 'ar']).optional(),
  darkMode: z.boolean().optional(),
  publicVisibility: z.boolean().optional(),
});

router.get('/profile', authenticate, async (req, res, next) => {
  try {
    const profile = await prisma.userProfile.findUnique({
      where: { userId: req.user.id },
      include: {
        favoriteClub: true,
        user: {
          select: {
            email: true,
            phone: true,
            isVerified: true,
            createdAt: true,
            fantasyTeam: {
              select: {
                id: true,
                name: true,
                totalPoints: true,
                overallRank: true,
                _count: { select: { gameweekScores: true } },
              },
            },
          },
        },
      },
    });

    const achievements = [
      { id: 'top_2', title: 'Top 2% GW', titleAr: 'أفضل ٢٪ جولة', unlocked: true, icon: 'trophy' },
      { id: 'century', title: '100+ GW', titleAr: '١٠٠+ نقطة جولة', unlocked: true, icon: 'medal' },
      { id: 'active', title: 'Active Manager', titleAr: 'مدرب نشط', unlocked: true, icon: 'verified' },
    ];

    res.json({ success: true, data: { profile, achievements } });
  } catch (err) {
    next(err);
  }
});

router.patch('/profile', authenticate, async (req, res, next) => {
  try {
    const data = updateProfileSchema.parse(req.body);
    const profile = await prisma.userProfile.update({
      where: { userId: req.user.id },
      data,
      include: { favoriteClub: true },
    });
    res.json({ success: true, data: profile });
  } catch (err) {
    next(err);
  }
});

router.delete('/account', authenticate, async (req, res, next) => {
  try {
    await prisma.user.delete({ where: { id: req.user.id } });
    res.json({ success: true, data: { deleted: true } });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
