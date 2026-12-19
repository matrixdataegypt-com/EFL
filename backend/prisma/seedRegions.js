/**
 * Seeds the EFL Regional Wars Geographical Hierarchy:
 * - Egypt (all 27 Governorates + major districts/areas)
 * - Additional participating international countries (multi-country support)
 * Safe to run multiple times (uses upserts).
 */

const { PrismaClient } = require('@prisma/client');
const prisma = new PrismaClient();

const COUNTRIES_DATA = [
  {
    code: 'EG',
    name: 'Egypt',
    nameAr: 'مصر',
    flagEmoji: '🇪🇬',
    governorates: [
      {
        code: 'CAI', name: 'Cairo', nameAr: 'القاهرة',
        areas: [
          ['Maadi', 'المعادي'], ['Nasr City', 'مدينة نصر'], ['Heliopolis', 'مصر الجديدة'],
          ['New Cairo', 'القاهرة الجديدة'], ['Zamalek', 'الزمالك'], ['Shubra', 'شبرا'],
          ['Ain Shams', 'عين شمس'], ['Helwan', 'حلوان'], ['Mokattam', 'المقطم'],
          ['Downtown', 'وسط البلد'], ['Madinaty', 'مدينتي'], ['Shorouk', 'الشروق'],
        ],
      },
      {
        code: 'GIZ', name: 'Giza', nameAr: 'الجيزة',
        areas: [
          ['Dokki', 'الدقي'], ['Mohandessin', 'المهندسين'], ['6th of October', '6 أكتوبر'],
          ['Sheikh Zayed', 'الشيخ زايد'], ['Haram', 'الهرم'], ['Faisal', 'فيصل'],
          ['Imbaba', 'إمبابة'], ['Agouza', 'العجوزة'],
        ],
      },
      {
        code: 'ALX', name: 'Alexandria', nameAr: 'الإسكندرية',
        areas: [
          ['Smouha', 'سموحة'], ['Miami', 'ميامي'], ['Sidi Gaber', 'سيدي جابر'],
          ['Gleem', 'جليم'], ['Stanley', 'ستانلي'], ['Sporting', 'سبورتنج'],
          ['Agami', 'العجمي'], ['Borg El Arab', 'برج العرب'],
        ],
      },
      {
        code: 'DAK', name: 'Dakahlia', nameAr: 'الدقهلية',
        areas: [['Mansoura', 'المنصورة'], ['Talkha', 'طلخا'], ['Mit Ghamr', 'ميت غمر'], ['Sinbillawin', 'السنبلاوين']],
      },
      {
        code: 'SHR', name: 'Sharqia', nameAr: 'الشرقية',
        areas: [['Zagazig', 'الزقازيق'], ['10th of Ramadan', 'العاشر من رمضان'], ['Bilbeis', 'بلبيس'], ['Abu Hammad', 'أبو حماد']],
      },
      {
        code: 'QAL', name: 'Qalyubia', nameAr: 'القليوبية',
        areas: [['Banha', 'بنها'], ['Shubra El Kheima', 'شبرا الخيمة'], ['Obour', 'العبور'], ['Qalyub', 'قليوب']],
      },
      {
        code: 'GHR', name: 'Gharbia', nameAr: 'الغربية',
        areas: [['Tanta', 'طنطا'], ['El Mahalla El Kubra', 'المحلة الكبرى'], ['Kafr El Zayat', 'كفر الزيات'], ['Zifta', 'زفتى']],
      },
      {
        code: 'MNF', name: 'Monufia', nameAr: 'المنوفية',
        areas: [['Shibin El Kom', 'شبين الكوم'], ['Sadat City', 'مدينة السادات'], ['Menouf', 'منوف'], ['Ashmoun', 'أشمون']],
      },
      {
        code: 'BHR', name: 'Beheira', nameAr: 'البحيرة',
        areas: [['Damanhur', 'دمنهور'], ['Kafr El Dawwar', 'كفر الدوار'], ['Rashid', 'رشيد']],
      },
      {
        code: 'KFS', name: 'Kafr El Sheikh', nameAr: 'كفر الشيخ',
        areas: [['Kafr El Sheikh City', 'مدينة كفر الشيخ'], ['Desouk', 'دسوق'], ['Baltim', 'بلطيم']],
      },
      {
        code: 'DMT', name: 'Damietta', nameAr: 'دمياط',
        areas: [['Damietta City', 'مدينة دمياط'], ['New Damietta', 'دمياط الجديدة'], ['Ras El Bar', 'رأس البر']],
      },
      {
        code: 'PTS', name: 'Port Said', nameAr: 'بورسعيد',
        areas: [['Al Sharq', 'الشرق'], ['Port Fouad', 'بورفؤاد'], ['Al Arab', 'العرب']],
      },
      {
        code: 'ISM', name: 'Ismailia', nameAr: 'الإسماعيلية',
        areas: [['Ismailia City', 'مدينة الإسماعيلية'], ['Fayed', 'فايد'], ['Qantara', 'القنطرة']],
      },
      {
        code: 'SUZ', name: 'Suez', nameAr: 'السويس',
        areas: [['Arbaeen', 'الأربعين'], ['Faisal District', 'حي فيصل'], ['Ain Sokhna', 'العين السخنة']],
      },
      {
        code: 'FYM', name: 'Faiyum', nameAr: 'الفيوم',
        areas: [['Faiyum City', 'مدينة الفيوم'], ['Sinnuris', 'سنورس'], ['Ibshaway', 'إبشواي']],
      },
      {
        code: 'BNS', name: 'Beni Suef', nameAr: 'بني سويف',
        areas: [['Beni Suef City', 'مدينة بني سويف'], ['Al Wasta', 'الواسطى'], ['Nasser', 'ناصر']],
      },
      {
        code: 'MNY', name: 'Minya', nameAr: 'المنيا',
        areas: [['Minya City', 'مدينة المنيا'], ['Mallawi', 'ملوي'], ['Samalut', 'سمالوط']],
      },
      {
        code: 'ASY', name: 'Asyut', nameAr: 'أسيوط',
        areas: [['Asyut City', 'مدينة أسيوط'], ['New Asyut', 'أسيوط الجديدة'], ['Dairut', 'ديروط']],
      },
      {
        code: 'SOH', name: 'Sohag', nameAr: 'سوهاج',
        areas: [['Sohag City', 'مدينة سوهاج'], ['Akhmim', 'أخميم'], ['Girga', 'جرجا']],
      },
      {
        code: 'QNA', name: 'Qena', nameAr: 'قنا',
        areas: [['Qena City', 'مدينة قنا'], ['Nag Hammadi', 'نجع حمادي'], ['Qus', 'قوص']],
      },
      {
        code: 'LUX', name: 'Luxor', nameAr: 'الأقصر',
        areas: [['Luxor City', 'مدينة الأقصر'], ['Esna', 'إسنا'], ['Armant', 'أرمنت']],
      },
      {
        code: 'ASW', name: 'Aswan', nameAr: 'أسوان',
        areas: [['Aswan City', 'مدينة أسوان'], ['Kom Ombo', 'كوم أمبو'], ['Edfu', 'إدفو']],
      },
      {
        code: 'RDS', name: 'Red Sea', nameAr: 'البحر الأحمر',
        areas: [['Hurghada', 'الغردقة'], ['El Gouna', 'الجونة'], ['Safaga', 'سفاجا'], ['Marsa Alam', 'مرسى علم']],
      },
      {
        code: 'NVL', name: 'New Valley', nameAr: 'الوادي الجديد',
        areas: [['Kharga', 'الخارجة'], ['Dakhla', 'الداخلة']],
      },
      {
        code: 'MTR', name: 'Matrouh', nameAr: 'مطروح',
        areas: [['Marsa Matrouh', 'مرسى مطروح'], ['El Alamein', 'العلمين'], ['Siwa', 'سيوة']],
      },
      {
        code: 'NSN', name: 'North Sinai', nameAr: 'شمال سيناء',
        areas: [['Arish', 'العريش'], ['Bir al-Abd', 'بئر العبد']],
      },
      {
        code: 'SSN', name: 'South Sinai', nameAr: 'جنوب سيناء',
        areas: [['Sharm El Sheikh', 'شرم الشيخ'], ['Dahab', 'دهب'], ['Nuweiba', 'نويبع']],
      },
    ],
  },
  {
    code: 'SA',
    name: 'Saudi Arabia',
    nameAr: 'السعودية',
    flagEmoji: '🇸🇦',
    governorates: [
      { code: 'RUH', name: 'Riyadh', nameAr: 'الرياض', areas: [['Al Olaya', 'العليا'], ['Al Malaz', 'الملز']] },
      { code: 'JED', name: 'Jeddah', nameAr: 'جدة', areas: [['Al Hamra', 'الحمراء'], ['Al Rawdah', 'الروضة']] },
    ],
  },
  {
    code: 'AE',
    name: 'United Arab Emirates',
    nameAr: 'الإمارات',
    flagEmoji: '🇦🇪',
    governorates: [
      { code: 'DXB', name: 'Dubai', nameAr: 'دبي', areas: [['Dubai Marina', 'دبي مارينا'], ['Downtown Dubai', 'وسط مدينة دبي']] },
      { code: 'AUH', name: 'Abu Dhabi', nameAr: 'أبوظبي', areas: [['Al Reem', 'الريم'], ['Khalifa City', 'مدينة خليفة']] },
    ],
  },
  {
    code: 'KW',
    name: 'Kuwait',
    nameAr: 'الكويت',
    flagEmoji: '🇰🇼',
    governorates: [
      { code: 'KWT', name: 'Al Asimah', nameAr: 'العاصمة', areas: [['Kuwait City', 'مدينة الكويت'], ['Salmiya', 'السالمية']] },
    ],
  },
  {
    code: 'JO',
    name: 'Jordan',
    nameAr: 'الأردن',
    flagEmoji: '🇯🇴',
    governorates: [
      { code: 'AMM', name: 'Amman', nameAr: 'عمّان', areas: [['Abdoun', 'عبدون'], ['Sweifieh', 'الصويفية']] },
    ],
  },
  {
    code: 'GB',
    name: 'United Kingdom',
    nameAr: 'المملكة المتحدة',
    flagEmoji: '🇬🇧',
    governorates: [
      { code: 'LDN', name: 'London', nameAr: 'لندن', areas: [['Camden', 'كامدن'], ['Westminster', 'وستمنستر']] },
    ],
  },
];

