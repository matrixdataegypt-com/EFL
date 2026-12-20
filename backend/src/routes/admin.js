const express = require('express');
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');
const { z } = require('zod');
const prisma = require('../config/prisma');
const { authenticate, requireAdmin } = require('../middleware/auth');
const { AppError } = require('../middleware/errorHandler');

const router = express.Router();

// Ensure uploads directory exists
const UPLOADS_DIR = path.join(__dirname, '../../uploads');
fs.mkdirSync(UPLOADS_DIR, { recursive: true });

// All admin routes require authentication + ADMIN role
router.use(authenticate, requireAdmin);

// ============================================================
// IMAGE UPLOAD (Base64 Data URL -> /uploads/<uuid>.<ext>)
// Works with zero extra dependencies & immediately served to Mobile App
// ============================================================
const uploadSchema = z.object({
  dataUrl: z.string().min(20),
  filename: z.string().max(120).optional(),
});

const MIME_TO_EXT = {
  'image/png': 'png',
  'image/jpeg': 'jpg',
  'image/jpg': 'jpg',
  'image/webp': 'webp',
  'image/gif': 'gif',
};

router.post('/upload', (req, res, next) => {
  try {
    const { dataUrl } = uploadSchema.parse(req.body);
    const match = dataUrl.match(/^data:(image\/[a-zA-Z0-9.+-]+);base64,(.+)$/);
    if (!match) {
      throw new AppError('Invalid image format. Expected base64 data URL (PNG, JPG, WEBP, GIF).', 400, 'INVALID_IMAGE');
    }
    const mime = match[1].toLowerCase();
    const ext = MIME_TO_EXT[mime];
    if (!ext) {
      throw new AppError(`Unsupported image type: ${mime}. Allowed: PNG, JPG, WEBP, GIF.`, 400, 'UNSUPPORTED_IMAGE_TYPE');
    }
    const encoded = match[2];
    if (!/^(?:[A-Za-z0-9+/]{4})*(?:[A-Za-z0-9+/]{2}==|[A-Za-z0-9+/]{3}=)?$/.test(encoded)) {
      throw new AppError('Image payload is not valid base64.', 400, 'INVALID_IMAGE');
    }
    const buffer = Buffer.from(encoded, 'base64');
    if (buffer.length === 0 || buffer.length > 5 * 1024 * 1024) {
      throw new AppError('Image size must be between 1 byte and 5MB.', 400, 'IMAGE_TOO_LARGE');
    }

    // Verify file signatures instead of trusting the client-supplied MIME type.
    const signatures = {
      png: buffer.length >= 8 && buffer.subarray(0, 8).equals(Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a])),
      jpg: buffer.length >= 3 && buffer[0] === 0xff && buffer[1] === 0xd8 && buffer[2] === 0xff,
      gif: buffer.length >= 6 && ['GIF87a', 'GIF89a'].includes(buffer.subarray(0, 6).toString('ascii')),
      webp: buffer.length >= 12 && buffer.subarray(0, 4).toString('ascii') === 'RIFF' &&
        buffer.subarray(8, 12).toString('ascii') === 'WEBP',
    };
    if (!signatures[ext]) {
      throw new AppError('Image content does not match the declared file type.', 400, 'IMAGE_SIGNATURE_MISMATCH');
    }

    const fileName = `${crypto.randomUUID()}.${ext}`;
    const filePath = path.join(UPLOADS_DIR, fileName);
    fs.writeFileSync(filePath, buffer);

    res.status(201).json({
      success: true,
      data: {
        url: `/uploads/${fileName}`,
        fileName,
        size: buffer.length,
        mime,
      },
    });
  } catch (err) {
    next(err);
  }
});

// ============================================================
// OVERVIEW METRICS
// ============================================================
router.get('/overview', async (req, res, next) => {
  try {
    const [clubsCount, playersCount, sponsorsCount, usersCount, teamsCount, posGroups] =
      await Promise.all([
        prisma.club.count(),
        prisma.player.count(),
        prisma.reward.count(),
        prisma.user.count(),
        prisma.fantasyTeam.count(),
        prisma.player.groupBy({
          by: ['position'],
          _count: { id: true },
        }),
      ]);

    const byPosition = { GK: 0, DEF: 0, MID: 0, FWD: 0 };
    for (const g of posGroups) {
      byPosition[g.position] = g._count.id;
    }

    res.json({
      success: true,
      data: {
        clubsCount,
        playersCount,
        sponsorsCount,
        usersCount,
        teamsCount,
        byPosition,
      },
    });
  } catch (err) {
    next(err);
  }
});

