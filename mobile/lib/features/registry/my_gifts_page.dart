import 'package:flutter/material.dart';
import 'package:shagun/core/localization/language.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shagun/core/theme/app_colors.dart';
import 'package:shagun/core/theme/app_theme.dart';
import 'package:shagun/core/utils/format.dart';
import 'package:shagun/core/widgets/gift_art.dart';
import 'package:shagun/core/widgets/states.dart';
import 'package:shagun/core/widgets/ui.dart';
import 'package:shagun/features/registry/joined_registry_card.dart';
import 'package:shagun/features/registry/registry_models.dart';
import 'package:shagun/features/registry/registry_repository.dart';

/// Guest side: everything I picked (tab 1) and every registry I joined (tab 2).
class MyGiftsPage extends ConsumerWidget {
  const MyGiftsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gifts = ref.watch(myGiftsProvider);
    final registries = ref.watch(joinedRegistriesProvider);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(context.tr('My Gifts')),
          bottom: TabBar(
            labelColor: AppColors.plum,
            unselectedLabelColor: AppColors.muted,
            indicatorColor: AppColors.plum,
            labelStyle: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 13.5),
            tabs: [
              Tab(text: '${context.tr('My picks')} (${gifts.valueOrNull?.length ?? 0})'),
              Tab(text: '${context.tr('Registries')} (${registries.valueOrNull?.length ?? 0})'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _picks(context, ref, gifts),
            _registries(context, ref, registries),
          ],
        ),
      ),
    );
  }

  Widget _picks(BuildContext context, WidgetRef ref, AsyncValue<List<MyGift>> gifts) {
    return gifts.when(
      loading: () => const SkeletonList(),
      error: (e, _) => ErrorState(error: e, onRetry: () => ref.invalidate(myGiftsProvider)),
      data: (list) {
        if (list.isEmpty) {
          return EmptyState(
            emoji: '🎀',
            title: context.tr('No gifts yet'),
            subtitle: context.tr('Gifts you reserve or pledge for friends and family will show up here.'),
            actionLabel: context.tr('Join a registry'),
            onAction: () => context.push('/join'),
            onRefresh: () async => ref.refresh(myGiftsProvider.future),
          );
        }
        return RefreshIndicator(
          onRefresh: () async => ref.refresh(myGiftsProvider.future),
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (_, i) => _MyGiftCard(item: list[i]),
          ),
        );
      },
    );
  }

  Widget _registries(BuildContext context, WidgetRef ref, AsyncValue<List<JoinedRegistry>> registries) {
    return registries.when(
      loading: () => const SkeletonList(),
      error: (e, _) => ErrorState(error: e, onRetry: () => ref.invalidate(joinedRegistriesProvider)),
      data: (list) {
        if (list.isEmpty) {
          return EmptyState(
            emoji: '🔑',
            title: context.tr('No registries yet'),
            subtitle: context.tr('Registries you open with a code will be saved here, so you can come back anytime.'),
            actionLabel: context.tr('Enter a code'),
            onAction: () => context.push('/join'),
            onRefresh: () async => ref.refresh(joinedRegistriesProvider.future),
          );
        }
        return RefreshIndicator(
          onRefresh: () async => ref.refresh(joinedRegistriesProvider.future),
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
            itemCount: list.length + 1,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (_, i) {
              if (i == list.length) {
                return TextButton.icon(
                  onPressed: () => context.push('/join'),
                  icon: const Icon(Icons.add_rounded),
                  label: Text(context.tr('Join another registry'), style: TextStyle(fontWeight: FontWeight.w700)),
                );
              }
              final r = list[i];
              return JoinedRegistryCard(registry: r, onTap: () => context.push('/r/${r.code}'));
            },
          ),
        );
      },
    );
  }
}

class _MyGiftCard extends StatelessWidget {
  const _MyGiftCard({required this.item});
  final MyGift item;

  @override
  Widget build(BuildContext context) {
    final pledged = item.kind == 'PLEDGED';
    return AppCard(
      onTap: () => context.push('/r/${item.registryCode}/gift/${item.giftId}'),
      child: Row(
        children: [
          GiftArt(category: 'OTHER', emoji: item.emoji, imageUrl: item.imageUrl, size: 60, radius: 14),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.catalogTitle(item.giftTitle), maxLines: 2, overflow: TextOverflow.ellipsis, style: AppTheme.display(16)),
                const SizedBox(height: 2),
                Text('${item.eventTitle} • ${formatDate(item.eventDate, hindi: Localizations.localeOf(context).languageCode == 'hi')}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    StatusPill(pledged ? '${context.tr('Pledged')} ${rupees(item.amountInr ?? 0)}' : context.tr('Reserved'), background: AppColors.successSoft, foreground: AppColors.success),
                    Text(timeAgo(item.createdAt, hindi: Localizations.localeOf(context).languageCode == 'hi'), style: GoogleFonts.poppins(fontSize: 11, color: AppColors.muted)),
                  ],
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
        ],
      ),
    );
  }
}
