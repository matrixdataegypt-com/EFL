import 'package:intl/intl.dart';

/// EFL Fantasy Economy & Currency Formatting (Egyptian Pounds - EGP)
class EflCurrency {
  EflCurrency._();

  static const double initialBudgetMillions = 120.0;
  static const int initialBudgetEgp = 120000000;

  /// Compact display: `EGP 120.0M` (EN) or `120.0 مليون ج.م` (AR)
  static String formatMillions(num? millions, {bool isArabic = false}) {
    final val = (millions ?? 0).toDouble().toStringAsFixed(1);
    return isArabic ? '$val مليون ج.م' : 'EGP ${val}M';
  }

  /// Full display: `EGP 120,000,000` (EN) or `120,000,000 جنيه مصري` (AR)
  static String formatFull(num? millions, {bool isArabic = false}) {
    final egp = ((millions ?? 0).toDouble() * 1000000).round();
    final formatted = NumberFormat('#,###', 'en_US').format(egp);
    return isArabic ? '$formatted جنيه مصري' : 'EGP $formatted';
  }
}