async function seedRegions() {
  let countries = 0;
  let governorates = 0;
  let areas = 0;

  for (const c of COUNTRIES_DATA) {
    const country = await prisma.country.upsert({
      where: { code: c.code },
      create: { code: c.code, name: c.name, nameAr: c.nameAr, flagEmoji: c.flagEmoji },
      update: { name: c.name, nameAr: c.nameAr, flagEmoji: c.flagEmoji },
    });
    countries++;

    for (const g of c.governorates) {
      const gov = await prisma.governorate.upsert({
        where: { countryId_code: { countryId: country.id, code: g.code } },
        create: { countryId: country.id, code: g.code, name: g.name, nameAr: g.nameAr },
        update: { name: g.name, nameAr: g.nameAr },
      });
      governorates++;

      for (const [name, nameAr] of g.areas) {
        await prisma.area.upsert({
          where: { governorateId_name: { governorateId: gov.id, name } },
          create: { governorateId: gov.id, name, nameAr },
          update: { nameAr },
        });
        areas++;
      }
    }
  }

  console.log(`Regional hierarchy seeded: ${countries} countries, ${governorates} governorates, ${areas} areas.`);
}

if (require.main === module) {
  seedRegions()
    .catch((err) => {
      console.error('Region seed error:', err);
      process.exit(1);
    })
    .finally(async () => {
      await prisma.$disconnect();
    });
}

module.exports = { seedRegions };
