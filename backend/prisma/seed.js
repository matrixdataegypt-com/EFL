/**
 * Development Seed Script for EFL – Egyptian Fantasy League
 * Seeds configurable scoring rules, power chips, sample Egyptian Premier League clubs/players/fixtures,
 * a global league, rewards, and a demo manager account so local development works out of the box.
 * Live football data should always be synced via `npm run sync:football` with API-Football V3.
 */

const bcrypt = require('bcryptjs');
const { PrismaClient } = require('@prisma/client');
const { DEFAULT_SCORING_RULES } = require('../src/services/scoringEngine');

const prisma = new PrismaClient();

async function main() {
  console.log('Seeding EFL database...');

  // 1. Configurable Scoring Rules
  await prisma.scoringConfig.upsert({
    where: { id: 'default' },
    create: {
      id: 'default',
      rulesJson: DEFAULT_SCORING_RULES,
      description: 'Official EFL 2026/27 Scoring Rules',
    },
    update: { rulesJson: DEFAULT_SCORING_RULES },
  });

  // 2. Power Chips
  const chipDefs = [
    {
      code: 'WILDCARD',
      name: 'Wildcard',
      nameAr: 'الوايلد كارد',
      description: 'Make unlimited permanent transfers without any points deduction before the deadline.',
      descAr: 'قم بعدد غير محدود من الانتقالات الدائمة بدون خصم نقاط قبل الموعد النهائي.',
    },
    {
      code: 'FREE_HIT',
      name: 'Free Hit',
      nameAr: 'الضربة الحرة',
      description: 'Build a temporary squad for one gameweek only. Your previous squad returns automatically.',
      descAr: 'كوّن تشكيلة مؤقتة لجولة واحدة فقط وتعود تشكيلتك السابقة تلقائياً في الجولة التالية.',
    },
    {
      code: 'TRIPLE_CAPTAIN',
      name: 'Triple Captain',
      nameAr: 'الكابتن الثلاثي',
      description: 'Your captain scores 3x points instead of 2x for this gameweek.',
      descAr: 'يحصل الكابتن على 3 أضعاف النقاط بدلاً من الضعف في هذه الجولة.',
    },
    {
      code: 'BENCH_BOOST',
      name: 'Bench Boost',
      nameAr: 'تعزيز الدكة',
      description: 'Points scored by your 4 bench players count toward your gameweek total.',
      descAr: 'تُحتسب نقاط لاعبي الدكة الأربعة ضمن مجموع نقاطك في هذه الجولة.',
    },
  ];
  for (const c of chipDefs) {
    await prisma.chip.upsert({
      where: { code: c.code },
      create: c,
      update: c,
    });
  }

  // 3. Clubs (Development Reference Set — IDs aligned with API-Football style)
  const clubDefs = [
    { apiTeamId: 1029, name: 'Al Ahly', nameAr: 'الأهلي', shortCode: 'AHL', primaryColor: '#C62828', venue: 'Cairo International Stadium', rank: 1, points: 42 },
    { apiTeamId: 1040, name: 'Zamalek', nameAr: 'الزمالك', shortCode: 'ZAM', primaryColor: '#FFFFFF', venue: 'Cairo International Stadium', rank: 2, points: 39 },
    { apiTeamId: 1030, name: 'Pyramids', nameAr: 'بيراميدز', shortCode: 'PYR', primaryColor: '#1565C0', venue: '30 June Stadium', rank: 3, points: 37 },
    { apiTeamId: 1033, name: 'Al Masry', nameAr: 'المصري', shortCode: 'MAS', primaryColor: '#007B4F', venue: 'Borg El Arab Stadium', rank: 4, points: 31 },
    { apiTeamId: 1032, name: 'Al Ittihad', nameAr: 'الاتحاد السكندري', shortCode: 'ITH', primaryColor: '#1E3A5F', venue: 'Alexandria Stadium', rank: 5, points: 28 },
    { apiTeamId: 1035, name: 'Ismaily', nameAr: 'الإسماعيلي', shortCode: 'ISM', primaryColor: '#D6A63C', venue: 'Ismailia Stadium', rank: 6, points: 24 },
  ];

  const clubs = {};
  for (const c of clubDefs) {
    clubs[c.shortCode] = await prisma.club.upsert({
      where: { apiTeamId: c.apiTeamId },
      create: { ...c, season: 2026 },
      update: { ...c, season: 2026 },
    });
  }

  // 4. Official Global League
  await prisma.fantasyLeague.upsert({
    where: { code: 'EFL-GLOBAL' },
    create: {
      name: 'Egypt Overall Leaderboard',
      code: 'EFL-GLOBAL',
      type: 'GLOBAL',
      isOfficial: true,
      description: 'Official global ranking for all Egyptian Fantasy League managers.',
    },
    update: {},
  });

  // 5. Rewards
  const rewardDefs = [
    {
      id: 'reward-niletel-cup',
      title: 'NileTel Golden Cup',
      titleAr: 'كأس نايل تيل الذهبي',
      sponsor: 'NileTel',
      description: 'Top 10 managers win Cairo Derby VIP tickets and flagship smartphones.',
      gwRange: 'GW 12–16',
      deadline: new Date('2027-01-25T17:30:00Z'),
      status: 'ACTIVE',
      prizesJson: [
        { place: '1st Place', prize: 'VIP Derby Tickets + Smartphone' },
        { place: '2nd – 5th Place', prize: 'Signed Official Club Jersey' },
        { place: 'Top 50', prize: '20GB Data Voucher' },
      ],
    },
    {
      id: 'reward-derby-challenge',
      title: 'Weekly Derby Challenge',
      titleAr: 'تحدي الديربي الأسبوعي',
      sponsor: 'DeltaTech',
      description: 'Highest GW 18 score wins an official club jersey and smartwatch.',
      gwRange: 'GW 12',
      deadline: new Date('2026-12-20T17:30:00Z'),
      status: 'ACTIVE',
      prizesJson: [
        { place: '1st Place', prize: 'Official Club Jersey + Smartwatch' },
        { place: '2nd – 10th Place', prize: 'Smartwatch' },
      ],
    },
  ];
  for (const r of rewardDefs) {
    await prisma.reward.upsert({
      where: { id: r.id },
      create: r,
      update: r,
    });
  }

  // 6. Demo Admin/Manager Accounts (optional dev login)
  const superAdminEmail = 'admin@efl.eg';
  const existingAdmin = await prisma.user.findUnique({ where: { email: superAdminEmail } });
  if (!existingAdmin) {
    const adminHash = await bcrypt.hash('Admin@2026!', 10);
    await prisma.user.create({
      data: {
        email: superAdminEmail,
        passwordHash: adminHash,
        role: 'ADMIN',
        isVerified: true,
        profile: {
          create: {
            fullName: 'EFL Admin',
            favoriteClubId: clubs.AHL.id,
          },
        },
      },
    });
  }

  const adminEmail = 'demo@efl.eg';
  const existingDemo = await prisma.user.findUnique({ where: { email: adminEmail } });
  if (!existingDemo) {
    const hash = await bcrypt.hash('Demo@2026!', 10);
    await prisma.user.create({
      data: {
        email: adminEmail,
        phone: '+201004829104',
        passwordHash: hash,
        isVerified: true,
        profile: {
          create: {
            fullName: 'Karim Mansour',
            favoriteClubId: clubs.AHL.id,
          },
        },
      },
    });
  }

  console.log('Seed completed successfully.');
  console.log('Next step: Configure APISPORTS_API_KEY in backend/.env and run `npm run sync:football`.');
}

main()
  .catch((err) => {
    console.error('Seed error:', err);
    process.exit(1);
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
