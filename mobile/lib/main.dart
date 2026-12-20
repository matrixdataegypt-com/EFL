import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/router/app_router.dart';
import 'core/theme/efl_colors.dart';
import 'core/theme/efl_theme.dart';
import 'providers/app_providers.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Prevent unhandled widget errors from rendering a blank/black screen
  ErrorWidget.builder = (FlutterErrorDetails details) {
    return Material(
      color: EflColors.navyDark,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Icon(Icons.error_outline, color: EflColors.gold, size: 48),
              SizedBox(height: 12),
              Text(
                'Something went wrong on this screen.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800),
              ),
              SizedBox(height: 6),
              Text(
                'Please go back and try again.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70, fontSize: 13),
              ),
            ],
          ),
        ),
      ),
    );
  };

  runApp(const ProviderScope(child: EflApp()));
}

class EflApp extends ConsumerWidget {
  const EflApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'EFL – Egyptian Fantasy League',
      debugShowCheckedModeBanner: false,
      theme: EflTheme.light(isArabic: settings.isArabic),
      darkTheme: EflTheme.dark(isArabic: settings.isArabic),
      themeMode: settings.themeMode,
      locale: Locale(settings.language),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: router,
    );
  }
}
