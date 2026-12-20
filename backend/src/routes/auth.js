const express = require('express');
const crypto = require('crypto');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const { z } = require('zod');
const prisma = require('../config/prisma');
const env = require('../config/env');
const { authenticate } = require('../middleware/auth');
const { AppError } = require('../middleware/errorHandler');
const { validateLocationHierarchy, LOCATION_LOCK_DAYS, invalidateRegionalCache } = require('../services/regionalWars');

const router = express.Router();

const registerSchema = z.object({
  fullName: z.string().min(2).max(100).optional(),
  firstName: z.string().min(1).max(50).optional(),
  lastName: z.string().min(1).max(50).optional(),
  username: z.string().min(3).max(30).regex(/^[a-zA-Z0-9_]+$/).optional(),
  email: z.string().email(),
  phone: z.string().min(8).max(20).optional(),
  password: z.string().min(6).max(100),
  countryId: z.string().uuid().optional(),
  governorateId: z.string().uuid().optional(),
  areaId: z.string().uuid().optional(),
});

const loginSchema = z.object({
  email: z.string().email(),
  password: z.string().min(1),
});

const verifyOtpSchema = z.object({
  email: z.string().email(),
  otp: z.string().length(6),
});

function signToken(user) {
  return jwt.sign(
    { sub: user.id, email: user.email, role: user.role },
    env.jwtSecret,
    { expiresIn: env.jwtExpiresIn }
  );
}

router.post('/register', async (req, res, next) => {
  try {
    const data = registerSchema.parse(req.body);
    const existing = await prisma.user.findUnique({ where: { email: data.email.toLowerCase() } });
    if (existing) {
      throw new AppError('Email is already registered.', 409, 'EMAIL_EXISTS');
    }

    if (data.username) {
      const existingUser = await prisma.user.findUnique({ where: { username: data.username.toLowerCase() } });
      if (existingUser) {
        throw new AppError('Username is already taken.', 409, 'USERNAME_EXISTS');
      }
    }

    if (data.phone && data.phone.trim().length > 0) {
      const existingPhone = await prisma.user.findUnique({ where: { phone: data.phone.trim() } });
      if (existingPhone) {
        throw new AppError('This mobile number is already registered. Please log in or use another number.', 409, 'PHONE_EXISTS');
      }
    }

    const computedFullName =
      (data.firstName || data.lastName)
        ? `${data.firstName || ''} ${data.lastName || ''}`.trim()
        : (data.fullName || '').trim();

    if (computedFullName.length < 2) {
      throw new AppError('Please provide your full name.', 400, 'NAME_REQUIRED');
    }

    // Validate Regional Wars location hierarchy if provided
    let hasLocation = false;
    if (data.countryId || data.governorateId || data.areaId) {
      if (!data.countryId || !data.governorateId || !data.areaId) {
        throw new AppError('Country, Governorate, and Area are all required.', 400, 'INCOMPLETE_LOCATION');
      }
      await validateLocationHierarchy(data.countryId, data.governorateId, data.areaId);
      hasLocation = true;
    }

    const passwordHash = await bcrypt.hash(data.password, 10);
    const otpCode = String(crypto.randomInt(100000, 1000000));
    const otpExpiresAt = new Date(Date.now() + 15 * 60 * 1000);
    const lockedUntil = new Date(Date.now() + LOCATION_LOCK_DAYS * 24 * 60 * 60 * 1000);

    const user = await prisma.user.create({
      data: {
        email: data.email.toLowerCase(),
        username: data.username ? data.username.toLowerCase() : null,
        phone: data.phone || null,
        passwordHash,
        otpCode,
        otpExpiresAt,
        profile: {
          create: { fullName: computedFullName },
        },
        ...(hasLocation
          ? {
              regionalMembership: {
                create: {
                  countryId: data.countryId,
                  governorateId: data.governorateId,
                  areaId: data.areaId,
                  lockedUntil,
                },
              },
            }
          : {}),
      },
      include: {
        profile: { include: { favoriteClub: true } },
        regionalMembership: { include: { country: true, governorate: true, area: true } },
      },
    });
    if (hasLocation) invalidateRegionalCache();

    // Provision default chips for the new user
    const chips = await prisma.chip.findMany({ where: { isActive: true } });
    for (const c of chips) {
      await prisma.userChip.upsert({
        where: { userId_chipId: { userId: user.id, chipId: c.id } },
        create: { userId: user.id, chipId: c.id },
        update: {},
      });
    }

    // Auto-enroll in Official Global League if present
    const globalLeague = await prisma.fantasyLeague.findFirst({ where: { type: 'GLOBAL', isOfficial: true } });
    if (globalLeague) {
      await prisma.leagueMember.create({
        data: { leagueId: globalLeague.id, userId: user.id },
      }).catch(() => {});
    }

    const token = signToken(user);
    res.status(201).json({
      success: true,
      data: {
        token,
        user: {
          id: user.id,
          email: user.email,
          phone: user.phone,
          isVerified: user.isVerified,
          profile: user.profile,
          hasTeam: false,
        },
        ...(env.nodeEnv !== 'production' ? { devOtp: otpCode } : {}),
      },
    });
  } catch (err) {
    next(err);
  }
});

router.post('/login', async (req, res, next) => {
  try {
    const data = loginSchema.parse(req.body);
    const user = await prisma.user.findUnique({
      where: { email: data.email.toLowerCase() },
      include: {
        profile: { include: { favoriteClub: true } },
        fantasyTeam: { select: { id: true, name: true, isConfirmed: true } },
      },
    });

    if (!user || !(await bcrypt.compare(data.password, user.passwordHash))) {
      throw new AppError('Invalid email or password.', 401, 'INVALID_CREDENTIALS');
    }

    const token = signToken(user);
    res.json({
      success: true,
      data: {
        token,
        user: {
          id: user.id,
          email: user.email,
          phone: user.phone,
          isVerified: user.isVerified,
          profile: user.profile,
          hasTeam: Boolean(user.fantasyTeam?.isConfirmed),
          fantasyTeam: user.fantasyTeam,
        },
      },
    });
  } catch (err) {
    next(err);
  }
});

router.post('/verify-otp', async (req, res, next) => {
  try {
    const data = verifyOtpSchema.parse(req.body);
    const user = await prisma.user.findUnique({ where: { email: data.email.toLowerCase() } });
    if (!user) throw new AppError('Account not found.', 404, 'USER_NOT_FOUND');

    if (user.otpCode !== data.otp || !user.otpExpiresAt || user.otpExpiresAt < new Date()) {
      throw new AppError('Invalid or expired OTP code.', 400, 'INVALID_OTP');
    }

    await prisma.user.update({
      where: { id: user.id },
      data: { isVerified: true, otpCode: null, otpExpiresAt: null },
    });

    res.json({ success: true, data: { verified: true } });
  } catch (err) {
    next(err);
  }
});

router.get('/me', authenticate, async (req, res, next) => {
  try {
    const user = await prisma.user.findUnique({
      where: { id: req.user.id },
      include: {
        profile: { include: { favoriteClub: true } },
        fantasyTeam: { select: { id: true, name: true, totalPoints: true, overallRank: true, isConfirmed: true } },
      },
    });
    if (!user) throw new AppError('User not found.', 404, 'USER_NOT_FOUND');

    res.json({
      success: true,
      data: {
        id: user.id,
        email: user.email,
        phone: user.phone,
        role: user.role,
        isVerified: user.isVerified,
        profile: user.profile,
        hasTeam: Boolean(user.fantasyTeam?.isConfirmed),
        fantasyTeam: user.fantasyTeam,
      },
    });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
