import 'package:flutter/material.dart';
import 'package:shagun/core/localization/language.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shagun/core/network/api_client.dart';
import 'package:shagun/core/theme/app_colors.dart';
import 'package:shagun/core/theme/app_theme.dart';
import 'package:shagun/core/utils/format.dart';
import 'package:shagun/core/widgets/states.dart';
import 'package:shagun/core/widgets/ui.dart';
import 'package:shagun/features/auth/auth_controller.dart';
import 'package:shagun/features/dashboard/dashboard_models.dart';
import 'package:shagun/features/events/event_repository.dart';
import 'package:shagun/features/notifications/notifications.dart';

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key, required this.eventId});
  final int eventId;

  Future<void> _publish(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(eventRepositoryProvider).publish(eventId);
      ref.invalidate(dashboardProvider(eventId));
      ref.invalidate(myEventsProvider);
      if (context.mounted) context.push('/events/$eventId/share');
    } catch (e) {
      if (context.mounted) showMessage(context, ApiFailure.from(e).message, error: true);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dash = ref.watch(dashboardProvider(eventId));
    final name = ref.watch(authControllerProvider).user?.firstName ?? '';
    return Scaffold(
      appBar: AppBar(
        title: const ShagunLogo(size: 22),
        leading: IconButton(tooltip: context.tr('Back'), icon: const Icon(Icons.arrow_back_rounded), onPressed: () => context.canPop() ? context.pop() : context.go('/events')),
        actions: [
          const NotificationsBell(),
          IconButton(tooltip: context.tr('Share registry'), icon: const Icon(Icons.ios_share_rounded), onPressed: () => context.push('/events/$eventId/share')),
        ],
      ),
      body: dash.when(
        loading: () => const SkeletonList(count: 4, height: 100),
        error: (e, _) => ErrorState(error: e, onRetry: () => ref.invalidate(dashboardProvider(eventId))),
        data: (d) => RefreshIndicator(
          onRefresh: () async => ref.refresh(dashboardProvider(eventId).future),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
            children: [
              Text(name.isEmpty ? context.tr('Hello! 👋') : '${context.tr('Hi')} $name! 👋', style: AppTheme.display(27)),
              const SizedBox(height: 4),
              Text("${context.tr("Here's what's happening with")} ${d.title}", style: const TextStyle(color: AppColors.muted)),
              const SizedBox(height: 18),
              if (d.isDraft) ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: AppColors.warnSoft, borderRadius: BorderRadius.circular(16)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(context.tr('Your registry is still a draft'), style: TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text(context.tr('Publish it so guests can open it with your code.'), style: TextStyle(fontSize: 12.5)),
                      const SizedBox(height: 10),
                      PrimaryButton(label: context.tr('Publish & share'), height: 48, onPressed: () => _publish(context, ref)),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
              AdaptiveTiles(
                spacing: 10,
                children: [
                  _Stat(icon: Icons.card_giftcard_rounded, color: AppColors.warn, value: '${d.giftsReserved}', label: context.tr('Gifts Reserved')),
                  _Stat(icon: Icons.groups_rounded, color: AppColors.success, value: '${d.guestsVisited}', label: context.tr('Guests Visited')),
                  _Stat(icon: Icons.favorite_rounded, color: AppColors.danger, value: rupees(d.groupFundInr), label: context.tr('Group Fund')),
                ],
              ),
              const SizedBox(height: 14),
              AdaptiveTiles(
                spacing: 10,
                children: [
                  _QuickAction(icon: Icons.add_circle_outline_rounded, label: context.tr('Edit gifts'), onTap: () => context.push('/events/$eventId/builder')),
                  _QuickAction(icon: Icons.edit_outlined, label: context.tr('Edit details'), onTap: () => context.push('/events/$eventId/edit')),
                  _QuickAction(icon: Icons.visibility_outlined, label: context.tr('Gift Wishlist'), onTap: () => context.push('/r/${d.code}')),
                ],
              ),
              const SizedBox(height: 24),
              SectionTitle(context.tr('Recent Activity'), actionLabel: context.tr('View all →'), onAction: () => context.push('/events/$eventId/guests')),
              const SizedBox(height: 10),
              if (d.recentActivity.isEmpty)
                AppCard(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Center(child: Text(context.tr('No activity yet. Share your registry code to get started.'), textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted))),
                  ),
                )
              else
                AppCard(
                  padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
                  child: Column(children: [for (var i = 0; i < d.recentActivity.length.clamp(0, 6); i++) _ActivityRow(item: d.recentActivity[i], showDivider: i != d.recentActivity.length.clamp(0, 6) - 1)]),
                ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: AppColors.peach, borderRadius: BorderRadius.circular(16)),
                child: Row(
                  children: [
                    const Icon(Icons.verified_rounded, color: AppColors.gold),
                    const SizedBox(width: 10),
                    Expanded(child: Text(context.tr('Thank you for being a part of our special day! ❤️'), style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 13))),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.color, required this.value, required this.label});
  final IconData icon;
  final Color color;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value, style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(height: 2),
          Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 10.5, color: AppColors.muted, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      color: AppColors.plumSoft,
      borderColor: AppColors.plumSoft,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: AppColors.plum, size: 22),
          const SizedBox(height: 4),
          Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.plum)),
        ],
      ),
    );
  }
}

class _ActivityRow extends StatelessWidget {
  const _ActivityRow({required this.item, required this.showDivider});
  final ActivityItem item;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final who = item.text.split(' ').take(2).join(' ');
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              CircleAvatar(radius: 18, backgroundColor: AppColors.plumSoft, child: Text(initials(who), style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.plum))),
              const SizedBox(width: 12),
              Expanded(child: Text(_activityText(context, item), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, height: 1.3))),
              const SizedBox(width: 8),
              Text(timeAgo(item.createdAt, hindi: Localizations.localeOf(context).languageCode == 'hi'), style: const TextStyle(fontSize: 11, color: AppColors.muted)),
            ],
          ),
        ),
        if (showDivider) const Divider(height: 1, color: AppColors.border),
      ],
    );
  }
}

String _activityText(BuildContext context, ActivityItem item) {
  if (Localizations.localeOf(context).languageCode != 'hi' || item.actorName == null || item.giftTitle == null) return item.text;
  final actor = item.actorName!;
  final gift = item.giftTitle!;
  return switch (item.type) {
    'RESERVED' => '$actor ने $gift आरक्षित किया',
    'CONTRIBUTED' => '$actor ने $gift के लिए ${rupees(item.amountInr ?? 0)} का वादा किया',
    'RESERVATION_CANCELLED' => '$actor ने $gift का आरक्षण रद्द किया',
    'CONTRIBUTION_CANCELLED' => '$actor ने $gift के लिए योगदान का वादा वापस लिया',
    _ => item.text,
  };
}
