const express = require('express');
const { z } = require('zod');
const prisma = require('../config/prisma');
const { authenticate, optionalAuth } = require('../middleware/auth');
const { AppError } = require('../middleware/errorHandler');
const {
  aggregateEntities,
  paginate,
  setOrUpdateMembership,
  loadEligibleEntries,
  rankIndividuals,
} = require('../services/regionalWars');

const router = express.Router();

// ============================================================
// GEOGRAPHICAL HIERARCHY (PUBLIC — used in Registration too)
// ============================================================

router.get('/countries', async (req, res, next) => {
  try {
    const countries = await prisma.country.findMany({
      where: { isActive: true },
      orderBy: [{ code: 'asc' }],
    });
    // Put Egypt first
    countries.sort((a, b) => (a.code === 'EG' ? -1 : b.code === 'EG' ? 1 : a.name.localeCompare(b.name)));
    res.json({ success: true, data: countries });
  } catch (err) {
    next(err);
  }
});

router.get('/governorates', async (req, res, next) => {
  try {
    const { countryId } = req.query;
    const where = { isActive: true };
    if (countryId) where.countryId = String(countryId);
    const govs = await prisma.governorate.findMany({
      where,
      orderBy: { name: 'asc' },
    });
    res.json({ success: true, data: govs });
  } catch (err) {
    next(err);
  }
});

router.get('/areas', async (req, res, next) => {
  try {
    const { governorateId } = req.query;
    const where = { isActive: true };
    if (governorateId) where.governorateId = String(governorateId);
    const areas = await prisma.area.findMany({
      where,
      orderBy: { name: 'asc' },
    });
    res.json({ success: true, data: areas });
  } catch (err) {
    next(err);
  }
});

// ============================================================
// MEMBERSHIP (SET / UPDATE WITH 90-DAY LOCK POLICY)
// ============================================================

const membershipSchema = z.object({
  countryId: z.string().uuid(),
  governorateId: z.string().uuid(),
  areaId: z.string().uuid(),
});

router.post('/membership', authenticate, async (req, res, next) => {
  try {
    const data = membershipSchema.parse(req.body);
    const membership = await setOrUpdateMembership(req.user.id, data);
    res.json({ success: true, data: membership });
  } catch (err) {
    next(err);
  }
});

// ============================================================
// USER'S REGIONAL RANKINGS SUMMARY ACROSS ALL 4 LEVELS
// ============================================================

