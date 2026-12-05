import 'package:flutter/material.dart';
import 'package:shagun/core/localization/language.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shagun/core/network/api_client.dart';
import 'package:shagun/core/theme/app_colors.dart';
import 'package:shagun/core/theme/app_theme.dart';
import 'package:shagun/core/utils/format.dart';
import 'package:shagun/core/utils/meta.dart';
import 'package:shagun/core/widgets/gift_art.dart';
import 'package:shagun/core/widgets/states.dart';
import 'package:shagun/core/widgets/success_sheet.dart';
import 'package:shagun/core/widgets/ui.dart';
import 'package:shagun/features/gifts/gift_models.dart';
import 'package:shagun/features/registry/registry_repository.dart';
import 'package:shagun/features/registry/reserve_sheet.dart';

class GiftDetailPage extends ConsumerStatefulWidget {
  const GiftDetailPage({super.key, required this.code, required this.giftId});
  final String code;
  final int giftId;

  @override
  ConsumerState<GiftDetailPage> createState() => _GiftDetailPageState();
}

class _GiftDetailPageState extends ConsumerState<GiftDetailPage> {
  bool _busy = false;

  GiftKey get _key => (code: widget.code, id: widget.giftId);

  void _refresh() {
    ref.invalidate(giftDetailProvider(_key));
    ref.invalidate(registryProvider(widget.code));
    ref.invalidate(myGiftsProvider);
    ref.invalidate(joinedRegistriesProvider);
  }

  bool get _fromRegistry => GoRouterState.of(context).uri.queryParameters['from'] == 'registry';

  /// Back to the full registry: pop when we came from it, otherwise open it on top of this page.
  void _openRegistry() {
    if (_fromRegistry && context.canPop()) {
      context.pop();
    } else {
      context.push('/r/${widget.code}');
    }
  }

  Future<void> _reserve(Gift gift) async {
    final done = await showReserveSheet(context, gift: gift);
    if (!done || !mounted) return;
    _refresh();
    final choice = await showSuccessSheet(
      context,
      title: context.tr('Gift reserved!'),
      message: Localizations.localeOf(context).languageCode == 'hi'
          ? '${gift.title} आप लाएँगे। मेज़बान आपका संदेश देख सकते हैं।'
          : '${gift.title} is yours to bring. The host can see your message.',
      primaryLabel: context.tr('Pick another gift'),
      secondaryLabel: context.tr('Stay on this gift'),
    );
    if (choice == 'primary' && mounted) _openRegistry();
  }

