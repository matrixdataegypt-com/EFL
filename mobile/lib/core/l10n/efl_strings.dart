/// Bilingual English / Arabic (RTL) string dictionary for EFL Mobile.
class EflStrings {
  final String lang;
  const EflStrings(this.lang);

  bool get isAr => lang == 'ar';

  String tr(String en, String ar) => isAr ? ar : en;

  String get appTitle => tr('Egyptian Fantasy League', 'دوري الفانتازي المصري');
  String get seasonTag => tr('EFL · 2026/27', 'EFL · ٢٠٢٦/٢٧');
  String get langToggle => isAr ? 'EN' : 'عربي';

  // Bottom Nav
  String get navHome => tr('Home', 'الرئيسية');
  String get navMyTeam => tr('My Team', 'فريقي');
  String get navTransfers => tr('Transfers', 'الانتقالات');
  String get navLeagues => tr('Leagues', 'الدوريات');
  String get navProfile => tr('Profile', 'حسابي');

  // Auth
  String get heroTitle => tr('Build Your Egyptian Dream XI', 'كوّن تشكيلتك المثالية للدوري المصري');
  String get heroSubtitle => tr(
        'Free-to-play official fantasy football for the Egyptian Premier League.',
        'لعبة الفانتازي الرسمية المجانية للدوري المصري الممتاز.',
      );
  String get register => tr('Register', 'تسجيل');
  String get login => tr('Login', 'دخول');
  String get verifyOtp => tr('Verify OTP', 'تأكيد الرمز');
  String get fullName => tr('Full Name', 'الاسم الكامل');
  String get mobileNumber => tr('Mobile Number (+20)', 'رقم الهاتف (+20)');
  String get emailAddress => tr('Email Address', 'البريد الإلكتروني');
  String get password => tr('Password', 'كلمة المرور');
  String get createAccount => tr('Create Account & Continue', 'إنشاء حساب والمتابعة');
  String get signIn => tr('Sign In', 'تسجيل الدخول');

  // Home
  String get manageTeam => tr('Manage Team', 'إدارة الفريق');
  String get overallPoints => tr('Overall Points', 'إجمالي النقاط');
  String get gwPoints => tr('GW Points', 'نقاط الجولة');
  String get overallRank => tr('Overall Rank', 'الترتيب العام');
  String get gwRank => tr('Gameweek Rank', 'ترتيب الجولة');
  String get squadValue => tr('Squad Value', 'قيمة التشكيلة');
  String get inTheBank => tr('In The Bank', 'في الخزينة');
  String get liveFixtures => tr('Live & Fixtures', 'مباشر والمباريات');
  String get recentResults => tr('Recent Results', 'آخر النتائج');
  String get topPerformers => tr('Top Performers', 'أبرز اللاعبين');
  String get transferMarket => tr('Transfer Market', 'سوق الانتقالات');

  // My Team
  String get saveTeam => tr('Save Team', 'حفظ التشكيلة');
  String get chips => tr('Chips', 'الخواص');
  String get substitutesBench => tr('Substitutes Bench', 'دكة البدلاء');
  String get captainPerformance => tr('Captain Performance', 'أداء الكابتن');

  // Transfers
  String get freeTransfers => tr('Free Transfers', 'انتقالات مجانية');
  String get history => tr('History', 'السجل');
  String get compare => tr('Compare', 'مقارنة');
  String get sync => tr('Sync', 'تحديث');
  String get confirmTransfer => tr('Confirm Transfer', 'تأكيد الانتقال');
  String get searchHint => tr('Search player or club...', 'ابحث عن لاعب أو نادي...');

  // Settings
  String get profileSettings => tr('Profile & Settings', 'الملف والإعدادات');
  String get appLanguage => tr('App Language', 'لغة التطبيق');
  String get darkMode => tr('Dark Mode', 'الوضع الداكن');
  String get notificationsCenter => tr('Notifications Center', 'مركز الإشعارات');
  String get rulesScoring => tr('Rules & Scoring', 'القوانين والنقاط');
  String get rewardsCenter => tr('Rewards Center', 'مركز الجوائز');
  String get gameweekCenter => tr('Gameweek Center', 'مركز الجولة');
  String get privacyPolicy => tr('Privacy Policy', 'سياسة الخصوصية');
  String get aboutEfl => tr('About EFL', 'عن دوري الفانتازي المصري');
  String get lastUpdatedLabel => tr('Last Updated: Dec 19, 2026', 'آخر تحديث: 19 ديسمبر 2026');
  String get logout => tr('Log Out', 'تسجيل الخروج');
}