router.get('/my-rankings', authenticate, async (req, res, next) => {
  try {
    const { period = 'SEASON' } = req.query;
    const membership = await prisma.regionalMembership.findUnique({
      where: { userId: req.user.id },
      include: { country: true, governorate: true, area: true },
    });

    if (!membership) {
      return res.json({ success: true, data: { hasMembership: false } });
    }

    const { ctx, rows } = await loadEligibleEntries(period);
    const myRow = rows.find((r) => r.userId === req.user.id) || null;

    // Area rank (user within area)
    const areaUsers = rows.filter((r) => r.areaId === membership.areaId);
    const areaInd = rankIndividuals(areaUsers, req.user.id);

    // Area rank within governorate
    const govAreas = aggregateEntities(
      rows.filter((r) => r.governorateId === membership.governorateId),
      (r) => r.areaId,
      (r) => ({ id: r.areaId, name: r.areaName, nameAr: r.areaNameAr }),
      'total'
    );
    const myAreaInGov = govAreas.find((a) => a.id === membership.areaId) || null;

    // Governorate national rank
    const countryGovs = aggregateEntities(
      rows.filter((r) => r.countryId === membership.countryId),
      (r) => r.governorateId,
      (r) => ({ id: r.governorateId, name: r.governorateName, nameAr: r.governorateNameAr }),
      'total'
    );
    const myGovInCountry = countryGovs.find((g) => g.id === membership.governorateId) || null;

    // Country global rank
    const globalCountries = aggregateEntities(
      rows,
      (r) => r.countryId,
      (r) => ({ id: r.countryId, name: r.countryName, nameAr: r.countryNameAr, flagEmoji: r.flagEmoji, code: r.countryCode }),
      'total'
    );
    const myCountryGlobal = globalCountries.find((c) => c.id === membership.countryId) || null;

    // Global individual rank
    const globalInd = rankIndividuals(rows, req.user.id);

    res.json({
      success: true,
      data: {
        hasMembership: true,
        period: ctx.period,
        currentGameweek: ctx.currentGw,
        membership,
        isEligible: Boolean(myRow),
        myPoints: myRow?.points ?? 0,
        levels: {
          area: {
            individualRank: areaInd.myEntry?.rank ?? null,
            memberCount: areaUsers.length,
            areaRankInGovernorate: myAreaInGov?.rank ?? null,
            totalPoints: myAreaInGov?.totalPoints ?? 0,
            averagePoints: myAreaInGov?.averagePoints ?? 0,
          },
          governorate: {
            nationalRank: myGovInCountry?.rank ?? null,
            totalGovernorates: countryGovs.length,
            memberCount: myGovInCountry?.memberCount ?? 0,
            totalPoints: myGovInCountry?.totalPoints ?? 0,
            averagePoints: myGovInCountry?.averagePoints ?? 0,
          },
          country: {
            globalRank: myCountryGlobal?.rank ?? null,
            totalCountries: globalCountries.length,
            memberCount: myCountryGlobal?.memberCount ?? 0,
            totalPoints: myCountryGlobal?.totalPoints ?? 0,
            averagePoints: myCountryGlobal?.averagePoints ?? 0,
          },
          global: {
            individualRank: globalInd.myEntry?.rank ?? null,
            totalParticipants: rows.length,
          },
        },
      },
    });
  } catch (err) {
    next(err);
  }
});

// ============================================================
// A. AREA LEADERBOARD
// ============================================================

router.get('/leaderboards/area', optionalAuth, async (req, res, next) => {
  try {
    let { areaId, period = 'SEASON', page = 1, limit = 25 } = req.query;
    if (!areaId && req.user?.id) {
      const m = await prisma.regionalMembership.findUnique({ where: { userId: req.user.id } });
      areaId = m?.areaId;
    }
    if (!areaId) {
      return res.json({ success: true, data: { entity: null, items: [], pagination: { page: 1, limit: 25, total: 0, totalPages: 1 } } });
    }

    const area = await prisma.area.findUnique({
      where: { id: String(areaId) },
      include: { governorate: { include: { country: true } } },
    });
    if (!area) throw new AppError('Area not found.', 404, 'AREA_NOT_FOUND');

    const { ctx, rows } = await loadEligibleEntries(period);
    const areaRows = rows.filter((r) => r.areaId === area.id);
    const govAreas = aggregateEntities(
      rows.filter((r) => r.governorateId === area.governorateId),
      (r) => r.areaId,
      (r) => ({ id: r.areaId, name: r.areaName, nameAr: r.areaNameAr }),
      'total'
    );
    const summary = govAreas.find((a) => a.id === area.id) || { rank: null, memberCount: 0, totalPoints: 0, averagePoints: 0 };

    const { ranked, myEntry } = rankIndividuals(areaRows, req.user?.id);
    const paged = paginate(ranked, page, limit);

    res.json({
      success: true,
      data: {
        period: ctx.period,
        entity: {
          id: area.id,
          name: area.name,
          nameAr: area.nameAr,
          governorateName: area.governorate.name,
          governorateNameAr: area.governorate.nameAr,
          countryName: area.governorate.country.name,
          flagEmoji: area.governorate.country.flagEmoji,
          ...summary,
          topContributor: ranked[0] || null,
        },
        myEntry,
        ...paged,
      },
    });
  } catch (err) {
    next(err);
  }
});

// ============================================================
// B. GOVERNORATE LEADERBOARD
// ============================================================

