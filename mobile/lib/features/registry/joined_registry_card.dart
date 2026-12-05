import 'package:flutter/material.dart';
import 'package:shagun/core/localization/language.dart';
import 'package:shagun/core/theme/app_colors.dart';
import 'package:shagun/core/theme/app_theme.dart';
import 'package:shagun/core/utils/format.dart';
import 'package:shagun/core/utils/meta.dart';
import 'package:shagun/core/widgets/ui.dart';
import 'package:shagun/features/registry/registry_models.dart';

/// "Rahul & Priya's Wedding - 24 Nov - You: 1 reserved". Tap to reopen the registry.
class JoinedRegistryCard extends StatelessWidget {
  const JoinedRegistryCard({super.key, required this.registry, required this.onTap});
  final JoinedRegistry registry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final o = occasionOf(registry.occasion);
    final parts = <String>[
      if (registry.myReservations > 0) '${registry.myReservations} ${context.tr('reserved')}',
      if (registry.myPledges > 0) '${registry.myPledges} ${context.tr('pledged')}',
    ];
    return AppCard(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: AppColors.peach, borderRadius: BorderRadius.circular(16)),
            child: Text(o.emoji, style: const TextStyle(fontSize: 26)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(registry.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppTheme.display(15.5, height: 1.2)),
                const SizedBox(height: 3),
                Text('${registry.hostName.isEmpty ? '' : '${context.tr('by')} ${registry.hostName} • '}${formatDate(registry.eventDate, hindi: Localizations.localeOf(context).languageCode == 'hi')}',
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                const SizedBox(height: 6),
                parts.isEmpty
                    ? StatusPill('${registry.giftCount} ${context.tr('gifts to pick')}', background: AppColors.plumSoft, foreground: AppColors.plum)
                    : StatusPill('${context.tr('You')}: ${parts.join(' · ')}', background: AppColors.successSoft, foreground: AppColors.success),
              ],
            ),
          ),
          const SizedBox(width: 4),
          const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
        ],
      ),
    );
  }
}
