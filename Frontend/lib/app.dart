import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/constants/app_constants.dart';
import 'core/state/app_state.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/app_localizations.dart';
import 'screens/splash/splash_screen.dart';

class UniStoreApp extends StatelessWidget {
  const UniStoreApp({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      child: const _UniStoreMaterialApp(),
    );
  }
}

class _UniStoreMaterialApp extends StatelessWidget {
  const _UniStoreMaterialApp();

  @override
  Widget build(BuildContext context) {
    // Depends on AppState so locale / dark-mode switches rebuild instantly.
    final app = AppScope.of(context);

    return MaterialApp(
      title: 'UniStore',
      debugShowCheckedModeBanner: false,
      locale: app.locale,
      supportedLocales: AppConstants.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      themeMode: app.darkMode ? ThemeMode.dark : ThemeMode.light,
      theme: AppTheme.light(Brightness.light),
      darkTheme: AppTheme.light(Brightness.dark),
      home: const SplashScreen(),
    );
  }
}