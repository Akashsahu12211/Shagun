import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shagun/core/router/app_router.dart';
import 'package:shagun/core/router/registry_links.dart';
import 'package:shagun/core/theme/app_theme.dart';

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
    _links = RegistryLinks((code) => ref.read(routerProvider).go('/r/$code'))..start();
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
              child: child ?? const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    );
  }
}