// ============================================================
// CLUBS CRUD
// ============================================================
const clubSchema = z.object({
  name: z.string().min(2).max(100),
  nameAr: z.string().max(100).nullable().optional(),
  shortCode: z.string().min(2).max(5).transform((v) => v.toUpperCase()),
  logoUrl: z.string().max(500).nullable().optional(),
  primaryColor: z.string().regex(/^#[0-9A-Fa-f]{6}$/).default('#172B45'),
  venue: z.string().max(120).nullable().optional(),
  founded: z.coerce.number().int().min(1850).max(2030).nullable().optional(),
  season: z.coerce.number().int().default(2026),
  apiTeamId: z.coerce.number().int().positive().nullable().optional(),
  rank: z.coerce.number().int().min(1).max(40).nullable().optional(),
  points: z.coerce.number().int().min(0).default(0),
});

router.get('/clubs', async (req, res, next) => {
  try {
    const clubs = await prisma.club.findMany({
      include: { _count: { select: { players: true } } },
      orderBy: [{ rank: 'asc' }, { name: 'asc' }],
    });
    res.json({ success: true, data: clubs });
  } catch (err) {
    next(err);
  }
});

router.post('/clubs', async (req, res, next) => {
  try {
    const data = clubSchema.parse(req.body);
    const club = await prisma.club.create({
      data: {
        ...data,
        logoUrl: data.logoUrl || null,
        nameAr: data.nameAr || null,
        venue: data.venue || null,
      },
      include: { _count: { select: { players: true } } },
    });
    res.status(201).json({ success: true, data: club });
  } catch (err) {
    next(err);
  }
});

router.put('/clubs/:id', async (req, res, next) => {
  try {
    const data = clubSchema.partial().parse(req.body);
    const club = await prisma.club.update({
      where: { id: req.params.id },
      data,
      include: { _count: { select: { players: true } } },
    });
    res.json({ success: true, data: club });
  } catch (err) {
    next(err);
  }
});

router.delete('/clubs/:id', async (req, res, next) => {
  try {
    await prisma.club.delete({ where: { id: req.params.id } });
    res.json({ success: true, data: { deleted: true } });
  } catch (err) {
    next(err);
  }
});

// ============================================================
// PLAYERS CRUD (Position, Rating 1-100, Price/Rate £M, Photo)
// ============================================================
const playerSchema = z.object({
  clubId: z.string().uuid(),
  name: z.string().min(2).max(100),
  displayName: z.string().min(1).max(60).optional(),
  nameAr: z.string().max(100).nullable().optional(),
  position: z.enum(['GK', 'DEF', 'MID', 'FWD']),
  shirtNumber: z.coerce.number().int().min(1).max(99).nullable().optional(),
  photoUrl: z.string().max(500).nullable().optional(),
  nationality: z.string().max(60).nullable().optional(),
  age: z.coerce.number().int().min(15).max(50).nullable().optional(),
  rating: z.coerce.number().int().min(1).max(100).default(70),
  price: z.coerce.number().min(3.5).max(20.0).default(5.0),
  status: z.enum(['FIT', 'DOUBTFUL', 'INJURED', 'SUSPENDED', 'UNAVAILABLE']).default('FIT'),
  chanceOfPlaying: z.coerce.number().int().min(0).max(100).default(100),
  news: z.string().max(200).nullable().optional(),
  totalPoints: z.coerce.number().int().min(0).default(0),
  form: z.coerce.number().min(0).max(20).default(0),
  isActive: z.boolean().default(true),
  apiPlayerId: z.coerce.number().int().positive().nullable().optional(),
});

router.get('/players', async (req, res, next) => {
  try {
    const { search, clubId, position } = req.query;
    const where = {};
    if (clubId) where.clubId = String(clubId);
    if (position && ['GK', 'DEF', 'MID', 'FWD'].includes(position)) {
      where.position = position;
    }
    if (search && String(search).trim().length > 0) {
      const q = String(search).trim();
      where.OR = [
        { name: { contains: q } },
        { displayName: { contains: q } },
        { nameAr: { contains: q } },
      ];
    }

    const players = await prisma.player.findMany({
      where,
      include: { club: true, statistics: true },
      orderBy: [{ rating: 'desc' }, { totalPoints: 'desc' }, { name: 'asc' }],
    });
    res.json({ success: true, data: players });
  } catch (err) {
    next(err);
  }
});

router.post('/players', async (req, res, next) => {
  try {
    const data = playerSchema.parse(req.body);
    const player = await prisma.player.create({
      data: {
        ...data,
        displayName: data.displayName || data.name,
        startPrice: data.price,
        photoUrl: data.photoUrl || null,
        nameAr: data.nameAr || null,
        nationality: data.nationality || null,
        news: data.news || null,
      },
      include: { club: true },
    });
    res.status(201).json({ success: true, data: player });
  } catch (err) {
    next(err);
  }
});

router.put('/players/:id', async (req, res, next) => {
  try {
    const data = playerSchema.partial().parse(req.body);
    const player = await prisma.player.update({
      where: { id: req.params.id },
      data,
      include: { club: true },
    });
    res.json({ success: true, data: player });
  } catch (err) {
    next(err);
  }
});

router.delete('/players/:id', async (req, res, next) => {
  try {
    await prisma.player.delete({ where: { id: req.params.id } });
    res.json({ success: true, data: { deleted: true } });
  } catch (err) {
    next(err);
  }
});

// ============================================================
// SPONSORSHIPS & REWARDS CRUD
// ============================================================
const sponsorshipSchema = z.object({
  title: z.string().min(2).max(120),
  titleAr: z.string().max(120).nullable().optional(),
  sponsor: z.string().min(2).max(80),
  sponsorLogoUrl: z.string().max(500).nullable().optional(),
  bannerUrl: z.string().max(500).nullable().optional(),
  websiteUrl: z.string().max(300).nullable().optional(),
  tier: z.enum(['TITLE', 'GOLD', 'SILVER', 'OFFICIAL']).default('GOLD'),
  description: z.string().min(4).max(600),
  gwRange: z.string().min(1).max(40).default('GW 1–34'),
  deadline: z.string().min(8),
  status: z.enum(['ACTIVE', 'UPCOMING', 'COMPLETED']).default('ACTIVE'),
  eligibility: z.string().max(200).default('Verified Egyptian Resident (18+) · Free Entry'),
  prizesJson: z
    .array(
      z.object({
        place: z.string().min(1),
        prize: z.string().min(1),
      })
    )
    .default([]),
});

router.get('/sponsorships', async (req, res, next) => {
  try {
    const items = await prisma.reward.findMany({
      include: { _count: { select: { userRewards: true } } },
      orderBy: { createdAt: 'desc' },
    });
    res.json({ success: true, data: items });
  } catch (err) {
    next(err);
  }
});

router.post('/sponsorships', async (req, res, next) => {
  try {
    const data = sponsorshipSchema.parse(req.body);
    const item = await prisma.reward.create({
      data: {
        ...data,
        deadline: new Date(data.deadline),
        sponsorLogoUrl: data.sponsorLogoUrl || null,
        bannerUrl: data.bannerUrl || null,
        websiteUrl: data.websiteUrl || null,
        titleAr: data.titleAr || null,
      },
      include: { _count: { select: { userRewards: true } } },
    });
    res.status(201).json({ success: true, data: item });
  } catch (err) {
    next(err);
  }
});

router.put('/sponsorships/:id', async (req, res, next) => {
  try {
    const data = sponsorshipSchema.partial().parse(req.body);
    const updateData = { ...data };
    if (data.deadline) updateData.deadline = new Date(data.deadline);
    const item = await prisma.reward.update({
      where: { id: req.params.id },
      data: updateData,
      include: { _count: { select: { userRewards: true } } },
    });
    res.json({ success: true, data: item });
  } catch (err) {
    next(err);
  }
});

router.delete('/sponsorships/:id', async (req, res, next) => {
  try {
    await prisma.reward.delete({ where: { id: req.params.id } });
    res.json({ success: true, data: { deleted: true } });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
