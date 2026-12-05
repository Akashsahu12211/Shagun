import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shagun/core/localization/language.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shagun/core/router/app_router.dart';
import 'package:shagun/core/theme/app_theme.dart';
import 'package:shagun/core/widgets/network_banner.dart';

class ShagunApp extends ConsumerWidget {
  const ShagunApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'Shagun',
      locale: ref.watch(languageProvider),
      supportedLocales: const [Locale('en'), Locale('hi')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) => ColoredBox(
        color: Theme.of(context).scaffoldBackgroundColor,
        child: Center(
          child: ConstrainedBox(
            // Phones fill the screen; tablets / desktop emulators never stretch the layout.
            constraints: const BoxConstraints(maxWidth: 600),
            // Very large system fonts break any fixed design; like Swiggy / Zomato we cap scaling at 130%.
            child: MediaQuery.withClampedTextScaling(
              minScaleFactor: 0.9,
              maxScaleFactor: 1.3,
              child: NetworkBanner(child: child ?? const SizedBox.shrink()),
            ),
          ),
        ),
      ),
    );
  }
}