router.get('/leaderboards/governorate', optionalAuth, async (req, res, next) => {
  try {
    let { governorateId, period = 'SEASON', sort = 'total', page = 1, limit = 25 } = req.query;
    if (!governorateId && req.user?.id) {
      const m = await prisma.regionalMembership.findUnique({ where: { userId: req.user.id } });
      governorateId = m?.governorateId;
    }
    if (!governorateId) {
      return res.json({ success: true, data: { entity: null, areas: [], topUsers: [] } });
    }

    const gov = await prisma.governorate.findUnique({
      where: { id: String(governorateId) },
      include: { country: true },
    });
    if (!gov) throw new AppError('Governorate not found.', 404, 'GOVERNORATE_NOT_FOUND');

    const { ctx, rows } = await loadEligibleEntries(period);
    const govRows = rows.filter((r) => r.governorateId === gov.id);
    const allCountryGovs = aggregateEntities(
      rows.filter((r) => r.countryId === gov.countryId),
      (r) => r.governorateId,
      (r) => ({ id: r.governorateId, name: r.governorateName, nameAr: r.governorateNameAr }),
      sort
    );
    const summary = allCountryGovs.find((g) => g.id === gov.id) || { rank: null, memberCount: 0, totalPoints: 0, averagePoints: 0 };

    const areasRanked = aggregateEntities(
      govRows,
      (r) => r.areaId,
      (r) => ({ id: r.areaId, name: r.areaName, nameAr: r.areaNameAr }),
      sort
    );
    const topUsers = rankIndividuals(govRows, req.user?.id).ranked.slice(0, 10);

    res.json({
      success: true,
      data: {
        period: ctx.period,
        sort,
        entity: {
          id: gov.id,
          name: gov.name,
          nameAr: gov.nameAr,
          countryName: gov.country.name,
          flagEmoji: gov.country.flagEmoji,
          participatingAreas: areasRanked.length,
          ...summary,
        },
        areas: paginate(areasRanked, page, limit),
        topUsers,
      },
    });
  } catch (err) {
    next(err);
  }
});

// ============================================================
// C. COUNTRY LEADERBOARD
// ============================================================

router.get('/leaderboards/country', optionalAuth, async (req, res, next) => {
  try {
    let { countryId, period = 'SEASON', sort = 'total', page = 1, limit = 25 } = req.query;
    if (!countryId && req.user?.id) {
      const m = await prisma.regionalMembership.findUnique({ where: { userId: req.user.id } });
      countryId = m?.countryId;
    }
    const country = countryId
      ? await prisma.country.findUnique({ where: { id: String(countryId) } })
      : await prisma.country.findUnique({ where: { code: 'EG' } });

    if (!country) throw new AppError('Country not found.', 404, 'COUNTRY_NOT_FOUND');

    const { ctx, rows } = await loadEligibleEntries(period);
    const countryRows = rows.filter((r) => r.countryId === country.id);
    const allCountries = aggregateEntities(
      rows,
      (r) => r.countryId,
      (r) => ({ id: r.countryId, name: r.countryName, nameAr: r.countryNameAr, flagEmoji: r.flagEmoji, code: r.countryCode }),
      sort
    );
    const summary = allCountries.find((c) => c.id === country.id) || { rank: null, memberCount: 0, totalPoints: 0, averagePoints: 0 };

    const govsRanked = aggregateEntities(
      countryRows,
      (r) => r.governorateId,
      (r) => ({ id: r.governorateId, name: r.governorateName, nameAr: r.governorateNameAr }),
      sort
    );
    const ind = rankIndividuals(countryRows, req.user?.id);

    res.json({
      success: true,
      data: {
        period: ctx.period,
        sort,
        entity: {
          id: country.id,
          name: country.name,
          nameAr: country.nameAr,
          code: country.code,
          flagEmoji: country.flagEmoji,
          participatingGovernorates: govsRanked.length,
          ...summary,
        },
        governorates: paginate(govsRanked, page, limit),
        topUsers: ind.ranked.slice(0, 10),
        myEntry: ind.myEntry,
      },
    });
  } catch (err) {
    next(err);
  }
});

// ============================================================
// D. GLOBAL LEADERBOARD (COUNTRIES / GOVERNORATES / AREAS / USERS)
// ============================================================

