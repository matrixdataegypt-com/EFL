const express = require('express');
const fs = require('fs');
const path = require('path');
const { z } = require('zod');
const prisma = require('../config/prisma');
const { authenticate } = require('../middleware/auth');
const { AppError } = require('../middleware/errorHandler');

const router = express.Router();

const updateProfileSchema = z.object({
  fullName: z.string().min(2).max(100).optional(),
  bio: z.string().max(240).nullable().optional(),
  borderStyle: z.enum(['gold', 'navy', 'red', 'emerald']).optional(),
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

router.patch('/me/profile', authenticate, async (req, res, next) => {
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

router.post('/me/avatar', authenticate, async (req, res, next) => {
  try {
    const schema = z.object({
      imageBase64: z.string().min(10),
      mimeType: z.enum(['image/jpeg', 'image/png', 'image/webp']),
    });
    const { imageBase64, mimeType } = schema.parse(req.body);
    const cleanBase64 = imageBase64.replace(/^data:image\/\w+;base64,/, '');
    const buffer = Buffer.from(cleanBase64, 'base64');
    if (buffer.length > 5 * 1024 * 1024) {
      throw new AppError('Avatar image must be 5 MB or smaller.', 400, 'FILE_TOO_LARGE');
    }
    const ext = mimeType === 'image/png' ? 'png' : mimeType === 'image/webp' ? 'webp' : 'jpg';
    const dir = path.join(__dirname, '../../uploads/avatars');
    fs.mkdirSync(dir, { recursive: true });
    const filename = `${req.user.id}-${Date.now()}.${ext}`;
    fs.writeFileSync(path.join(dir, filename), buffer);

    const avatarUrl = `/uploads/avatars/${filename}`;
    const profile = await prisma.userProfile.update({
      where: { userId: req.user.id },
      data: { avatarUrl },
      include: { favoriteClub: true },
    });
    res.json({ success: true, data: { avatarUrl, profile } });
  } catch (err) {
    next(err);
  }
});

router.delete('/me/avatar', authenticate, async (req, res, next) => {
  try {
    const profile = await prisma.userProfile.update({
      where: { userId: req.user.id },
      data: { avatarUrl: null },
      include: { favoriteClub: true },
    });
    res.json({ success: true, data: { avatarUrl: null, profile } });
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
