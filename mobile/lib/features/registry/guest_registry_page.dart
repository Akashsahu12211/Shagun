import 'package:flutter/material.dart';
import 'package:shagun/core/localization/language.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shagun/core/theme/app_colors.dart';
import 'package:shagun/core/theme/app_theme.dart';
import 'package:shagun/core/utils/format.dart';
import 'package:shagun/core/utils/meta.dart';
import 'package:shagun/core/widgets/states.dart';
import 'package:shagun/core/widgets/success_sheet.dart';
import 'package:shagun/core/widgets/ui.dart';
import 'package:shagun/core/widgets/gift_art.dart';
import 'package:shagun/features/gifts/gift_models.dart';
import 'package:shagun/features/registry/gift_card.dart';
import 'package:shagun/features/registry/registry_models.dart';
import 'package:shagun/features/registry/registry_repository.dart';
import 'package:shagun/features/registry/reserve_sheet.dart';

enum _Filter { all, available, group, mine }

/// What a guest sees after opening a registry by its code: browse, search, filter and pick more gifts any time.
class GuestRegistryPage extends ConsumerStatefulWidget {
  const GuestRegistryPage({super.key, required this.code});
  final String code;

  @override
  ConsumerState<GuestRegistryPage> createState() => _GuestRegistryPageState();
}

class _GuestRegistryPageState extends ConsumerState<GuestRegistryPage> {
  final _search = TextEditingController();
  _Filter _filter = _Filter.all;
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _changed() {
    ref.invalidate(registryProvider(widget.code));
    ref.invalidate(joinedRegistriesProvider);
    ref.invalidate(myGiftsProvider);
  }

  Future<void> _openGift(Gift g) async {
    await context.push('/r/${widget.code}/gift/${g.id}?from=registry');
    if (mounted) _changed();
  }

  Future<void> _reserve(Gift g, Registry r) async {
    final done = await showReserveSheet(context, gift: g);
    if (!done || !mounted) return;
    _changed();
    final choice = await showSuccessSheet(
      context,
      title: context.tr('Gift reserved!'),
      message: Localizations.localeOf(context).languageCode == 'hi'
          ? '${g.title} आप लाएँगे। ${r.hostName.isEmpty ? context.tr('The host') : r.hostName} आपका संदेश देख सकते हैं।'
          : '${g.title} is yours to bring. ${r.hostName.isEmpty ? 'The host' : r.hostName} can see your message.',
      primaryLabel: context.tr('Pick another gift'),
      secondaryLabel: context.tr('View my picks'),
    );
    if (choice == 'secondary' && mounted) {
      final fresh = await ref.read(registryProvider(widget.code).future);
      if (mounted) _showPicks(fresh);
    }
  }

  Future<void> _contribute(Gift g) async {
    await context.push('/r/${widget.code}/gift/${g.id}/contribute');
    if (mounted) _changed();
  }

  List<Gift> _visible(List<Gift> all) {
    final q = _query.toLowerCase();
    return all.where((g) {
      if (q.isNotEmpty && !g.title.toLowerCase().contains(q) && !context.catalogTitle(g.title).toLowerCase().contains(q)) return false;
      switch (_filter) {
        case _Filter.all:
          return true;
        case _Filter.available:
          return g.isAvailable || g.status == 'FUNDING';
        case _Filter.group:
          return g.allowContributions && g.status != 'RESERVED';
        case _Filter.mine:
          return g.reservedByMe || g.myPledgeInr != null;
      }
    }).toList();
  }

