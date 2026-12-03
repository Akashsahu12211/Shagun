import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shagun/core/theme/app_colors.dart';
import 'package:shagun/core/theme/app_theme.dart';
import 'package:shagun/core/widgets/ui.dart';

/// Order-confirmed style bottom sheet (Swiggy / Zomato feel). Returns 'primary', 'secondary' or null (dismissed).
Future<String?> showSuccessSheet(
  BuildContext context, {
  required String title,
  required String message,
  required String primaryLabel,
  String? secondaryLabel,
}) {
  HapticFeedback.mediumImpact();
  return showModalBottomSheet<String>(
    context: context,
    useSafeArea: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (ctx) => Padding(
      padding: const EdgeInsets.fromLTRB(24, 22, 24, 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 650),
              curve: Curves.elasticOut,
              builder: (_, v, child) => Transform.scale(scale: v, child: child),
              child: Container(
                width: 84,
                height: 84,
                decoration: const BoxDecoration(color: AppColors.successSoft, shape: BoxShape.circle),
                child: const Icon(Icons.check_rounded, size: 52, color: AppColors.success),
              ),
            ),
            const SizedBox(height: 16),
            Text(title, textAlign: TextAlign.center, style: AppTheme.display(23)),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted, height: 1.45)),
            const SizedBox(height: 22),
            PrimaryButton(label: primaryLabel, onPressed: () => Navigator.pop(ctx, 'primary')),
            if (secondaryLabel != null) ...[
              const SizedBox(height: 10),
              SecondaryButton(label: secondaryLabel, onPressed: () => Navigator.pop(ctx, 'secondary')),
            ],
          ],
        ),
      ),
    ),
  );
}
