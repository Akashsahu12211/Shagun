import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shagun/core/theme/app_colors.dart';
import 'package:shagun/core/theme/app_theme.dart';
import 'package:shagun/core/utils/format.dart';
import 'package:shagun/core/utils/meta.dart';
import 'package:shagun/core/widgets/gift_art.dart';
import 'package:shagun/core/widgets/states.dart';
import 'package:shagun/core/widgets/ui.dart';
import 'package:shagun/features/gifts/gift_models.dart';
import 'package:shagun/features/registry/registry_models.dart';
import 'package:shagun/features/registry/registry_repository.dart';
import 'package:shagun/features/registry/reserve_sheet.dart';

/// What a guest sees after opening a registry by its code.
class GuestRegistryPage extends ConsumerWidget {
  const GuestRegistryPage({super.key, required this.code});
  final String code;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final registry = ref.watch(registryProvider(code));
    return Scaffold(
      appBar: AppBar(
        title: const ShagunLogo(size: 22),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined),
            onPressed: () => Share.share('Pick a gift from our registry on Shagun 🎁\nRegistry code: $code'),
          ),
        ],
      ),
      body: registry.when(
        loading: () => const SkeletonGrid(),
        error: (e, _) => ErrorState(error: e, onRetry: () => ref.invalidate(registryProvider(code))),
        data: (r) => RefreshIndicator(
          onRefresh: () async => ref.refresh(registryProvider(code).future),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
            children: [
              _Hero(registry: r),
              const SizedBox(height: 22),
              Text('Gift Wishlist', style: AppTheme.display(22)),
              const SizedBox(height: 12),
              if (r.gifts.isEmpty)
                const Padding(padding: EdgeInsets.only(top: 40), child: EmptyState(emoji: '🎁', title: 'No gifts yet', subtitle: 'The host is still adding gifts.'))
              else
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: r.gifts.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, mainAxisExtent: 286),
                  itemBuilder: (_, i) => _GiftCard(code: code, gift: r.gifts[i], isHost: r.host, onChanged: () => ref.invalidate(registryProvider(code))),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.registry});
  final Registry registry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFFFE3C8), Color(0xFFFCD9CF)]),
      ),
      child: Row(
        children: [
          Container(
            width: 84,
            height: 84,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 3)),
            child: Text(occasionOf(registry.occasion).emoji, style: const TextStyle(fontSize: 40)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(registry.title, style: AppTheme.display(20, height: 1.2)),
                const SizedBox(height: 6),
                Row(children: [
                  const Icon(Icons.calendar_today_outlined, size: 13, color: AppColors.muted),
                  const SizedBox(width: 5),
                  Flexible(child: Text('${formatDate(registry.eventDate)} • ${registry.city}', style: const TextStyle(fontSize: 12, color: AppColors.muted))),
                ]),
                if (registry.message != null) ...[
                  const SizedBox(height: 8),
                  Text('${registry.message} ❤️', style: GoogleFonts.poppins(fontSize: 12, fontStyle: FontStyle.italic, color: AppColors.plum, height: 1.35)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

(String, Color, Color) statusStyle(Gift g) {
  if (g.reservedByMe) return ('Reserved by you', AppColors.successSoft, AppColors.success);
  if (g.myPledgeInr != null) return ('You pledged ${rupees(g.myPledgeInr!)}', AppColors.successSoft, AppColors.success);
  switch (g.status) {
    case 'AVAILABLE':
      return (g.reservedCount > 0 ? '${g.quantity - g.reservedCount} left' : 'Available', AppColors.successSoft, AppColors.success);
    case 'RESERVED':
      return ('Reserved', AppColors.warnSoft, AppColors.warn);
    case 'FUNDING':
      return ('Funding ${g.fundedPercent}%', AppColors.plumSoft, AppColors.plum);
    default:
      return ('Fully funded', AppColors.successSoft, AppColors.success);
  }
}

class _GiftCard extends ConsumerWidget {
  const _GiftCard({required this.code, required this.gift, required this.isHost, required this.onChanged});
  final String code;
  final Gift gift;
  final bool isHost;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (label, bg, fg) = statusStyle(gift);
    final canReserve = !isHost && gift.isAvailable && !gift.reservedByMe;
    final canContribute = !isHost && gift.status == 'FUNDING' && gift.myPledgeInr == null;
    return GestureDetector(
      onTap: () async {
        await context.push('/r/$code/gift/${gift.id}');
        onChanged();
      },
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.border)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: GiftArt(category: gift.category, emoji: gift.emoji, imageUrl: gift.imageUrl, size: 104, radius: 14)),
            const SizedBox(height: 8),
            Text(gift.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, height: 1.25)),
            const SizedBox(height: 2),
            Text(rupees(gift.priceInr), style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.plum)),
            const SizedBox(height: 6),
            StatusPill(label, background: bg, foreground: fg),
            const Spacer(),
            if (canReserve)
              PrimaryButton(
                label: 'Reserve',
                height: 38,
                onPressed: () async {
                  final done = await showReserveSheet(context, gift: gift);
                  if (done && context.mounted) {
                    showMessage(context, 'Reserved! The host can see your message.');
                    onChanged();
                  }
                },
              )
            else if (canContribute)
              PrimaryButton(
                label: 'Contribute',
                height: 38,
                onPressed: () async {
                  await context.push('/r/$code/gift/${gift.id}/contribute');
                  onChanged();
                },
              )
            else
              SecondaryButton(label: 'View', height: 38, onPressed: () => context.push('/r/$code/gift/${gift.id}').then((_) => onChanged())),
          ],
        ),
      ),
    );
  }
}
