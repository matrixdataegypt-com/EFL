/**
 * EFL Regional Wars Service
 * Aggregates verified FantasyTeam & FantasyTeamGameweekScore points across:
 *   Area / District -> Governorate -> Country -> Global
 * Never recalculates player points — always consumes official Fantasy Engine outputs.
 */

const prisma = require('../config/prisma');
const { AppError } = require('../middleware/errorHandler');

const LOCATION_LOCK_DAYS = 90;
const CACHE_TTL_MS = 60 * 1000;
const _cache = new Map();

function invalidateRegionalCache() {
  _cache.clear();
}

function getCached(key) {
  const entry = _cache.get(key);
  if (entry && entry.expiresAt > Date.now()) return entry.value;
  _cache.delete(key);
  return null;
}

function setCached(key, value) {
  _cache.set(key, { value, expiresAt: Date.now() + CACHE_TTL_MS });
  return value;
}

/**
 * Pure helper: compute totalPoints, averagePoints, and sort independently.
 * Exported for unit testing.
 */
function aggregateEntities(rows, keyFn, metaFn, sort = 'total') {
  const buckets = new Map();

  for (const r of rows) {
    const key = keyFn(r);
    if (!key) continue;
    if (!buckets.has(key)) {
      buckets.set(key, {
        ...metaFn(r),
        memberCount: 0,
        totalPoints: 0,
        gwPoints: 0,
        members: [],
      });
    }
    const b = buckets.get(key);
    b.memberCount += 1;
    b.totalPoints += r.points;
    b.gwPoints += r.gwPoints || 0;
    b.members.push(r);
  }

  const list = [...buckets.values()].map((b) => ({
    ...b,
    averagePoints: b.memberCount > 0 ? Math.round((b.totalPoints / b.memberCount) * 10) / 10 : 0,
    members: undefined,
  }));

  const sortByAverage = sort === 'average';
  list.sort((a, b) => {
    if (sortByAverage) {
      if (b.averagePoints !== a.averagePoints) return b.averagePoints - a.averagePoints;
      return b.totalPoints - a.totalPoints;
    }
    if (b.totalPoints !== a.totalPoints) return b.totalPoints - a.totalPoints;
    return b.averagePoints - a.averagePoints;
  });

  return list.map((item, idx) => ({ ...item, rank: idx + 1 }));
}

function paginate(items, page = 1, limit = 25) {
  const p = Math.max(1, parseInt(page, 10) || 1);
  const l = Math.min(100, Math.max(1, parseInt(limit, 10) || 25));
  const start = (p - 1) * l;
  return {
    items: items.slice(start, start + l),
    pagination: {
      page: p,
      limit: l,
      total: items.length,
      totalPages: Math.max(1, Math.ceil(items.length / l)),
    },
  };
}

/**
 * Validate Country -> Governorate -> Area parent-child hierarchy.
 */
async function validateLocationHierarchy(countryId, governorateId, areaId) {
  const area = await prisma.area.findUnique({
    where: { id: areaId },
    include: { governorate: { include: { country: true } } },
  });
  if (!area || !area.isActive) {
    throw new AppError('Selected area/district does not exist.', 400, 'INVALID_AREA');
  }
  if (area.governorateId !== governorateId) {
    throw new AppError('Selected area does not belong to the chosen governorate.', 400, 'AREA_GOV_MISMATCH');
  }
  if (area.governorate.countryId !== countryId) {
    throw new AppError('Selected governorate does not belong to the chosen country.', 400, 'GOV_COUNTRY_MISMATCH');
  }
  return area;
}

/**
 * Controlled location change policy (locked for 90 days after initial selection or change).
 */
async function setOrUpdateMembership(userId, { countryId, governorateId, areaId }) {
  await validateLocationHierarchy(countryId, governorateId, areaId);
  const existing = await prisma.regionalMembership.findUnique({ where: { userId } });

  if (existing && existing.areaId === areaId) {
    return existing;
  }

  if (existing && existing.lockedUntil > new Date()) {
    throw new AppError(
      `Location changes are locked until ${existing.lockedUntil.toISOString().slice(0, 10)} to preserve Regional Wars fairness.`,
      403,
      'LOCATION_LOCKED'
    );
  }

  const lockedUntil = new Date(Date.now() + LOCATION_LOCK_DAYS * 24 * 60 * 60 * 1000);
  const membership = await prisma.regionalMembership.upsert({
    where: { userId },
    create: {
      userId,
      countryId,
      governorateId,
      areaId,
      changesCount: 0,
      lockedUntil,
    },
    update: {
      countryId,
      governorateId,
      areaId,
      changesCount: { increment: 1 },
      lockedUntil,
    },
    include: { country: true, governorate: true, area: true },
  });

  invalidateRegionalCache();
  return membership;
}

/**
 * Resolve Gameweek context for CURRENT_GW, PREVIOUS_GW, MONTHLY, or SEASON.
 */