  Future<void> _run(Future<void> Function() action, String okMessage) async {
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) showMessage(context, okMessage);
      _refresh();
    } catch (e) {
      if (mounted) showMessage(context, ApiFailure.from(e).message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _editMessage(Gift gift, {required bool pledge}) async {
    try {
      final message = await ref.read(registryRepositoryProvider).getMessage(gift.id, pledge: pledge);
      if (!mounted) return;
      final value = await showDialog<String>(
        context: context,
        builder: (_) => EditMessageDialog(initialMessage: message),
      );
      if (value != null && mounted) {
        await _run(() => ref.read(registryRepositoryProvider).updateMessage(gift.id, pledge: pledge, message: value.trim()), 'Message updated');
      }
    } catch (error) {
      if (mounted) showMessage(context, 'Could not load your message. Please try again.', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final gift = ref.watch(giftDetailProvider(_key));
    final isHost = ref.watch(registryProvider(widget.code)).valueOrNull?.host ?? false;
    return Scaffold(
      appBar: AppBar(
        title: const ShagunLogo(size: 22),
        actions: [
          IconButton(
            tooltip: context.tr('Share gift'),
            icon: const Icon(Icons.share_outlined),
            onPressed: () => Share.share(Localizations.localeOf(context).languageCode == 'hi'
                ? 'हमारी Shagun रजिस्ट्री में यह उपहार देखें 🎁\nरजिस्ट्री कोड: ${widget.code}'
                : 'Take a look at this gift on our Shagun registry 🎁\nRegistry code: ${widget.code}'),
          ),
        ],
      ),
      body: gift.when(
        loading: () => const SkeletonList(count: 3, height: 160),
        error: (e, _) => ErrorState(error: e, onRetry: _refresh),
        data: (g) => RefreshIndicator(
          onRefresh: () async {
            _refresh();
            try {
              await ref.read(giftDetailProvider(_key).future);
            } catch (_) {
              // The error state offers a retry if refreshing fails.
            }
          },
          child: _body(g),
        ),
      ),
      bottomNavigationBar: gift.maybeWhen(data: (g) => isHost ? null : _actions(g), orElse: () => null),
    );
  }

  Widget _body(Gift g) {
    final priority = priorityOf(g.priority);
    final (rawLabel, bg, fg) = _status(g);
    final label = context.tr(rawLabel);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      children: [
        Center(
          child: Hero(
            tag: 'gift-art-${g.id}',
            child: GiftArt(category: g.category, emoji: g.emoji, imageUrl: g.imageUrl, size: 230, radius: 26),
          ),
        ),
        const SizedBox(height: 18),
        Text(context.catalogTitle(g.title), style: AppTheme.display(25, height: 1.2)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(rupees(g.priceInr), style: GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.plum)),
            if (g.quantity > 1) Text('× ${g.quantity}', style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600)),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            StatusPill('${context.tr(priority.label)} ${context.tr('Priority')} ${priority.emoji}', background: AppColors.warnSoft, foreground: AppColors.warn),
            StatusPill(label, background: bg, foreground: fg),
          ],
        ),
        if (g.productUrl != null) ...[
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => launchUrl(Uri.parse(g.productUrl!), mode: LaunchMode.externalApplication),
              style: TextButton.styleFrom(minimumSize: const Size(48, 48), padding: const EdgeInsets.symmetric(horizontal: 8)),
              icon: const Icon(Icons.storefront_outlined, size: 20),
              label: Row(mainAxisSize: MainAxisSize.min, children: [
                Flexible(child: Text('${context.tr('From')} ${g.storeName ?? context.tr('store')}', style: const TextStyle(fontWeight: FontWeight.w600))),
                const SizedBox(width: 4),
                const Icon(Icons.open_in_new_rounded, size: 16),
              ]),
            ),
          ),
        ],
        if (g.allowContributions && g.pledgedInr > 0) ...[
          const SizedBox(height: 18),
          _Progress(gift: g),
        ],
        if (g.hostNote != null) ...[
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Icon(Icons.favorite_rounded, size: 16, color: AppColors.danger),
                  const SizedBox(width: 6),
                  Text(context.tr('Host Note'), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                ]),
                const SizedBox(height: 6),
                Text(g.hostNote!, style: const TextStyle(height: 1.45)),
              ],
            ),
          ),
        ],
        if (g.quantity > 1) ...[
          const SizedBox(height: 12),
          Text(Localizations.localeOf(context).languageCode == 'hi'
              ? '${g.quantity} में से ${g.reservedCount} पहले से आरक्षित'
              : '${g.reservedCount} of ${g.quantity} already reserved', style: const TextStyle(color: AppColors.muted, fontSize: 13)),
        ],
        const SizedBox(height: 26),
        _MoreGifts(code: widget.code, currentId: g.id, onOpenRegistry: _openRegistry),
      ],
    );
  }

  (String, Color, Color) _status(Gift g) {
    if (g.received) return ('Received', AppColors.successSoft, AppColors.success);
    if (g.reservedByMe) return ('Reserved by you', AppColors.successSoft, AppColors.success);
    switch (g.status) {
      case 'AVAILABLE':
        return ('Available', AppColors.successSoft, AppColors.success);
      case 'RESERVED':
        return ('Reserved', AppColors.warnSoft, AppColors.warn);
      case 'FUNDING':
        return ('Group gift in progress', AppColors.plumSoft, AppColors.plum);
      default:
        return ('Fully funded', AppColors.successSoft, AppColors.success);
    }
  }

  Widget? _actions(Gift g) {
    Widget wrap(List<Widget> children) => SafeArea(
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: AppColors.border))),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.45),
              child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: children)),
            ),
          ),
        );

    if (g.received) {
      return wrap([Text(context.tr('The host has received this gift.'), textAlign: TextAlign.center)]);
    }
    if (g.reservedByMe) {
      return wrap([
        Text(context.tr("🎁 You've reserved this gift. Bring it along on the day!"), textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
        const SizedBox(height: 10),
        PrimaryButton(label: context.tr('Pick another gift'), icon: Icons.add_shopping_cart_rounded, onPressed: _openRegistry),
        TextButton(onPressed: _busy ? null : () => _editMessage(g, pledge: false), child: Text(context.tr('Edit message'))),
        const SizedBox(height: 8),
        SecondaryButton(
          label: context.tr('Cancel reservation'),
          danger: true,
          onPressed: _busy ? null : () async {
            final ok = await confirmDialog(context, title: context.tr('Cancel reservation?'), message: context.tr('Someone else will be able to reserve this gift.'), confirmLabel: context.tr('Cancel it'), danger: true);
            if (ok) await _run(() => ref.read(registryRepositoryProvider).cancelReservation(g.id), 'Reservation cancelled');
          },
        ),
      ]);
    }
    if (g.myPledgeInr != null) {
      return wrap([
        Text(Localizations.localeOf(context).languageCode == 'hi'
          ? 'आपने ${rupees(g.myPledgeInr!)} का वादा किया है — यह रकम सीधे मेज़बान को दें।'
          : 'You pledged ${rupees(g.myPledgeInr!)} — hand it over to the host directly.', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
        TextButton(onPressed: _busy ? null : () => _editMessage(g, pledge: true), child: Text(context.tr('Edit message'))),
        const SizedBox(height: 10),
        SecondaryButton(
          label: context.tr('Withdraw my pledge'),
          danger: true,
          onPressed: _busy ? null : () async {
            final ok = await confirmDialog(context, title: context.tr('Withdraw pledge?'), message: Localizations.localeOf(context).languageCode == 'hi'
                ? '${rupees(g.myPledgeInr!)} का आपका योगदान वादा हटा दिया जाएगा।'
                : 'Your ${rupees(g.myPledgeInr!)} pledge will be removed.', confirmLabel: context.tr('Withdraw'), danger: true);
            if (ok) await _run(() => ref.read(registryRepositoryProvider).cancelContribution(g.id), 'Pledge withdrawn');
          },
        ),
      ]);
    }
    if (g.isAvailable) {
      return wrap([
        PrimaryButton(label: context.tr('Reserve this gift'), loading: _busy, onPressed: () => _reserve(g)),
        if (g.allowContributions) ...[
          const SizedBox(height: 8),
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () async {
              await context.push('/r/${widget.code}/gift/${g.id}/contribute');
              _refresh();
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
              child: Row(children: [
                const Icon(Icons.groups_rounded, color: AppColors.plum),
                const SizedBox(width: 10),
                Expanded(child: Text(context.tr('Or contribute to this item'), style: const TextStyle(fontWeight: FontWeight.w600))),
                const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
              ]),
            ),
          ),
        ],
      ]);
    }
    if (g.status == 'FUNDING') {
      return wrap([
        PrimaryButton(
          label: context.tr('Contribute to this gift'),
          icon: Icons.groups_rounded,
          onPressed: () async {
            await context.push('/r/${widget.code}/gift/${g.id}/contribute');
            _refresh();
          },
        ),
      ]);
    }
    return wrap([
      Text(g.status == 'FUNDED' ? context.tr('This gift is fully funded 🎉') : context.tr('Someone has already reserved this gift'), style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600)),
    ]);
  }
}

