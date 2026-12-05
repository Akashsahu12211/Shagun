import 'package:flutter/material.dart';
import 'package:shagun/core/localization/language.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shagun/core/theme/app_colors.dart';
import 'package:shagun/core/theme/app_theme.dart';
import 'package:shagun/core/utils/format.dart';
import 'package:shagun/core/widgets/states.dart';
import 'package:shagun/core/widgets/ui.dart';
import 'package:shagun/features/dashboard/dashboard_models.dart';
import 'package:shagun/features/events/event_repository.dart';
import 'package:url_launcher/url_launcher.dart';

Uri thankYouLink(Commitment item, {bool hindi = false}) {
  final phone = item.guestMobile.replaceAll(RegExp(r'\D'), '');
  final message = hindi
      ? 'नमस्ते ${item.guestName}, ${item.giftTitle} के लिए धन्यवाद! आपका स्नेह हमारे लिए बहुत मायने रखता है। 💜'
      : 'Hi ${item.guestName}, thank you for ${item.giftTitle}! Your kindness means a lot to us. 💜';
  return Uri.https('wa.me', '/$phone', {'text': message});
}

/// Host view: who reserved or pledged what, with their messages.
class CommitmentsPage extends ConsumerWidget {
  const CommitmentsPage({super.key, required this.eventId});
  final int eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(commitmentsProvider(eventId));
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Guests & gifts'))),
      body: items.when(
        loading: () => const SkeletonList(),
        error: (e, _) => ErrorState(error: e, onRetry: () => ref.invalidate(commitmentsProvider(eventId))),
        data: (list) {
          if (list.isEmpty) {
            return EmptyState(emoji: '💌', title: context.tr('Nothing yet'), subtitle: context.tr('When guests reserve a gift or pledge an amount, you will see them here with their messages.'), onRefresh: () async => ref.refresh(commitmentsProvider(eventId).future));
          }
          return RefreshIndicator(
            onRefresh: () async => ref.refresh(commitmentsProvider(eventId).future),
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, i) => _Row(item: list[i]),
            ),
          );
        },
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.item});
  final Commitment item;

  @override
  Widget build(BuildContext context) {
    final pledged = item.kind == 'PLEDGED';
    final largeText = MediaQuery.textScalerOf(context).scale(14) / 14 > 1.4;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(radius: 20, backgroundColor: AppColors.plumSoft, child: Text(initials(item.guestName), style: GoogleFonts.poppins(fontWeight: FontWeight.w700, color: AppColors.plum, fontSize: 13))),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(item.guestName, style: const TextStyle(fontWeight: FontWeight.w700)),
                  if (item.guestMobile.isNotEmpty) Text(item.guestMobile, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                  if (largeText) Text(timeAgo(item.createdAt, hindi: Localizations.localeOf(context).languageCode == 'hi'), style: const TextStyle(color: AppColors.muted, fontSize: 11)),
                ]),
              ),
              if (!largeText) Text(timeAgo(item.createdAt, hindi: Localizations.localeOf(context).languageCode == 'hi'), style: const TextStyle(color: AppColors.muted, fontSize: 11)),
            ],
          ),
          const SizedBox(height: 10),
          LayoutBuilder(builder: (context, constraints) {
            final title = Text(context.catalogTitle(item.giftTitle), style: AppTheme.display(15.5));
            final status = StatusPill(pledged ? '${context.tr('Pledged')} ${rupees(item.amountInr ?? 0)}' : context.tr('Reserved'), background: pledged ? AppColors.plumSoft : AppColors.successSoft, foreground: pledged ? AppColors.plum : AppColors.success);
            if (largeText || constraints.maxWidth < 220) {
              return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [title, const SizedBox(height: 6), status]);
            }
            return Row(children: [Expanded(child: title), const SizedBox(width: 8), Flexible(child: status)]);
          }),
          if (item.message != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: AppColors.cream, borderRadius: BorderRadius.circular(12)),
              child: Text('“${item.message}”', style: const TextStyle(fontStyle: FontStyle.italic, height: 1.4, fontSize: 13)),
            ),
          ],
          const SizedBox(height: 8),
          if (item.guestMobile.isNotEmpty) TextButton.icon(
            icon: const Icon(Icons.favorite_outline),
            label: Text(context.tr('Send a thank you')),
            onPressed: () async {
              var launched = false;
              try {
                launched = await launchUrl(thankYouLink(item, hindi: Localizations.localeOf(context).languageCode == 'hi'), mode: LaunchMode.externalApplication);
              } catch (_) {
                // An app or browser may not be available to handle the link.
              }
              if (!launched && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.tr('Could not open WhatsApp.'))));
              }
            },
          ),
        ],
      ),
    );
  }
}
