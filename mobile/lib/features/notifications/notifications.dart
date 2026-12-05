import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shagun/core/localization/language.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shagun/core/network/providers.dart';
import 'package:shagun/core/theme/app_colors.dart';
import 'package:shagun/core/widgets/states.dart';

final unreadNotificationsProvider = FutureProvider.autoDispose<int>((ref) async {
  final timer = Timer(const Duration(seconds: 30), ref.invalidateSelf);
  ref.onDispose(timer.cancel);
  final response = await ref.watch(apiClientProvider).dio.get('/me/notifications/unread-count');
  return (response.data['count'] as num).toInt();
});

final notificationsPageProvider = StateProvider.autoDispose<int>((ref) => 0);

final notificationsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final page = ref.watch(notificationsPageProvider);
  final response = await ref.watch(apiClientProvider).dio.get('/me/notifications', queryParameters: {'size': 50, 'page': page});
  return (response.data as List).map((item) => Map<String, dynamic>.from(item as Map)).toList();
});

class NotificationsBell extends ConsumerWidget {
  const NotificationsBell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(unreadNotificationsProvider).valueOrNull ?? 0;
    return IconButton(
      tooltip: '${context.tr('Notifications')}${count > 0 ? ', $count ${context.tr('unread')}' : ''}',
      onPressed: () async {
        await context.push('/notifications');
        ref.invalidate(unreadNotificationsProvider);
      },
      icon: Badge(isLabelVisible: count > 0, label: Text(count > 99 ? '99+' : '$count'),
          child: const Icon(Icons.notifications_none_rounded)),
    );
  }
}

class NotificationsPage extends ConsumerWidget {
  const NotificationsPage({super.key});

  Future<void> _markAllRead(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(apiClientProvider).dio.put('/me/notifications/read-all');
      ref.invalidate(notificationsProvider);
      ref.invalidate(unreadNotificationsProvider);
    } catch (_) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.tr('Could not update notifications. Please try again.'))));
    }
  }

  Future<void> _read(BuildContext context, WidgetRef ref, Map<String, dynamic> item) async {
    try {
      await ref.read(apiClientProvider).dio.put('/me/notifications/${item['id']}/read');
      ref.invalidate(notificationsProvider);
      ref.invalidate(unreadNotificationsProvider);
      if (!context.mounted) return;
      final code = Uri.encodeComponent(item['code'] as String);
      final eventId = item['eventId'];
      final giftId = item['giftId'];
      final path = item['host'] == true
          ? '/events/$eventId/guests'
          : giftId == null ? '/r/$code' : '/r/$code/gift/$giftId';
      context.push(path);
    } catch (_) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.tr('Could not open notification. Please try again.'))));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(notificationsProvider);
    final page = ref.watch(notificationsPageProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Notifications')), actions: [
        if (MediaQuery.textScalerOf(context).scale(14) / 14 <= 1.4) TextButton(onPressed: () => _markAllRead(context, ref),
            child: Text(context.tr('Mark all read'))) else IconButton(
          tooltip: context.tr('Mark all read'),
          icon: const Icon(Icons.done_all_rounded),
          onPressed: () => _markAllRead(context, ref),
        ),
      ]),
      bottomNavigationBar: items.maybeWhen(
        data: (list) => page == 0 && list.length < 50 ? null : SafeArea(
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            TextButton(onPressed: page > 0 ? () => ref.read(notificationsPageProvider.notifier).state-- : null, child: Text(context.tr('Previous'))),
            Text('${context.tr('Page')} ${page + 1}'),
            TextButton(onPressed: list.length == 50 ? () => ref.read(notificationsPageProvider.notifier).state++ : null, child: Text(context.tr('Next'))),
          ]),
        ),
        orElse: () => null,
      ),
      body: items.when(
        loading: () => const SkeletonList(count: 4, height: 80),
        error: (error, _) => ErrorState(error: error, onRetry: () => ref.invalidate(notificationsProvider)),
        data: (list) => RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(unreadNotificationsProvider);
            ref.invalidate(notificationsProvider);
            await ref.read(notificationsProvider.future);
          },
          child: list.isEmpty
            ? ListView(physics: const AlwaysScrollableScrollPhysics(), children: [const SizedBox(height: 150), Center(child: Text(context.tr('No notifications yet.')))])
            : ListView.builder(physics: const AlwaysScrollableScrollPhysics(), itemCount: list.length, itemBuilder: (context, index) {
                final item = list[index];
                return ListTile(
                  leading: Icon(item['read'] == true ? Icons.notifications_none : Icons.notifications_active_outlined, color: AppColors.plum),
                  title: Text(Localizations.localeOf(context).languageCode == 'hi'
                    ? (item['messageHi'] as String? ?? item['message'] as String)
                    : item['message'] as String, style: TextStyle(fontWeight: item['read'] == true ? FontWeight.normal : FontWeight.w600)),
                  onTap: () => _read(context, ref, item),
                );
              }),
        ),
      ),
    );
  }
}
