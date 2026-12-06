import 'package:flutter/material.dart';
import 'package:shagun/core/localization/language.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shagun/core/theme/app_colors.dart';
import 'package:shagun/core/theme/app_theme.dart';
import 'package:shagun/core/network/api_client.dart';
import 'package:shagun/core/utils/format.dart';
import 'package:shagun/core/utils/meta.dart';
import 'package:shagun/core/widgets/states.dart';
import 'package:shagun/core/widgets/ui.dart';
import 'package:shagun/features/events/event_models.dart';
import 'package:shagun/features/events/event_repository.dart';

class MyEventsPage extends ConsumerWidget {
  const MyEventsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final events = ref.watch(myEventsProvider);
    final hasEvents = events.valueOrNull?.isNotEmpty ?? false;
    final largeText = MediaQuery.textScalerOf(context).scale(14) / 14 > 1.4;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('My Events'))),
      floatingActionButton: !hasEvents ? null : largeText ? FloatingActionButton(
        onPressed: () => context.push('/create'),
        backgroundColor: AppColors.plum,
        foregroundColor: Colors.white,
        tooltip: context.tr('Create registry'),
        child: const Icon(Icons.add_rounded),
      ) : FloatingActionButton.extended(
        onPressed: () => context.push('/create'),
        backgroundColor: AppColors.plum,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: Text(context.tr('Create registry'), style: TextStyle(fontWeight: FontWeight.w600)),
      ),
      body: events.when(
        loading: () => const SkeletonList(),
        error: (e, _) => ErrorState(error: e, onRetry: () => ref.invalidate(myEventsProvider)),
        data: (list) {
          if (list.isEmpty) {
            return EmptyState(
              emoji: '🎁',
              title: context.tr('No registries yet'),
              subtitle: context.tr('Create your first registry and share it with family and friends.'),
              actionLabel: context.tr('Create registry'),
              onAction: () => context.push('/create'),
              onRefresh: () async => ref.refresh(myEventsProvider.future),
            );
          }
          return RefreshIndicator(
            onRefresh: () async => ref.refresh(myEventsProvider.future),
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, i) => _EventCard(event: list[i]),
            ),
          );
        },
      ),
    );
  }
}

class _EventCard extends ConsumerWidget {
  const _EventCard({required this.event});
  final EventModel event;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final o = occasionOf(event.occasion);
    final largeText = MediaQuery.textScalerOf(context).scale(14) / 14 > 1.4;
    return AppCard(
      onTap: () => context.push(event.isDraft ? '/events/${event.id}/builder' : '/events/${event.id}/dashboard'),
      child: Row(
        children: [
          if (!largeText) Container(
            width: 56,
            height: 56,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: AppColors.peach, borderRadius: BorderRadius.circular(16)),
            child: Text(o.emoji, style: const TextStyle(fontSize: 28)),
          ),
          if (!largeText) const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(event.title, maxLines: largeText ? null : 1,
                    overflow: largeText ? TextOverflow.visible : TextOverflow.ellipsis, style: AppTheme.display(16.5)),
                const SizedBox(height: 3),
                Text('${formatDate(event.eventDate, hindi: Localizations.localeOf(context).languageCode == 'hi')} • ${event.city}',
                    maxLines: largeText ? null : 2, overflow: largeText ? TextOverflow.visible : TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  event.isArchived
                      ? StatusPill(context.tr('Closed'), background: AppColors.warnSoft, foreground: AppColors.warn)
                      : event.isDraft
                      ? StatusPill(context.tr('Draft'), background: AppColors.warnSoft, foreground: AppColors.warn)
                      : StatusPill(context.tr('Live'), background: AppColors.successSoft, foreground: AppColors.success),
                  Text('${event.giftCount} ${context.tr('gifts')}', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                ]),
              ],
            ),
          ),
          PopupMenuButton<String>(
              tooltip: context.tr('Registry actions'),
              onSelected: (action) async {
                final deleting = action == 'delete';
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    scrollable: true,
                    title: Text(deleting ? context.tr('Delete this registry?') : context.tr('Close this registry?')),
                    content: Text(deleting
                        ? context.tr('It will be removed from your list and closed to guests. Existing guest picks remain in their history. You cannot restore it from the app.')
                        : context.tr('Guests will no longer be able to reserve or contribute.')),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(context, false), child: Text(context.tr('Cancel'))),
                      TextButton(onPressed: () => Navigator.pop(context, true), child: Text(deleting ? context.tr('Delete registry') : context.tr('Close registry'))),
                    ],
                  ),
                );
                if (confirmed != true || !context.mounted) return;
                try {
                  if (deleting) {
                    await ref.read(eventRepositoryProvider).delete(event.id);
                  } else {
                    await ref.read(eventRepositoryProvider).archive(event.id);
                  }
                  ref.invalidate(myEventsProvider);
                  if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(deleting ? context.tr('Registry deleted') : context.tr('Registry closed'))));
                } catch (error) {
                  if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.tr(ApiFailure.from(error).message))));
                }
              },
              itemBuilder: (_) => [
                if (!event.isArchived) PopupMenuItem(value: 'archive', child: Text(context.tr('Close registry'))),
                PopupMenuItem(value: 'delete', child: Text(context.tr('Delete registry'))),
              ],
            ),
        ],
      ),
    );
  }
}
