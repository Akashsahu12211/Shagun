import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shagun/core/network/api_client.dart';
import 'package:shagun/core/theme/app_colors.dart';
import 'package:shagun/core/utils/format.dart';
import 'package:shagun/core/utils/meta.dart';
import 'package:shagun/core/widgets/gift_art.dart';
import 'package:shagun/core/widgets/states.dart';
import 'package:shagun/core/widgets/step_header.dart';
import 'package:shagun/core/widgets/ui.dart';
import 'package:shagun/features/events/event_repository.dart';
import 'package:shagun/features/gifts/gift_form_sheet.dart';
import 'package:shagun/features/gifts/gift_models.dart';
import 'package:shagun/features/gifts/gift_repository.dart';

const _priorityStyles = {
  'HIGH': (AppColors.dangerSoft, AppColors.danger),
  'MEDIUM': (AppColors.warnSoft, AppColors.warn),
  'LOW': (AppColors.successSoft, AppColors.success),
};

/// Step 3: pick gifts from the catalog, paste a product link, or add your own; manage the current list.
class RegistryBuilderPage extends ConsumerStatefulWidget {
  const RegistryBuilderPage({super.key, required this.eventId});
  final int eventId;

  @override
  ConsumerState<RegistryBuilderPage> createState() => _RegistryBuilderPageState();
}

class _RegistryBuilderPageState extends ConsumerState<RegistryBuilderPage> {
  final _search = TextEditingController();
  String _category = 'ALL';
  String _query = '';
  final Map<int, String> _picks = {}; // catalog item id -> chosen priority
  bool _busy = false;
  bool _fetchingLink = false;
  GiftSort _giftSort = GiftSort.priority;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool get _looksLikeUrl => _query.startsWith('http://') || _query.startsWith('https://');

  Future<void> _fetchLink() async {
    setState(() => _fetchingLink = true);
    try {
      final preview = await ref.read(giftRepositoryProvider).linkPreview(_query);
      if (!mounted) return;
      final saved = await showGiftForm(context, eventId: widget.eventId, prefill: preview);
      if (saved) _afterGiftsChanged();
    } catch (e) {
      if (mounted) {
        showMessage(context, ApiFailure.from(e).message, error: true);
        // Let the host fill the details by hand with the link kept.
        final saved = await showGiftForm(context, eventId: widget.eventId, prefill: LinkPreview(url: _query, title: ''));
        if (saved) _afterGiftsChanged();
      }
    } finally {
      if (mounted) setState(() => _fetchingLink = false);
    }
  }

  void _afterGiftsChanged() {
    _search.clear();
    setState(() => _query = '');
    ref.invalidate(eventGiftsProvider(widget.eventId));
    ref.invalidate(myEventsProvider);
  }

  Future<void> _savePicks(List<CatalogItem> catalog) async {
    if (_picks.isEmpty) return;
    final drafts = <GiftDraft>[];
    for (final item in catalog) {
      final priority = _picks[item.id];
      if (priority == null) continue;
      drafts.add(GiftDraft(
        title: item.title,
        category: item.category,
        priority: priority,
        priceInr: item.priceInr,
        emoji: item.emoji,
        allowContributions: item.priceInr >= 3000,
      ));
    }
    await ref.read(giftRepositoryProvider).addAll(widget.eventId, drafts);
    _picks.clear();
    ref.invalidate(eventGiftsProvider(widget.eventId));
    ref.invalidate(myEventsProvider);
  }

