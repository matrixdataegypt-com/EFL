import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/efl_colors.dart';
import '../../providers/app_providers.dart';
import '../../shared/widgets/efl_app_bar.dart';
import '../../shared/widgets/efl_widgets.dart';

class PrivacyPolicyScreen extends ConsumerWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appSettingsProvider).strings;
    final isAr = s.isAr;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final sections = <_PolicySection>[
      _PolicySection(
        title: isAr ? '1. مقدمة' : '1. Introduction',
        body: isAr
            ? 'توضح سياسة الخصوصية هذه كيفية قيام تطبيق دوري الفانتازي المصري (EFL) بجمع واستخدام وحماية المعلومات الخاصة بك عند استخدام التطبيق على أجهزة أندرويد أو الويب.'
            : 'This Privacy Policy explains how the Egyptian Fantasy League (EFL) application collects, uses, and protects your information when you use the mobile or web application.',
      ),
      _PolicySection(
        title: isAr ? '2. المعلومات التي نجمعها' : '2. Information We Collect',
        body: isAr
            ? 'نجمع فقط المعلومات اللازمة لتشغيل حسابك وتجربة الفانتازي، وتشمل بيانات الحساب، التفضيلات الإقليمية المختارة يدوياً، ونشاطك داخل اللعبة.'
            : 'We collect only the information necessary to operate your account and Fantasy League experience, including account details, manually selected regional preferences, and in-game activity.',
      ),
      _PolicySection(
        title: isAr ? '3. المعلومات الشخصية' : '3. Personal Information',
        body: isAr
            ? 'عند التسجيل، قد تقدم الاسم الكامل (الاسم الأول والأخير)، البريد الإلكتروني، ورقم الهاتف اختيارياً.'
            : 'When registering, you provide your full name (first and last name), email address, and optionally your mobile phone number.',
      ),
      _PolicySection(
        title: isAr ? '4. معلومات الحساب' : '4. Account Information',
        body: isAr
            ? 'تشمل اسم المستخدم الاختياري، كلمة المرور المشفرة، النادي المفضل، لغة التطبيق، وضع المظهر (داكن/فاتح)، وإعدادات الظهور العام.'
            : 'Includes your optional username, hashed password, favorite Egyptian Premier League club, preferred language, theme preference, and public visibility setting.',
      ),
      _PolicySection(
        title: isAr ? '5. معلومات الموقع' : '5. Location Information',
        body: isAr
            ? 'لا يجمع التطبيق بيانات الموقع الجغرافي (GPS) من جهازك. يمكنك اختيارياً تحديد الدولة والمحافظة والمنطقة يدوياً للمشاركة في تصنيفات حرب المناطق.'
            : 'The application does NOT collect GPS or device location data. You may optionally select a Country, Governorate, and Area manually to participate in Regional Wars leaderboards.',
      ),
      _PolicySection(
        title: isAr ? '6. فريق الفانتازي ونشاط اللعبة' : '6. Fantasy Team and Game Activity',
        body: isAr
            ? 'نحفظ تشكيلة فريقك (15 لاعباً)، التشكيل الأساسي والبدلاء، الكابتن ونائب الكابتن، الانتقالات، الخواص المستخدمة، عضويات الدوريات، والنقاط المحسوبة.'
            : 'We store your 15-player squad, starting lineup and bench, captain/vice-captain choices, transfers, activated chips, league memberships, and calculated gameweek/season points.',
      ),
      _PolicySection(
        title: isAr ? '7. كيف نستخدم معلوماتك' : '7. How We Use Your Information',
        body: isAr
            ? 'تُستخدم بياناتك للمصادقة وإدارة الحساب، التحقق من قوانين التشكيلة والميزانية (120 مليون جنيه مصري)، حساب النقاط والترتيب، وإرسال إشعارات الجولات والمباريات.'
            : 'Your information is used to authenticate and manage your account, validate squad and budget rules (EGP 120,000,000), calculate points and rankings, and deliver gameweek notifications.',
      ),
      _PolicySection(
        title: isAr ? '8. تخزين البيانات والأمان' : '8. Data Storage and Security',
        body: isAr
            ? 'تُخزن كلمات المرور بشكل مشفر (bcrypt)، وتُدار الجلسات عبر رموز JWT، كما تُحفظ رموز الدخول محلياً في وحدة التخزين الآمن على جهازك. [PLACEHOLDER: تفاصيل الاستضافة والشهادات الأمنية قيد التأكيد]'
            : 'Passwords are stored using cryptographic hashing (bcrypt), sessions are authenticated via JWT tokens, and local auth tokens are stored in secure device storage. [PLACEHOLDER: Production hosting & security details to be confirmed]',
      ),
      _PolicySection(
        title: isAr ? '9. مشاركة البيانات والأطراف الثالثة' : '9. Data Sharing and Third Parties',
        body: isAr
            ? 'لا نبيع بياناتك الشخصية. يتم جلب بيانات المباريات والأندية واللاعبين عبر الخادم من مزود بيانات كرة القدم (SoccerDataAPI) دون إرسال بياناتك الشخصية إليه. تظهر أسماء الفرق والنقاط في الدوريات العامة وفقاً لإعدادات الظهور.'
            : 'We do not sell your personal data. Match, club, and player statistics are fetched server-side from our football data provider (SoccerDataAPI) without sending your personal information. Team names and scores appear on leaderboards based on your visibility settings.',
      ),
      _PolicySection(
        title: isAr ? '10. ملفات تعريف الارتباط والتحليلات' : '10. Cookies and Analytics',
        body: isAr
            ? 'لا يستخدم تطبيق الهاتف ملفات تعريف الارتباط الإعلانية أو حزم تحليلات خارجية. يُستخدم التخزين المحلي فقط لحفظ تفضيلات اللغة والمظهر وحالة تسجيل الدخول.'
            : 'The mobile application does not use advertising cookies or third-party analytics SDKs. Local storage is used strictly for language/theme preferences and authentication session state.',
      ),
      _PolicySection(
        title: isAr ? '11. حقوق المستخدم' : '11. User Rights',
        body: isAr
            ? 'يحق لك الوصول إلى بيانات ملفك الشخصي وتعديلها (مثل الاسم، النادي المفضل، اللغة، والظهور العام) من داخل التطبيق. [PLACEHOLDER: الحقوق القانونية الإضافية حسب النطاق الجغرافي قيد التأكيد]'
            : 'You may view and update your profile information (name, favorite club, language, and public visibility) directly within the app. [PLACEHOLDER: Jurisdiction-specific legal rights to be confirmed]',
      ),
      _PolicySection(
        title: isAr ? '12. حذف الحساب' : '12. Account Deletion',
        body: isAr
            ? 'لا يتوفر حالياً حذف ذاتي فوري للحساب من داخل التطبيق. لطلب حذف حسابك وبياناتك، يرجى التواصل عبر بيانات الاتصال أدناه. [PLACEHOLDER: آلية وبريد حذف الحساب قيد التأكيد]'
            : 'Immediate self-service account deletion is not currently available inside the app. To request deletion of your account and associated data, please use the contact channel below. [PLACEHOLDER: Dedicated deletion request email/workflow to be confirmed]',
      ),
      _PolicySection(
        title: isAr ? '13. الاحتفاظ بالبيانات' : '13. Data Retention',
        body: isAr
            ? 'نحتفظ ببيانات الحساب وفريق الفانتازي طوال فترة نشاط حسابك أو الموسم الرياضي. [PLACEHOLDER: مدة الاحتفاظ بالبيانات بعد الإغلاق قيد التأكيد]'
            : 'We retain your account and fantasy game data while your account remains active or for the duration of the competitive season. [PLACEHOLDER: Post-closure retention period to be confirmed]',
      ),
      _PolicySection(
        title: isAr ? '14. خصوصية الأطفال' : "14. Children's Privacy",
        body: isAr
            ? 'التطبيق غير موجه للأطفال دون السن القانوني المعمول به. بعض مسابقات الجوائز تتطلب التحقق من الإقامة والسن القانوني (18+). [PLACEHOLDER: سياسة العمر المحددة قيد التأكيد]'
            : 'The application is not directed to children below the applicable legal age. Certain prize competitions specify eligibility (18+). [PLACEHOLDER: Exact age threshold policy to be confirmed]',
      ),
      _PolicySection(
        title: isAr ? '15. التغييرات على هذه السياسة' : '15. Changes to This Policy',
        body: isAr
            ? 'قد نقوم بتحديث سياسة الخصوصية من وقت لآخر، وسيتم تحديث تاريخ آخر تعديل في أعلى هذه الصفحة.'
            : 'We may update this Privacy Policy from time to time. Any updates will be reflected by the Last Updated date shown on this page.',
      ),
      _PolicySection(
        title: isAr ? '16. معلومات الاتصال' : '16. Contact Information',
        body: isAr
            ? 'للاستفسارات المتعلقة بالخصوصية أو البيانات:\n[PLACEHOLDER: البريد الإلكتروني الرسمي للدعم]\n[PLACEHOLDER: عنوان الشركة / السجل القانوني – Matrix Data Egypt]'
            : 'For privacy or data inquiries:\n[PLACEHOLDER: Official Support Email]\n[PLACEHOLDER: Registered Company Address & Legal Details – Matrix Data Egypt]',
      ),
    ];

    return Scaffold(
      appBar: EflAppBar(
        title: s.privacyPolicy,
        subtitle: s.lastUpdatedLabel,
        showBack: true,
        showBell: false,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: EflColors.navy,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: EflColors.gold.withValues(alpha: 0.45)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.privacyPolicy,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    s.tr('Last Updated: December 19, 2026', 'آخر تحديث: 19 ديسمبر 2026'),
                    style: const TextStyle(
                      color: EflColors.gold,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            ...sections.map(
              (sec) => Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        sec.title,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: isDark ? EflColors.gold : EflColors.navy,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        sec.body,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.5,
                          color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.85),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const PoweredByMatrixWidget(),
          ],
        ),
      ),
    );
  }
}

class _PolicySection {
  final String title;
  final String body;
  const _PolicySection({required this.title, required this.body});
}
