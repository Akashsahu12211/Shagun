import 'package:flutter/material.dart';
import 'package:shagun/core/localization/language.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shagun/core/theme/app_colors.dart';
import 'package:shagun/core/theme/app_theme.dart';
import 'package:shagun/core/widgets/ui.dart';
import 'package:shagun/features/auth/auth_controller.dart';

class SplashPage extends ConsumerWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [AppColors.peach, AppColors.cream]),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const ShagunLogo(size: 40),
              const SizedBox(height: 8),
              Text(context.tr('Gift · Share · Celebrate'), style: AppTheme.display(14, weight: FontWeight.w500, color: AppColors.muted)),
              const SizedBox(height: 36),
              if (auth.status == AuthStatus.error) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: Text(auth.error ?? context.tr('Something went wrong'), textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted)),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: 160,
                  child: PrimaryButton(label: context.tr('Try again'), height: 48, onPressed: () => ref.read(authControllerProvider.notifier).bootstrap()),
                ),
              ] else
                const SizedBox(height: 28, width: 28, child: CircularProgressIndicator(strokeWidth: 2.6, color: AppColors.plum)),
            ],
          ),
        ),
      ),
    );
  }
}