  Future<void> _saveDraft() async {
    setState(() => _busy = true);
    try {
      await _savePicks(ref.read(catalogProvider).valueOrNull ?? const []);
      if (mounted) {
        context.go('/events');
        showMessage(context, 'Draft saved');
      }
    } catch (e) {
      if (mounted) showMessage(context, ApiFailure.from(e).message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _continue() async {
    setState(() => _busy = true);
    try {
      await _savePicks(ref.read(catalogProvider).valueOrNull ?? const []);
      await ref.read(eventRepositoryProvider).publish(widget.eventId);
      ref.invalidate(myEventsProvider);
      if (mounted) context.pushReplacement('/events/${widget.eventId}/share');
    } catch (e) {
      if (mounted) showMessage(context, ApiFailure.from(e).message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final gifts = ref.watch(eventGiftsProvider(widget.eventId));
    final count = gifts.valueOrNull?.length ?? 0;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const ShagunLogo(size: 22),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(124),
            child: Column(
              children: [
                const Padding(padding: EdgeInsets.fromLTRB(20, 0, 20, 10), child: StepHeader(current: 2)),
                TabBar(
                  labelColor: AppColors.plum,
                  unselectedLabelColor: AppColors.muted,
                  indicatorColor: AppColors.plum,
                  labelStyle: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 13.5),
                  tabs: [const Tab(text: 'Add gifts'), Tab(text: 'Your list ($count)')],
                ),
              ],
            ),
          ),
        ),
        body: TabBarView(children: [_browseTab(), _listTab(gifts)]),
        bottomNavigationBar: SafeArea(
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
            decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: AppColors.border))),
            child: Row(
              children: [
                Expanded(child: SecondaryButton(label: 'Save Draft', onPressed: _busy ? null : _saveDraft)),
                const SizedBox(width: 12),
                Expanded(
                  child: PrimaryButton(
                    label: _picks.isEmpty ? 'Continue →' : 'Continue (${_picks.length}) →',
                    loading: _busy,
                    onPressed: _continue,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _browseTab() {
    final catalog = ref.watch(catalogProvider);
    final existing = (ref.watch(eventGiftsProvider(widget.eventId)).valueOrNull ?? const <Gift>[])
        .map((g) => g.title.toLowerCase())
        .toSet();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
          child: TextField(
            controller: _search,
            onChanged: (v) => setState(() => _query = v.trim()),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Search products... or paste URL',
              suffixIcon: _query.isEmpty
                  ? const Icon(Icons.search_rounded)
                  : IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => setState(() {
                        _search.clear();
                        _query = '';
                      })),
            ),
          ),
        ),
        SizedBox(
          height: 42,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            children: [
              for (final c in [const OptionInfo('ALL', 'All', ''), ...categories.where((c) => c.key != 'OTHER')])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(c.label),
                    selected: _category == c.key,
                    selectedColor: AppColors.plum,
                    labelStyle: TextStyle(color: _category == c.key ? Colors.white : AppColors.ink, fontWeight: FontWeight.w600, fontSize: 12.5),
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _category = c.key),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: catalog.when(
            loading: () => const SkeletonGrid(columns: 3, height: 170),
            error: (e, _) => ErrorState(error: e, onRetry: () => ref.invalidate(catalogProvider)),
            data: (items) {
              final filtered = items
                  .where((i) => _category == 'ALL' || i.category == _category)
                  .where((i) => _looksLikeUrl || _query.isEmpty || i.title.toLowerCase().contains(_query.toLowerCase()))
                  .toList();
              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                children: [
                  if (_looksLikeUrl)
                    AppCard(
                      color: AppColors.plumSoft,
                      borderColor: AppColors.plumSoft,
                      onTap: _fetchingLink ? null : _fetchLink,
                      child: Row(children: [
                        const Icon(Icons.link_rounded, color: AppColors.plum),
                        const SizedBox(width: 12),
                        const Expanded(child: Text('Add this product from the link', style: TextStyle(fontWeight: FontWeight.w600))),
                        _fetchingLink
                            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.plum))
                            : const Icon(Icons.arrow_forward_rounded, color: AppColors.plum),
                      ]),
                    )
                  else
                    OutlinedButton.icon(
                      onPressed: () async {
                        final saved = await showGiftForm(context, eventId: widget.eventId);
                        if (saved) _afterGiftsChanged();
                      },
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Add your own item'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.plum,
                        minimumSize: const Size.fromHeight(46),
                        side: const BorderSide(color: AppColors.plum),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  const SizedBox(height: 14),
                  if (!_looksLikeUrl && filtered.isEmpty)
                    const Padding(padding: EdgeInsets.only(top: 30), child: EmptyState(emoji: '🔍', title: 'Nothing found', subtitle: 'Try another word or add your own item.'))
                  else if (!_looksLikeUrl)
                    AdaptiveTiles(
                      minTileWidth: 96,
                      spacing: 10,
                      children: [
                        for (final item in filtered) _CatalogTile(
                          item: item,
                          added: existing.contains(item.title.toLowerCase()),
                          priority: _picks[item.id],
                          onToggle: () => setState(() {
                            if (_picks.containsKey(item.id)) {
                              _picks.remove(item.id);
                            } else {
                              _picks[item.id] = defaultPriorityFor(item.priceInr);
                            }
                          }),
                          onCyclePriority: () => setState(() {
                            final current = _picks[item.id] ?? defaultPriorityFor(item.priceInr);
                            final next = priorities[(priorities.indexWhere((p) => p.key == current) + 1) % priorities.length].key;
                            _picks[item.id] = next;
                          }),
                        ),
                      ],
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _listTab(AsyncValue<List<Gift>> gifts) {
    return gifts.when(
      loading: () => const SkeletonList(),
      error: (e, _) => ErrorState(error: e, onRetry: () => ref.invalidate(eventGiftsProvider(widget.eventId))),
      data: (list) {
        if (list.isEmpty) {
          return const EmptyState(emoji: '🎁', title: 'Your list is empty', subtitle: 'Pick items from "Add gifts" and tap Continue.');
        }
        final sorted = sortGifts(list, _giftSort);
        return Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: DropdownButtonFormField<GiftSort>(
              initialValue: _giftSort,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Sort gifts'),
              items: const [
                DropdownMenuItem(value: GiftSort.priority, child: Text('Priority')),
                DropdownMenuItem(value: GiftSort.priceLow, child: Text('Price: low to high', overflow: TextOverflow.ellipsis)),
                DropdownMenuItem(value: GiftSort.priceHigh, child: Text('Price: high to low', overflow: TextOverflow.ellipsis)),
              ],
              onChanged: (value) { if (value != null) setState(() => _giftSort = value); },
            ),
          ),
          Expanded(child: ListView.separated(
          padding: const EdgeInsets.all(20),
          itemCount: sorted.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (_, i) => _ListedGift(
            gift: sorted[i],
            onReceived: () async {
              final received = !sorted[i].received;
              final ok = await confirmDialog(context, title: received ? 'Mark as received?' : 'Undo received status?', message: received ? 'Mark the entire gift as received. Guests will not be able to change their picks until you undo this.' : 'Guests can change their picks again.', confirmLabel: received ? 'Mark received' : 'Undo');
              if (!ok) return;
              try {
                await ref.read(giftRepositoryProvider).setReceived(widget.eventId, sorted[i].id, received);
                _afterGiftsChanged();
              } catch (e) {
                if (mounted) showMessage(context, ApiFailure.from(e).message, error: true);
              }
            },
            onEdit: () async {
              final saved = await showGiftForm(context, eventId: widget.eventId, existing: sorted[i]);
              if (saved) _afterGiftsChanged();
            },
            onDelete: () async {
              final ok = await confirmDialog(context, title: 'Remove gift?', message: 'Remove "${sorted[i].title}" from your registry?', confirmLabel: 'Remove', danger: true);
              if (!ok) return;
              try {
                await ref.read(giftRepositoryProvider).delete(widget.eventId, sorted[i].id);
                _afterGiftsChanged();
              } catch (e) {
                if (mounted) showMessage(context, ApiFailure.from(e).message, error: true);
              }
            },
          ),
          )),
        ]);
      },
    );
  }
}

class _CatalogTile extends StatelessWidget {
  const _CatalogTile({required this.item, required this.added, required this.priority, required this.onToggle, required this.onCyclePriority});
  final CatalogItem item;
  final bool added;
  final String? priority;
  final VoidCallback onToggle;
  final VoidCallback onCyclePriority;

  @override
  Widget build(BuildContext context) {
    final selected = priority != null;
    final shownPriority = priority ?? defaultPriorityFor(item.priceInr);
    final style = _priorityStyles[shownPriority]!;
    return GestureDetector(
      onTap: added ? null : onToggle,
      child: Opacity(
        opacity: added ? 0.55 : 1,
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: selected ? AppColors.plum : AppColors.border, width: selected ? 2 : 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(child: GiftArt(category: item.category, emoji: item.emoji, size: 70, radius: 12)),
              const SizedBox(height: 6),
              Text(item.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, height: 1.2)),
              const SizedBox(height: 2),
              Text(rupees(item.priceInr), style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.plum)),
              const SizedBox(height: 8),
              const Spacer(),
              Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: added
                          ? const StatusPill('Added', background: AppColors.successSoft, foreground: AppColors.success)
                          : StatusPill(priorityOf(shownPriority).label, background: style.$1, foreground: style.$2, onTap: selected ? onCyclePriority : null),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(added ? Icons.check_circle_rounded : (selected ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded),
                      size: 20, color: selected || added ? AppColors.plum : AppColors.border),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ListedGift extends StatelessWidget {
  const _ListedGift({required this.gift, required this.onEdit, required this.onDelete, required this.onReceived});
  final Gift gift;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onReceived;

  @override
  Widget build(BuildContext context) {
    final style = _priorityStyles[gift.priority]!;
    return AppCard(
      padding: const EdgeInsets.all(10),
      child: Row(
        children: [
          GiftArt(category: gift.category, emoji: gift.emoji, imageUrl: gift.imageUrl, size: 60, radius: 14),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(gift.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text('${rupees(gift.priceInr)}${gift.quantity > 1 ? '  ×${gift.quantity}' : ''}', style: GoogleFonts.poppins(fontWeight: FontWeight.w700, color: AppColors.plum, fontSize: 13)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    StatusPill(priorityOf(gift.priority).label, background: style.$1, foreground: style.$2),
                    if (!gift.isAvailable)
                      StatusPill(gift.received ? 'Received' : (gift.status == 'RESERVED' ? 'Reserved' : (gift.status == 'FUNDED' ? 'Funded' : 'Funding ${gift.fundedPercent}%')),
                          background: AppColors.plumSoft, foreground: AppColors.plum),
                  ],
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (v) { if (v == 'edit') { onEdit(); } else if (v == 'received') { onReceived(); } else { onDelete(); } },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'edit', child: Text('Edit')),
              PopupMenuItem(value: 'received', child: Text(gift.received ? 'Undo received' : 'Mark received')),
              const PopupMenuItem(value: 'delete', child: Text('Remove')),
            ],
          ),
        ],
      ),
    );
  }
}
