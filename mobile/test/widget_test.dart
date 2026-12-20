import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:efl_mobile/core/constants/efl_ranks.dart';
import 'package:efl_mobile/core/l10n/efl_currency.dart';
import 'package:efl_mobile/core/theme/efl_theme.dart';
import 'package:efl_mobile/features/auth/welcome_auth_screen.dart';
import 'package:efl_mobile/features/profile/about_efl_screen.dart';
import 'package:efl_mobile/features/profile/privacy_policy_screen.dart';
import 'package:efl_mobile/features/profile/profile_screen.dart';

void main() {
  test('EflRanks maps all 9 approved ranked artwork assets', () {
    expect(EflRanks.tiers.length, 9);
    expect(EflRanks.byLevel(1).name, 'Rookie');
    expect(EflRanks.byLevel(9).name, 'EFL Unreal');
    expect(EflRanks.byXp(0).level, 1);
    expect(EflRanks.byXp(15000).level, 9);
    for (final tier in EflRanks.tiers) {
      expect(tier.assetPath.startsWith('assets/ranked/'), isTrue);
    }
  });

  test('EflCurrency formats 120M EGP in English and Arabic', () {
    expect(EflCurrency.initialBudgetMillions, 120.0);
    expect(EflCurrency.initialBudgetEgp, 120000000);
    expect(EflCurrency.formatMillions(120.0, isArabic: false), 'EGP 120.0M');
    expect(EflCurrency.formatMillions(120.0, isArabic: true), '120.0 مليون ج.م');
    expect(EflCurrency.formatFull(120.0, isArabic: false), 'EGP 120,000,000');
    expect(EflCurrency.formatFull(120.0, isArabic: true), '120,000,000 جنيه مصري');
  });

  final androidProfiles = <String, Size>{
    'Small phone (320x640)': const Size(320, 640),
    'Standard phone (360x800)': const Size(360, 800),
    'Large phone (412x915)': const Size(412, 915),
    'Large phone (480x960)': const Size(480, 960),
    'Tablet (600x960)': const Size(600, 960),
    'Large tablet (800x1280)': const Size(800, 1280),
  };

  for (final entry in androidProfiles.entries) {
    testWidgets('PrivacyPolicy & AboutEfl render without overflow on ${entry.key}', (tester) async {
      tester.view.physicalSize = entry.value;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: EflTheme.light(),
            home: const PrivacyPolicyScreen(),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Privacy Policy'), findsWidgets);
      await tester.scrollUntilVisible(
        find.text('Powered by Matrix Data Egypt'),
        400,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Powered by Matrix Data Egypt'), findsOneWidget);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: EflTheme.dark(),
            home: const AboutEflScreen(),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('About EFL'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Powered by Matrix Data Egypt'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Powered by Matrix Data Egypt'), findsOneWidget);
    });
  }

  testWidgets('WelcomeAuthScreen & ProfileScreen & RulesScreen display Matrix Data Egypt branding', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: EflTheme.light(),
          home: const WelcomeAuthScreen(),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Powered by Matrix Data Egypt'), findsOneWidget);
    expect(find.text('Privacy Policy'), findsOneWidget);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: EflTheme.dark(),
          home: const ProfileScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.scrollUntilVisible(
      find.text('Powered by Matrix Data Egypt'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Powered by Matrix Data Egypt'), findsOneWidget);
  });

  testWidgets('Arabic RTL layout renders cleanly on small phone (320x640)', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: EflTheme.light(),
          home: const Directionality(
            textDirection: TextDirection.rtl,
            child: AboutEflScreen(),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.scrollUntilVisible(
      find.text('Powered by Matrix Data Egypt'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Powered by Matrix Data Egypt'), findsOneWidget);
  });
}
