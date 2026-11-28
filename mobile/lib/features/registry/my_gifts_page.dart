import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shagun/core/theme/app_colors.dart';
import 'package:shagun/core/theme/app_theme.dart';
import 'package:shagun/core/utils/format.dart';
import 'package:shagun/core/widgets/gift_art.dart';
import 'package:shagun/core/widgets/states.dart';
import 'package:shagun/core/widgets/ui.dart';
import 'package:shagun/features/registry/registry_models.dart';
import 'package:shagun/features/registry/registry_repository.dart';

/// Everything I reserved or pledged for other people's events.
class MyGiftsPage extends ConsumerWidget {
  const MyGiftsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gifts = ref.watch(myGiftsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('My Gifts')),
      body: gifts.when(
        loading: () => const SkeletonList(),
        error: (e, _) => ErrorState(error: e, onRetry: () => ref.invalidate(myGiftsProvider)),
        data: (list) {
          if (list.isEmpty) {
            return EmptyState(
              emoji: '🎀',
              title: 'No gifts yet',
              subtitle: 'Gifts you reserve or pledge for friends and family will show up here.',
              actionLabel: 'Join a registry',
              onAction: () => context.push('/join'),
            );
          }
          return RefreshIndicator(
            onRefresh: () async => ref.refresh(myGiftsProvider.future),
            child: ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, i) => _MyGiftCard(item: list[i]),
            ),
          );
        },
      ),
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
                Text(item.giftTitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTheme.display(16)),
                const SizedBox(height: 2),
                Text('${item.eventTitle} • ${formatDate(item.eventDate)}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    StatusPill(pledged ? 'Pledged ${rupees(item.amountInr ?? 0)}' : 'Reserved', background: AppColors.successSoft, foreground: AppColors.success),
                    Text(timeAgo(item.createdAt), style: GoogleFonts.poppins(fontSize: 11, color: AppColors.muted)),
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
