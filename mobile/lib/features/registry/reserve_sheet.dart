import 'package:flutter/material.dart';
import 'package:shagun/core/localization/language.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shagun/core/network/api_client.dart';
import 'package:shagun/core/theme/app_colors.dart';
import 'package:shagun/core/theme/app_theme.dart';
import 'package:shagun/core/utils/format.dart';
import 'package:shagun/core/widgets/gift_art.dart';
import 'package:shagun/core/widgets/ui.dart';
import 'package:shagun/features/gifts/gift_models.dart';
import 'package:shagun/features/registry/registry_repository.dart';

/// Bottom sheet to reserve a gift with an optional message for the host. Returns true when reserved.
Future<bool> showReserveSheet(BuildContext context, {required Gift gift}) async {
  final done = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.cream,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
    builder: (_) => _ReserveSheet(gift: gift),
  );
  return done ?? false;
}

class _ReserveSheet extends ConsumerStatefulWidget {
  const _ReserveSheet({required this.gift});
  final Gift gift;

  @override
  ConsumerState<_ReserveSheet> createState() => _ReserveSheetState();
}

class _ReserveSheetState extends ConsumerState<_ReserveSheet> {
  final _message = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _reserve() async {
    setState(() => _loading = true);
    try {
      final text = _message.text.trim();
      await ref.read(registryRepositoryProvider).reserve(widget.gift.id, text.isEmpty ? null : text);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) showMessage(context, ApiFailure.from(e).message, error: true);
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final g = widget.gift;
    final largeText = MediaQuery.textScalerOf(context).scale(14) / 14 > 1.4;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.tr('Reserve this gift'), style: AppTheme.display(22)),
            const SizedBox(height: 14),
            Row(
              children: [
                GiftArt(category: g.category, emoji: g.emoji, imageUrl: g.imageUrl, size: 56, radius: 14),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(context.catalogTitle(g.title), style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text(rupees(g.priceInr), style: const TextStyle(color: AppColors.plum, fontWeight: FontWeight.w700)),
                  ]),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _message,
              maxLength: 300,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(hintText: context.tr("Write a message for the host (optional)\ne.g. I'll bring this on the wedding day 🎁")),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: AppColors.plumSoft, borderRadius: BorderRadius.circular(12)),
              child: Text(
                context.tr('No online payment. You will bring the gift yourself — Shagun only makes sure nobody else picks the same one. The host will see your name, mobile number and message.'),
                style: TextStyle(fontSize: 12, height: 1.45),
              ),
            ),
            const SizedBox(height: 16),
            PrimaryButton(label: context.tr('Confirm reservation'), loading: _loading, onPressed: _reserve,
                height: largeText ? 120 : 52, wrap: largeText),
          ],
        ),
      ),
    );
  }
}