async function resolvePeriodContext(period = 'SEASON') {
  const normalized = String(period || 'SEASON').toUpperCase();
  const gameweeks = await prisma.gameweek.findMany({ orderBy: { number: 'asc' } });
  const currentGw = gameweeks.find((g) => g.isCurrent) || gameweeks[gameweeks.length - 1] || null;
  let previousGw = null;
  if (currentGw) {
    previousGw = gameweeks.filter((g) => g.number < currentGw.number).slice(-1)[0] || null;
  }

  return {
    period: ['CURRENT_GW', 'PREVIOUS_GW', 'MONTHLY', 'SEASON'].includes(normalized)
      ? normalized
      : 'SEASON',
    currentGw,
    previousGw,
  };
}

/**
 * Load all eligible members with their official Fantasy points for the chosen period.
 * Eligibility: not suspended, has RegionalMembership, has confirmed FantasyTeam.
 * Never returns private email, phone, or passwordHash.
 */
async function loadEligibleEntries(period = 'SEASON') {
  const cacheKey = `entries:${period}`;
  const cached = getCached(cacheKey);
  if (cached) return cached;

  const ctx = await resolvePeriodContext(period);

  const memberships = await prisma.regionalMembership.findMany({
    where: {
      user: {
        isSuspended: false,
        fantasyTeam: { isConfirmed: true },
      },
    },
    include: {
      country: true,
      governorate: true,
      area: true,
      user: {
        select: {
          id: true,
          username: true,
          profile: { select: { fullName: true, avatarUrl: true } },
          fantasyTeam: {
            select: {
              id: true,
              name: true,
              totalPoints: true,
              gameweekScores: {
                select: {
                  gameweekId: true,
                  netPoints: true,
                  createdAt: true,
                  gameweek: { select: { number: true, deadline: true } },
                },
              },
            },
          },
        },
      },
    },
  });

  const now = new Date();
  const currentMonth = `${now.getUTCFullYear()}-${String(now.getUTCMonth() + 1).padStart(2, '0')}`;

  const rows = memberships.map((m) => {
    const team = m.user.fantasyTeam;
    const gwScores = team?.gameweekScores || [];

    const currentGwScore = ctx.currentGw
      ? gwScores.find((s) => s.gameweekId === ctx.currentGw.id)?.netPoints || 0
      : 0;
    const prevGwScore = ctx.previousGw
      ? gwScores.find((s) => s.gameweekId === ctx.previousGw.id)?.netPoints || 0
      : 0;
    const monthlyScore = gwScores
      .filter((s) => {
        const dt = s.gameweek?.deadline || s.createdAt;
        if (!dt) return false;
        const d = new Date(dt);
        return `${d.getUTCFullYear()}-${String(d.getUTCMonth() + 1).padStart(2, '0')}` === currentMonth;
      })
      .reduce((acc, s) => acc + (s.netPoints || 0), 0);

    const seasonPoints = team?.totalPoints || 0;

    let periodPoints = seasonPoints;
    if (ctx.period === 'CURRENT_GW') periodPoints = currentGwScore;
    if (ctx.period === 'PREVIOUS_GW') periodPoints = prevGwScore;
    if (ctx.period === 'MONTHLY') periodPoints = monthlyScore;

    return {
      userId: m.user.id,
      username: m.user.username || m.user.profile?.fullName || 'Manager',
      fullName: m.user.profile?.fullName || 'Manager',
      avatarUrl: m.user.profile?.avatarUrl || null,
      teamName: team?.name || 'EFL Team',
      countryId: m.countryId,
      countryName: m.country.name,
      countryNameAr: m.country.nameAr,
      countryCode: m.country.code,
      flagEmoji: m.country.flagEmoji,
      governorateId: m.governorateId,
      governorateName: m.governorate.name,
      governorateNameAr: m.governorate.nameAr,
      areaId: m.areaId,
      areaName: m.area.name,
      areaNameAr: m.area.nameAr,
      points: periodPoints,
      gwPoints: currentGwScore,
      prevGwPoints: prevGwScore,
      seasonPoints,
    };
  });

  return setCached(cacheKey, { ctx, rows });
}

function rankIndividuals(rows, currentUserId) {
  const sorted = [...rows].sort((a, b) => {
    if (b.points !== a.points) return b.points - a.points;
    return b.seasonPoints - a.seasonPoints;
  });
  const ranked = sorted.map((r, i) => ({
    rank: i + 1,
    userId: r.userId,
    username: r.username,
    teamName: r.teamName,
    avatarUrl: r.avatarUrl,
    areaName: r.areaName,
    governorateName: r.governorateName,
    countryName: r.countryName,
    flagEmoji: r.flagEmoji,
    points: r.points,
    gwPoints: r.gwPoints,
    seasonPoints: r.seasonPoints,
    isYou: r.userId === currentUserId,
  }));
  const myEntry = ranked.find((x) => x.isYou) || null;
  return { ranked, myEntry };
}

module.exports = {
  LOCATION_LOCK_DAYS,
  invalidateRegionalCache,
  aggregateEntities,
  paginate,
  validateLocationHierarchy,
  setOrUpdateMembership,
  resolvePeriodContext,
  loadEligibleEntries,
  rankIndividuals,
};
