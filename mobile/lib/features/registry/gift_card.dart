import 'package:flutter/material.dart';
import 'package:shagun/core/localization/language.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shagun/core/theme/app_colors.dart';
import 'package:shagun/core/utils/format.dart';
import 'package:shagun/core/widgets/gift_art.dart';
import 'package:shagun/core/widgets/ui.dart';
import 'package:shagun/features/gifts/gift_models.dart';

/// Label + colours for a gift's state, shared by the registry grid and the detail page.
(String, Color, Color) giftStatusStyle(Gift g) {
  if (g.received) return ('Received', AppColors.successSoft, AppColors.success);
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

/// Gift tile. It sizes itself to its content (no fixed height) so long names and large fonts never overflow;
/// put it inside AdaptiveTiles so neighbouring tiles stretch to the same height.
class GiftCard extends StatelessWidget {
  const GiftCard({
    super.key,
    required this.gift,
    required this.isHost,
    required this.onOpen,
    required this.onReserve,
    required this.onContribute,
    this.heroTag,
  });

  final Gift gift;
  final bool isHost;
  final VoidCallback onOpen;
  final VoidCallback onReserve;
  final VoidCallback onContribute;
  final Object? heroTag;

  @override
  Widget build(BuildContext context) {
    final (rawLabel, bg, fg) = giftStatusStyle(gift);
    final label = context.giftStatus(rawLabel);
    final canReserve = !isHost && gift.isAvailable && !gift.reservedByMe;
    final canContribute = !isHost && !gift.received && gift.status == 'FUNDING' && gift.myPledgeInr == null;
    Widget art = GiftArt(category: gift.category, emoji: gift.emoji, imageUrl: gift.imageUrl, size: 96, radius: 14);
    if (heroTag != null) art = Hero(tag: heroTag!, child: art);

    return Semantics(
      button: true,
      label: '${context.catalogTitle(gift.title)}, ${rupees(gift.priceInr)}, $label',
      child: Material(
        color: Colors.white,
        elevation: 1,
        shadowColor: AppColors.plum.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onOpen,
          splashColor: AppColors.plum.withValues(alpha: 0.10),
          child: Ink(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.border)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(child: art),
              const SizedBox(height: 8),
              Text(context.catalogTitle(gift.title), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, height: 1.25)),
              const SizedBox(height: 2),
              Text(rupees(gift.priceInr), style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.plum)),
              const SizedBox(height: 6),
              StatusPill(label, background: bg, foreground: fg),
              const Spacer(),
              const SizedBox(height: 10),
              if (canReserve)
                PrimaryButton(label: context.tr('Reserve'), height: 48, onPressed: onReserve)
              else if (canContribute)
                PrimaryButton(label: context.tr('Contribute'), height: 48, onPressed: onContribute)
              else
                SecondaryButton(label: context.tr('View'), height: 48, onPressed: onOpen),
            ],
          ),
        ),
        ),
      ),
    );
  }
}
