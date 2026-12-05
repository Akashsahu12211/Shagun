import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shagun/core/localization/language.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shagun/core/router/app_router.dart';
import 'package:shagun/core/router/registry_links.dart';
import 'package:shagun/core/theme/app_theme.dart';
import 'package:shagun/core/widgets/network_banner.dart';

class ShagunApp extends ConsumerStatefulWidget {
  const ShagunApp({super.key});

  @override
  ConsumerState<ShagunApp> createState() => _ShagunAppState();
}

class _ShagunAppState extends ConsumerState<ShagunApp> {
  late final RegistryLinks _links;

  @override
  void initState() {
    super.initState();
    _links = RegistryLinks((code) {
      if (mounted) ref.read(routerProvider).go('/r/$code');
    })..start();
  }

  @override
  void dispose() {
    _links.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
            child: NetworkBanner(child: child ?? const SizedBox.shrink()),
          ),
        ),
      ),
    );
  }
}
