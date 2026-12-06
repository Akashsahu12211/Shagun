import 'package:flutter/material.dart';
import 'package:shagun/core/localization/language.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shagun/core/network/api_client.dart';
import 'package:shagun/core/theme/app_colors.dart';
import 'package:shagun/core/theme/app_theme.dart';
import 'package:shagun/core/utils/format.dart';
import 'package:shagun/core/widgets/gift_art.dart';
import 'package:shagun/core/widgets/states.dart';
import 'package:shagun/core/widgets/ui.dart';
import 'package:shagun/features/gifts/gift_models.dart';
import 'package:shagun/features/registry/registry_repository.dart';

/// Group gifting: pledge an amount towards a big gift. No online payment is involved.
class ContributePage extends ConsumerStatefulWidget {
  const ContributePage({super.key, required this.code, required this.giftId});
  final String code;
  final int giftId;

  @override
  ConsumerState<ContributePage> createState() => _ContributePageState();
}

class _ContributePageState extends ConsumerState<ContributePage> {
  static const _quick = [1000, 2000, 5000, 10000];
  final _custom = TextEditingController();
  final _message = TextEditingController();
  int? _amount;
  bool _loading = false;

  GiftKey get _key => (code: widget.code, id: widget.giftId);

  @override
  void dispose() {
    _custom.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _confirm(Gift g) async {
    final amount = _amount;
    if (amount == null || amount <= 0) {
      showMessage(context, context.tr('Choose or enter an amount'), error: true);
      return;
    }
    setState(() => _loading = true);
    try {
      final text = _message.text.trim();
      await ref.read(registryRepositoryProvider).contribute(g.id, amount, text.isEmpty ? null : text);
      ref.invalidate(giftDetailProvider(_key));
      ref.invalidate(registryProvider(widget.code));
      ref.invalidate(myGiftsProvider);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: Colors.white,
          title: Text(context.tr('Pledge noted 🎉'), style: AppTheme.display(20)),
          content: Text(Localizations.localeOf(context).languageCode == 'hi'
              ? 'आपने ${context.catalogTitle(g.title)} के लिए ${rupees(amount)} का योगदान देने का वादा किया है। कृपया आयोजन के दिन यह राशि सीधे मेज़बान को दें।'
              : 'You pledged ${rupees(amount)} for ${g.title}. Please hand it over to the host directly on the day.'),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(context.tr('Done'), style: TextStyle(fontWeight: FontWeight.w700)))],
        ),
      );
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) showMessage(context, ApiFailure.from(e).message, error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final gift = ref.watch(giftDetailProvider(_key));
    return Scaffold(
      appBar: AppBar(title: const ShagunLogo(size: 22)),
      body: gift.when(
        loading: () => const SkeletonList(count: 3, height: 120),
        error: (e, _) => ErrorState(error: e, onRetry: () => ref.invalidate(giftDetailProvider(_key))),
        data: (g) => RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(giftDetailProvider(_key));
            try {
              await ref.read(giftDetailProvider(_key).future);
            } catch (_) {
              // The error state offers a retry if the refresh fails.
            }
          },
          child: _content(g),
        ),
      ),
    );
  }

  Widget _content(Gift g) {
    final remaining = g.remainingInr;
    final largeText = MediaQuery.textScalerOf(context).scale(14) / 14 > 1.4;
    if (!g.allowContributions || g.status == 'RESERVED') {
      return EmptyState(emoji: '🙈', title: context.tr("Can't contribute"), subtitle: context.tr('Group gifting is not available for this gift.'));
    }
    if (remaining <= 0) {
      return EmptyState(emoji: '🎉', title: context.tr('Fully funded'), subtitle: context.tr('This gift has already been funded by other guests.'));
    }
    final quick = _quick.where((a) => a <= remaining).toList();
    return SafeArea(
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          Row(
            children: [
              GiftArt(category: g.category, emoji: g.emoji, imageUrl: g.imageUrl, size: 78, radius: 18),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(context.catalogTitle(g.title), style: AppTheme.display(20)),
                  const SizedBox(height: 2),
                  Text(rupees(g.priceInr), style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 18, color: AppColors.plum)),
                ]),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Center(child: Text(context.tr("Let's contribute together!"), style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15))),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(value: g.fundedPercent / 100, minHeight: 12, backgroundColor: AppColors.plumSoft, color: AppColors.plum),
          ),
          const SizedBox(height: 8),
          Wrap(spacing: 12, runSpacing: 4, alignment: WrapAlignment.spaceBetween, children: [
            Text('${rupees(g.pledgedInr)} / ${rupees(g.priceInr)}', style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
            Text('${g.fundedPercent}%', style: const TextStyle(fontWeight: FontWeight.w700)),
          ]),
          const SizedBox(height: 22),
          Text(context.tr('Choose Contribution Amount'), style: AppTheme.display(17)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final a in quick)
                ChoiceChip(
                  label: Text(rupees(a), style: const TextStyle(fontWeight: FontWeight.w700)),
                  selected: _amount == a && _custom.text.isEmpty,
                  selectedColor: AppColors.plumSoft,
                  onSelected: (_) => setState(() {
                    _custom.clear();
                    _amount = a;
                  }),
                ),
              ChoiceChip(
                label: Text('${context.tr('Remaining')} ${rupees(remaining)}', style: const TextStyle(fontWeight: FontWeight.w700)),
                selected: _amount == remaining && _custom.text.isEmpty,
                selectedColor: AppColors.plumSoft,
                onSelected: (_) => setState(() {
                  _custom.clear();
                  _amount = remaining;
                }),
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _custom,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(8)],
            onChanged: (v) => setState(() => _amount = int.tryParse(v)),
            decoration: InputDecoration(hintText: '${context.tr('Other amount (max')} ${rupees(remaining)})', prefixText: '₹ '),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _message,
            maxLength: 300,
            maxLines: 2,
            decoration: InputDecoration(hintText: context.tr('Message for the host (optional)')),
          ),
          const SizedBox(height: 6),
          PrimaryButton(
            label: _amount == null ? context.tr('Confirm pledge') : '${context.tr('Confirm pledge of')} ${rupees(_amount!)}',
            height: largeText ? 120 : 52,
            wrap: largeText,
            loading: _loading,
            onPressed: () => _confirm(g),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.handshake_outlined, size: 18, color: AppColors.success),
              const SizedBox(width: 6),
              Flexible(child: Text(context.tr('No online payment — hand your contribution to the host directly'), style: const TextStyle(color: AppColors.muted, fontSize: 12))),
            ],
          ),
        ],
      ),
    );
  }
}
