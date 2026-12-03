import 'package:flutter/material.dart';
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
    return Scaffold(
      appBar: AppBar(title: const Text('My Events')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/create'),
        backgroundColor: AppColors.plum,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Create registry', style: TextStyle(fontWeight: FontWeight.w600)),
      ),
      body: events.when(
        loading: () => const SkeletonList(),
        error: (e, _) => ErrorState(error: e, onRetry: () => ref.invalidate(myEventsProvider)),
        data: (list) {
          if (list.isEmpty) {
            return EmptyState(
              emoji: '🎁',
              title: 'No registries yet',
              subtitle: 'Create your first registry and share it with family and friends.',
              actionLabel: 'Create registry',
              onAction: () => context.push('/create'),
            );
          }
          return RefreshIndicator(
            onRefresh: () async => ref.refresh(myEventsProvider.future),
            child: ListView.separated(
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
    return AppCard(
      onTap: () => context.push(event.isDraft ? '/events/${event.id}/builder' : '/events/${event.id}/dashboard'),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: AppColors.peach, borderRadius: BorderRadius.circular(16)),
            child: Text(o.emoji, style: const TextStyle(fontSize: 28)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(event.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTheme.display(16.5)),
                const SizedBox(height: 3),
                Text('${formatDate(event.eventDate)} • ${event.city}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  event.isArchived
                      ? const StatusPill('Closed', background: AppColors.warnSoft, foreground: AppColors.warn)
                      : event.isDraft
                      ? const StatusPill('Draft', background: AppColors.warnSoft, foreground: AppColors.warn)
                      : const StatusPill('Live', background: AppColors.successSoft, foreground: AppColors.success),
                  Text('${event.giftCount} gifts', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                ]),
              ],
            ),
          ),
          PopupMenuButton<String>(
              tooltip: 'Registry actions',
              onSelected: (action) async {
                final deleting = action == 'delete';
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: Text(deleting ? 'Delete this registry?' : 'Close this registry?'),
                    content: Text(deleting
                        ? 'It will be removed from your list and closed to guests. Existing guest picks remain in their history. You cannot restore it from the app.'
                        : 'Guests will no longer be able to reserve or contribute.'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                      TextButton(onPressed: () => Navigator.pop(context, true), child: Text(deleting ? 'Delete registry' : 'Close registry')),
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
                  if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(deleting ? 'Registry deleted' : 'Registry closed')));
                } catch (error) {
                  if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ApiFailure.from(error).message)));
                }
              },
              itemBuilder: (_) => [
                if (!event.isArchived) const PopupMenuItem(value: 'archive', child: Text('Close registry')),
                const PopupMenuItem(value: 'delete', child: Text('Delete registry')),
              ],
            ),
        ],
      ),
    );
  }
}