class EditMessageDialog extends StatefulWidget {
  const EditMessageDialog({super.key, required this.initialMessage});
  final String initialMessage;

  @override
  State<EditMessageDialog> createState() => _EditMessageDialogState();
}

class _EditMessageDialogState extends State<EditMessageDialog> {
  late final TextEditingController _controller = TextEditingController(text: widget.initialMessage);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(context.tr('Edit your message')),
        content: TextField(controller: _controller, maxLength: 300, maxLines: 3, decoration: InputDecoration(hintText: context.tr('Message for the host'))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(context.tr('Cancel'))),
          TextButton(onPressed: () => Navigator.pop(context, _controller.text), child: Text(context.tr('Save'))),
        ],
      );
}

class _Progress extends StatelessWidget {
  const _Progress({required this.gift});
  final Gift gift;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(spacing: 12, runSpacing: 4, alignment: WrapAlignment.spaceBetween, children: [
          Text(Localizations.localeOf(context).languageCode == 'hi' ? '${gift.fundedPercent}% का वादा' : '${gift.fundedPercent}% pledged', style: const TextStyle(fontWeight: FontWeight.w700)),
          Text('${rupees(gift.pledgedInr)} / ${rupees(gift.priceInr)}', style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
        ]),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(value: gift.fundedPercent / 100, minHeight: 10, backgroundColor: AppColors.plumSoft, color: AppColors.plum),
        ),
        const SizedBox(height: 6),
        Text(Localizations.localeOf(context).languageCode == 'hi'
            ? '${gift.contributorCount} लोगों ने योगदान का वादा किया'
            : '${gift.contributorCount} ${gift.contributorCount == 1 ? 'person has' : 'people have'} pledged', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
      ],
    );
  }
}

/// "More from this registry": lets a guest keep picking without going back and forth.
class _MoreGifts extends ConsumerWidget {
  const _MoreGifts({required this.code, required this.currentId, required this.onOpenRegistry});
  final String code;
  final int currentId;
  final VoidCallback onOpenRegistry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final registry = ref.watch(registryProvider(code)).valueOrNull;
    if (registry == null) return const SizedBox.shrink();
    final others = registry.gifts.where((x) => x.id != currentId && (x.isAvailable || x.status == 'FUNDING')).take(8).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(context.tr('More from this registry'), actionLabel: context.tr('See all'), onAction: onOpenRegistry),
        const SizedBox(height: 12),
        if (others.isEmpty)
          Text(context.tr('No other gifts are available right now.'), style: TextStyle(color: AppColors.muted))
        else
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final o in others)
                    Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: SizedBox(
                        width: 132,
                        child: AppCard(
                          padding: const EdgeInsets.all(10),
                          onTap: () => context.pushReplacement('/r/$code/gift/${o.id}?from=registry'),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Center(child: GiftArt(category: o.category, emoji: o.emoji, imageUrl: o.imageUrl, size: 72, radius: 12)),
                              const SizedBox(height: 8),
                              Text(context.catalogTitle(o.title), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, height: 1.25)),
                              const SizedBox(height: 2),
                              Text(rupees(o.priceInr), style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.plum)),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