router.get('/leaderboards/global', optionalAuth, async (req, res, next) => {
  try {
    const { period = 'SEASON', scope = 'countries', sort = 'total', page = 1, limit = 25 } = req.query;
    const { ctx, rows } = await loadEligibleEntries(period);

    const countries = aggregateEntities(
      rows,
      (r) => r.countryId,
      (r) => ({ id: r.countryId, name: r.countryName, nameAr: r.countryNameAr, flagEmoji: r.flagEmoji, code: r.countryCode }),
      sort
    );
    const totalGlobalPts = rows.reduce((s, r) => s + r.points, 0);
    const avgGlobalPts = rows.length > 0 ? Math.round((totalGlobalPts / rows.length) * 10) / 10 : 0;

    let result;
    if (scope === 'users') {
      const { ranked, myEntry } = rankIndividuals(rows, req.user?.id);
      result = { ...paginate(ranked, page, limit), myEntry };
    } else if (scope === 'governorates') {
      const govs = aggregateEntities(
        rows,
        (r) => r.governorateId,
        (r) => ({ id: r.governorateId, name: r.governorateName, nameAr: r.governorateNameAr, countryName: r.countryName, flagEmoji: r.flagEmoji }),
        sort
      );
      result = paginate(govs, page, limit);
    } else if (scope === 'areas') {
      const areas = aggregateEntities(
        rows,
        (r) => r.areaId,
        (r) => ({ id: r.areaId, name: r.areaName, nameAr: r.areaNameAr, governorateName: r.governorateName, flagEmoji: r.flagEmoji }),
        sort
      );
      result = paginate(areas, page, limit);
    } else {
      result = paginate(countries, page, limit);
    }

    res.json({
      success: true,
      data: {
        period: ctx.period,
        scope,
        sort,
        stats: {
          totalParticipants: rows.length,
          totalCountries: countries.length,
          totalPoints: totalGlobalPts,
          averagePoints: avgGlobalPts,
        },
        ...result,
      },
    });
  } catch (err) {
    next(err);
  }
});

// ============================================================
// REGIONAL RIVALRY (COMPARE TWO AREAS OR GOVERNORATES)
// ============================================================

router.get('/rivalry', async (req, res, next) => {
  try {
    const { level = 'area', idA, idB, period = 'SEASON' } = req.query;
    if (!idA || !idB) throw new AppError('idA and idB are required.', 400, 'MISSING_PARAMS');

    const { ctx, rows } = await loadEligibleEntries(period);
    const list =
      level === 'governorate'
        ? aggregateEntities(rows, (r) => r.governorateId, (r) => ({ id: r.governorateId, name: r.governorateName, nameAr: r.governorateNameAr }), 'total')
        : aggregateEntities(rows, (r) => r.areaId, (r) => ({ id: r.areaId, name: r.areaName, nameAr: r.areaNameAr, governorateName: r.governorateName }), 'total');

    res.json({
      success: true,
      data: {
        level,
        period: ctx.period,
        sideA: list.find((x) => x.id === idA) || { id: idA, memberCount: 0, totalPoints: 0, averagePoints: 0, rank: null },
        sideB: list.find((x) => x.id === idB) || { id: idB, memberCount: 0, totalPoints: 0, averagePoints: 0, rank: null },
      },
    });
  } catch (err) {
    next(err);
  }
});

// ============================================================
// COMPETITION HISTORY (CHAMPIONS & SNAPSHOTS)
// ============================================================

router.get('/history', async (req, res, next) => {
  try {
    const { level, periodType, season = 2026 } = req.query;
    const where = { season: Number(season) || 2026 };
    if (level) where.level = String(level).toUpperCase();
    if (periodType) where.periodType = String(periodType).toUpperCase();

    const items = await prisma.regionalCompetitionHistory.findMany({
      where,
      orderBy: [{ recordedAt: 'desc' }, { rank: 'asc' }],
      take: 100,
    });
    res.json({ success: true, data: items });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