  void _showPicks(Registry r) {
    final picks = r.gifts.where((g) => g.reservedByMe || g.myPledgeInr != null).toList();
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: AppColors.cream,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.tr('Your picks here'), style: AppTheme.display(22)),
            const SizedBox(height: 4),
            Text(context.tr('Tap a gift to change or cancel it'), style: TextStyle(color: AppColors.muted, fontSize: 12.5)),
            const SizedBox(height: 12),
            if (picks.isEmpty)
              Padding(padding: const EdgeInsets.symmetric(vertical: 24), child: Center(child: Text(context.tr('Nothing picked yet'))))
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: picks.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final g = picks[i];
                    final (rawLabel, bg, fg) = giftStatusStyle(g);
                    final label = context.giftStatus(rawLabel);
                    return AppCard(
                      onTap: () {
                        Navigator.pop(ctx);
                        _openGift(g);
                      },
                      padding: const EdgeInsets.all(12),
                      child: MediaQuery.textScalerOf(context).scale(14) / 14 > 1.4
                          ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(context.catalogTitle(g.title), style: const TextStyle(fontWeight: FontWeight.w600)),
                              const SizedBox(height: 8),
                              StatusPill(label, background: bg, foreground: fg),
                            ])
                          : Row(children: [
                              Expanded(child: Text(context.catalogTitle(g.title), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600))),
                              const SizedBox(width: 8),
                              Flexible(child: StatusPill(label, background: bg, foreground: fg)),
                            ]),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final registry = ref.watch(registryProvider(widget.code));
    final data = registry.valueOrNull;
    final picks = data == null || data.host ? 0 : data.gifts.where((g) => g.reservedByMe || g.myPledgeInr != null).length;
    return Scaffold(
      appBar: AppBar(
        title: const ShagunLogo(size: 22),
        actions: [
          IconButton(
            tooltip: context.tr('Share registry code'),
            icon: const Icon(Icons.share_outlined),
            onPressed: () => Share.share(Localizations.localeOf(context).languageCode == 'hi'
                ? 'Shagun पर हमारी रजिस्ट्री से उपहार चुनें 🎁\nरजिस्ट्री कोड: ${widget.code}'
                : 'Pick a gift from our registry on Shagun 🎁\nRegistry code: ${widget.code}'),
          ),
        ],
      ),
      body: registry.when(
        loading: () => const SkeletonList(count: 4, height: 120),
        error: (e, _) => ErrorState(error: e, onRetry: () => ref.invalidate(registryProvider(widget.code))),
        data: (r) => RefreshIndicator(
          onRefresh: () async => ref.refresh(registryProvider(widget.code).future),
          child: _content(r),
        ),
      ),
      bottomNavigationBar: picks == 0
          ? null
          : SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
                decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: AppColors.border))),
                child: Row(
                  children: [
                    const Icon(Icons.shopping_bag_outlined, color: AppColors.plum),
                    const SizedBox(width: 10),
                    Expanded(child: Text(Localizations.localeOf(context).languageCode == 'hi'
                        ? 'इस रजिस्ट्री में $picks चुने हुए उपहार'
                        : '$picks ${picks == 1 ? 'pick' : 'picks'} in this registry', style: const TextStyle(fontWeight: FontWeight.w700))),
                    FilledButton(
                      onPressed: () => _showPicks(data!),
                      style: FilledButton.styleFrom(backgroundColor: AppColors.plum, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                      child: Text(context.tr('View')),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _content(Registry r) {
    final visible = _visible(r.gifts);
    final mineCount = r.gifts.where((g) => g.reservedByMe || g.myPledgeInr != null).length;
    final chips = <(_Filter, String)>[
      (_Filter.all, '${context.tr('All')} (${r.gifts.length})'),
      (_Filter.available, 'Available'),
      (_Filter.group, 'Group gifts'),
      if (!r.host) (_Filter.mine, '${context.tr('My picks')} ($mineCount)'),
    ];
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
      children: [
        _Hero(registry: r),
        const SizedBox(height: 18),
        TextField(
          controller: _search,
          onChanged: (v) => setState(() => _query = v.trim()),
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: context.tr('Search gifts'),
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: _query.isEmpty
                ? null
                : IconButton(tooltip: context.tr('Clear search'), icon: const Icon(Icons.close_rounded), onPressed: () => setState(() {
                      _search.clear();
                      _query = '';
                    })),
          ),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final c in chips)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(context.tr(c.$2)),
                    selected: _filter == c.$1,
                    showCheckmark: false,
                    selectedColor: AppColors.plum,
                    labelStyle: TextStyle(color: _filter == c.$1 ? Colors.white : AppColors.ink, fontWeight: FontWeight.w600, fontSize: 12.5),
                    onSelected: (_) => setState(() => _filter = c.$1),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(context.tr('Gift Wishlist'), style: AppTheme.display(22)),
        const SizedBox(height: 12),
        if (r.gifts.isEmpty)
          Padding(padding: const EdgeInsets.only(top: 30), child: EmptyState(emoji: '🎁', title: context.tr('No gifts yet'), subtitle: context.tr('The host is still adding gifts.')))
        else if (visible.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 30),
            child: EmptyState(
              emoji: '🔍',
              title: context.tr('No gifts match'),
              subtitle: context.tr('Try another search or filter.'),
              actionLabel: context.tr('Show all gifts'),
              onAction: () => setState(() {
                _filter = _Filter.all;
                _search.clear();
                _query = '';
              }),
            ),
          )
        else
          AdaptiveTiles(
            minTileWidth: 150,
            maxColumns: 2,
            children: [
              for (final g in visible)
                GiftCard(
                  key: ValueKey(g.id),
                  gift: g,
                  isHost: r.host,
                  heroTag: 'gift-art-${g.id}',
                  onOpen: () => _openGift(g),
                  onReserve: () => _reserve(g, r),
                  onContribute: () => _contribute(g),
                ),
            ],
          ),
      ],
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.registry});
  final Registry registry;

  String _countdown(BuildContext context) {
    final today = DateTime.now();
    final days = DateTime(registry.eventDate.year, registry.eventDate.month, registry.eventDate.day)
        .difference(DateTime(today.year, today.month, today.day))
        .inDays;
    if (days == 0) return context.tr('Today 🎉');
    if (days == 1) return context.tr('Tomorrow');
    if (days > 1) return Localizations.localeOf(context).languageCode == 'hi' ? '$days दिन बाद' : 'In $days days';
    return Localizations.localeOf(context).languageCode == 'hi' ? 'आयोजन ${-days} दिन पहले था' : 'Event was ${-days} days ago';
  }

  @override
  Widget build(BuildContext context) {
    final largeText = MediaQuery.textScalerOf(context).scale(14) / 14 > 1.4;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFFFE3C8), Color(0xFFFCD9CF)]),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (largeText) ...[
          GiftArt(category: 'OTHER', emoji: occasionOf(registry.occasion).emoji, imageUrl: registry.coverUrl, size: 56, radius: 28),
          const SizedBox(height: 12),
        ],
        Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!largeText) ...[
            GiftArt(category: 'OTHER', emoji: occasionOf(registry.occasion).emoji, imageUrl: registry.coverUrl, size: 72, radius: 36),
            const SizedBox(width: 14),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(registry.title, style: AppTheme.display(20, height: 1.2)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.calendar_today_outlined, size: 13, color: AppColors.muted),
                      const SizedBox(width: 5),
                      Flexible(child: Text('${formatDate(registry.eventDate, hindi: Localizations.localeOf(context).languageCode == 'hi')} • ${registry.city}', style: const TextStyle(fontSize: 12, color: AppColors.muted))),
                    ]),
                    StatusPill(_countdown(context), background: Colors.white, foreground: AppColors.plum),
                  ],
                ),
                if (registry.message != null) ...[
                  const SizedBox(height: 8),
                  Text('${registry.message} ❤️', style: GoogleFonts.poppins(fontSize: 12, fontStyle: FontStyle.italic, color: AppColors.plum, height: 1.35)),
                ],
              ],
            ),
          ),
        ],
        ),
      ]),
    );
  }
}
