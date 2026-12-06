import 'package:flutter/material.dart';
import 'package:shagun/core/localization/language.dart';
import 'package:shimmer/shimmer.dart';
import 'package:shagun/core/network/api_client.dart';
import 'package:shagun/core/theme/app_colors.dart';
import 'package:shagun/core/theme/app_theme.dart';
import 'package:shagun/core/widgets/ui.dart';

class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.error, this.onRetry});
  final Object error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final failure = ApiFailure.from(error);
    final largeText = MediaQuery.textScalerOf(context).scale(14) / 14 > 1.4;
    return Center(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(failure.isNetwork ? '📡' : '😕', style: const TextStyle(fontSize: 48)),
              const SizedBox(height: 12),
              Text(context.tr(failure.message), textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted, height: 1.4)),
              if (onRetry != null) ...[
                const SizedBox(height: 18),
                ConstrainedBox(constraints: const BoxConstraints(maxWidth: 200), child: PrimaryButton(
                  label: context.tr('Try again'), onPressed: onRetry,
                  height: largeText ? 92 : 48, wrap: largeText)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.emoji, required this.title, this.subtitle, this.actionLabel, this.onAction, this.onRefresh});
  final String emoji;
  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    final largeText = MediaQuery.textScalerOf(context).scale(14) / 14 > 1.4;
    final content = Center(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(emoji, style: const TextStyle(fontSize: 56)),
              const SizedBox(height: 12),
              Text(title, textAlign: TextAlign.center, style: AppTheme.display(20)),
              if (subtitle != null) ...[
                const SizedBox(height: 6),
                Text(subtitle!, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted, height: 1.4)),
              ],
              if (actionLabel != null) ...[
                const SizedBox(height: 18),
                ConstrainedBox(constraints: const BoxConstraints(maxWidth: 220), child: PrimaryButton(
                  label: actionLabel!, onPressed: onAction,
                  height: largeText ? 92 : 48, wrap: largeText)),
              ],
            ],
          ),
        ),
      ),
    );
    if (onRefresh == null) return content;
    return RefreshIndicator(
      onRefresh: onRefresh!,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [SliverFillRemaining(hasScrollBody: false, child: content)],
      ),
    );
  }
}

/// Skeleton placeholder while data loads (Swiggy/Zomato style shimmer).
class SkeletonList extends StatelessWidget {
  const SkeletonList({super.key, this.count = 5, this.height = 84});
  final int count;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: const Color(0xFFF0E3D6),
      highlightColor: const Color(0xFFFFF9F2),
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        itemCount: count,
        separatorBuilder: (_, __) => const SizedBox(height: 14),
        itemBuilder: (_, __) => Container(
          height: height,
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
        ),
      ),
    );
  }
}

class SkeletonGrid extends StatelessWidget {
  const SkeletonGrid({super.key, this.columns = 2, this.count = 6, this.height = 240});
  final int columns;
  final int count;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: const Color(0xFFF0E3D6),
      highlightColor: const Color(0xFFFFF9F2),
      child: GridView.builder(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          mainAxisExtent: height,
        ),
        itemCount: count,
        itemBuilder: (_, __) => Container(decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18))),
      ),
    );
  }
}
