import 'package:flutter/material.dart';
import 'package:shagun/core/localization/language.dart';
import 'package:shagun/core/network/api_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shagun/core/theme/app_colors.dart';
import 'package:shagun/core/theme/app_theme.dart';
import 'package:shagun/core/utils/format.dart';
import 'package:shagun/core/utils/meta.dart';
import 'package:shagun/core/widgets/ui.dart';
import 'package:shagun/features/auth/auth_controller.dart';
import 'package:shagun/features/events/event_models.dart';
import 'package:shagun/features/events/event_repository.dart';
import 'package:shagun/features/registry/joined_registry_card.dart';
import 'package:shagun/features/registry/registry_repository.dart';
import 'package:shagun/features/notifications/notifications.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).user;
    final mineState = ref.watch(myEventsProvider);
    final joinedState = ref.watch(joinedRegistriesProvider);
    final mine = mineState.valueOrNull ?? const <EventModel>[];
    final joined = joinedState.valueOrNull ?? const [];
    final errors = [if (mineState.hasError) mineState.error!, if (joinedState.hasError) joinedState.error!];
    final first = user?.firstName ?? '';
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(myEventsProvider);
            ref.invalidate(joinedRegistriesProvider);
            ref.invalidate(unreadNotificationsProvider);
            Future<void> waitFor(Future<Object?> request) async {
              try {
                await request;
              } catch (_) {
                // The inline error and retry action remain available below.
              }
            }
            await Future.wait([
              waitFor(ref.read(myEventsProvider.future)),
              waitFor(ref.read(joinedRegistriesProvider.future)),
            ]);
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              Row(
                children: [
                  const Expanded(child: ShagunLogo(size: 26)),
                  const NotificationsBell(),
                  const SizedBox(width: 12),
                  IconButton(
                    tooltip: context.tr('Profile'),
                    onPressed: () => context.go('/profile'),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                    icon: CircleAvatar(
                      radius: 19,
                      backgroundColor: AppColors.plumSoft,
                      child: Text(initials(user?.name ?? ''), style: GoogleFonts.poppins(fontWeight: FontWeight.w700, color: AppColors.plum, fontSize: 13)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(first.isEmpty ? context.tr('Hello 👋') : '${context.tr('Hi')} $first 👋', style: AppTheme.display(26)),
              const SizedBox(height: 2),
              Text(context.tr('What are we celebrating?'), style: TextStyle(color: AppColors.muted)),
              if (errors.isNotEmpty) ...[
                const SizedBox(height: 14),
                _RegistryLoadNotice(
                  networkError: errors.any((error) => ApiFailure.from(error).isNetwork),
                  onRetry: () {
                    ref.invalidate(myEventsProvider);
                    ref.invalidate(joinedRegistriesProvider);
                  },
                ),
              ],
              const SizedBox(height: 14),
              _CodeBar(onTap: () => context.push('/join')),
              const SizedBox(height: 16),
              _Hero(onCreate: () => context.push('/create')),
              if (mine.isNotEmpty) ...[
                const SizedBox(height: 26),
                SectionTitle(context.tr('Your registries'), actionLabel: context.tr('See all'), onAction: () => context.go('/events')),
                const SizedBox(height: 12),
                _HorizontalCards(children: [
                  for (final e in mine.take(8)) _HostCard(event: e, onTap: () => context.push(e.isDraft ? '/events/${e.id}/builder' : '/events/${e.id}/dashboard')),
                ]),
              ],
              if (joined.isNotEmpty) ...[
                const SizedBox(height: 26),
                SectionTitle(context.tr('Registries you joined'), actionLabel: context.tr('See all'), onAction: () => context.go('/my-gifts')),
                const SizedBox(height: 12),
                _HorizontalCards(children: [
                  for (final r in joined.take(8)) JoinedRegistryCard(registry: r, onTap: () => context.push('/r/${r.code}')),
                ]),
              ],
              const SizedBox(height: 26),
              SectionTitle(context.tr('Popular Occasions'), actionLabel: context.tr('View all'), onAction: () => context.push('/create')),
              const SizedBox(height: 12),
              AdaptiveTiles(
                children: [for (final o in occasions) _OccasionTile(info: o, onTap: () => context.push('/create?occasion=${o.key}'))],
              ),
              const SizedBox(height: 26),
              SectionTitle(context.tr('How it works')),
              const SizedBox(height: 12),
              AdaptiveTiles(
                minTileWidth: 96,
                children: [
                  _StepTile(emoji: '📝', title: context.tr('Create'), text: context.tr('Add the gifts you love')),
                  _StepTile(emoji: '💬', title: context.tr('Share'), text: context.tr('Send the code on WhatsApp')),
                  _StepTile(emoji: '🎉', title: context.tr('Celebrate'), text: context.tr('Guests pick — no duplicates')),
                ],
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 18),
                decoration: BoxDecoration(color: AppColors.plumSoft, borderRadius: BorderRadius.circular(18)),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.card_giftcard_rounded, color: AppColors.gold, size: 26),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        context.tr('One link. All gifts. No duplicates!'),
                        style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 14),
                      ),
                    ),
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

class _RegistryLoadNotice extends StatelessWidget {
  const _RegistryLoadNotice({required this.networkError, required this.onRetry});
  final bool networkError;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
      decoration: BoxDecoration(color: AppColors.warnSoft, borderRadius: BorderRadius.circular(16)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.cloud_off_outlined, color: AppColors.warn, size: 22),
          const SizedBox(width: 10),
          Expanded(child: Text(context.tr(networkError
              ? "Can't reach Shagun. Check your internet connection."
              : 'Some registries could not be loaded.'), style: const TextStyle(height: 1.4))),
        ]),
        Align(alignment: Alignment.centerRight, child: TextButton(
          onPressed: onRetry,
          style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
          child: Text(context.tr('Try again')),
        )),
      ]),
    );
  }
}

/// Search-bar look-alike (like Swiggy / Zomato): the fastest way to reach a friend's registry.
class _CodeBar extends StatelessWidget {
  const _CodeBar({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: context.tr('Enter a registry code or scan a QR code'),
      child: AppCard(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            const Icon(Icons.search_rounded, color: AppColors.plum),
            const SizedBox(width: 10),
            Expanded(
              child: Text(context.tr('Enter registry code'), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: AppColors.muted)),
            ),
            Container(width: 1, height: 22, color: AppColors.border),
            const SizedBox(width: 10),
            const Icon(Icons.qr_code_scanner_rounded, color: AppColors.plum),
          ],
        ),
      ),
    );
  }
}

/// Horizontal carousel whose height follows its content (no fixed heights, so nothing overflows).
class _HorizontalCards extends StatelessWidget {
  const _HorizontalCards({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < children.length; i++)
              Padding(
                padding: EdgeInsets.only(right: i == children.length - 1 ? 0 : 12),
                child: SizedBox(width: 270, child: children[i]),
              ),
          ],
        ),
      ),
    );
  }
}

class _HostCard extends StatelessWidget {
  const _HostCard({required this.event, required this.onTap});
  final EventModel event;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final o = occasionOf(event.occasion);
    return AppCard(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: AppColors.peach, borderRadius: BorderRadius.circular(16)),
            child: Text(o.emoji, textScaler: TextScaler.noScaling, style: const TextStyle(fontSize: 26)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(event.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppTheme.display(15.5, height: 1.2)),
                const SizedBox(height: 3),
                Text(formatDate(event.eventDate, hindi: Localizations.localeOf(context).languageCode == 'hi'), style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                const SizedBox(height: 6),
                Wrap(spacing: 6, runSpacing: 4, children: [
                  event.isDraft
                      ? StatusPill(context.tr('Draft'), background: AppColors.warnSoft, foreground: AppColors.warn)
                      : StatusPill(context.tr('Live'), background: AppColors.successSoft, foreground: AppColors.success),
                  StatusPill('${event.giftCount} ${context.tr('gifts')}', background: AppColors.plumSoft, foreground: AppColors.plum),
                ]),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StepTile extends StatelessWidget {
  const _StepTile({required this.emoji, required this.title, required this.text});
  final String emoji;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(emoji, textScaler: TextScaler.noScaling, style: const TextStyle(fontSize: 26)),
          const SizedBox(height: 6),
          Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
          const SizedBox(height: 2),
          Text(text, style: const TextStyle(color: AppColors.muted, fontSize: 11.5, height: 1.35)),
        ],
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.onCreate});
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFFFE3C8), Color(0xFFFCD3C4)]),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final showArtwork = constraints.maxWidth >= 280 &&
              MediaQuery.textScalerOf(context).scale(14) <= 19;
          return Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.tr('Celebrate together. Gift what matters.'), style: AppTheme.display(23, height: 1.2)),
                    const SizedBox(height: 8),
                    Text(
                      context.tr('Create a wishlist for any occasion and let your loved ones choose with ease.'),
                      style: TextStyle(fontSize: 11.5, color: AppColors.ink, height: 1.4),
                    ),
                    const SizedBox(height: 14),
                    FilledButton(
                      onPressed: onCreate,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.plum,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text(
                        context.tr('Create your registry →'),
                        textAlign: TextAlign.center,
                        style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
              if (showArtwork) ...[
                const SizedBox(width: 12),
                const ExcludeSemantics(
                  child: SizedBox(
                    width: 112,
                    height: 134,
                    child: Stack(
                      children: [
                        Positioned(right: 0, bottom: 0, child: Text('🎁', textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 86))),
                        Positioned(left: 4, top: 0, child: Text('✨', textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 24))),
                        Positioned(right: 9, top: 6, child: Text('💍', textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 27))),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _OccasionTile extends StatelessWidget {
  const _OccasionTile({required this.info, required this.onTap});
  final OptionInfo info;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: Icon(Icons.arrow_forward_rounded, size: 15, color: AppColors.plum.withValues(alpha: 0.7)),
          ),
          Container(
            width: 52,
            height: 52,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: AppColors.peach, shape: BoxShape.circle),
            child: Text(info.emoji, textScaler: TextScaler.noScaling, style: const TextStyle(fontSize: 28)),
          ),
          const SizedBox(height: 10),
          Text(context.tr(info.label), textAlign: TextAlign.center, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.ink)),
        ],
      ),
    );
  }
}
