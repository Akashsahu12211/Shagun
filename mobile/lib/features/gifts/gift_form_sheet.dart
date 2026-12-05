import 'package:flutter/material.dart';
import 'package:shagun/core/localization/language.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shagun/core/network/api_client.dart';
import 'package:shagun/core/network/providers.dart';
import 'package:shagun/core/theme/app_colors.dart';
import 'package:shagun/core/theme/app_theme.dart';
import 'package:shagun/core/utils/meta.dart';
import 'package:shagun/core/widgets/ui.dart';
import 'package:shagun/features/gifts/gift_models.dart';
import 'package:shagun/features/gifts/gift_repository.dart';
import 'package:shagun/core/widgets/gift_art.dart';
import 'package:shagun/features/photos/photo_upload.dart';

/// Bottom sheet to add a custom item (optionally from a product link) or edit an existing one.
/// Pops `true` after a successful save.
class GiftFormSheet extends ConsumerStatefulWidget {
  const GiftFormSheet({super.key, required this.eventId, this.existing, this.prefill});
  final int eventId;
  final Gift? existing;
  final LinkPreview? prefill;

  @override
  ConsumerState<GiftFormSheet> createState() => _GiftFormSheetState();
}

class _GiftFormSheetState extends ConsumerState<GiftFormSheet> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _price = TextEditingController();
  final _url = TextEditingController();
  final _store = TextEditingController();
  final _note = TextEditingController();
  String _category = 'HOME';
  String _priority = 'MEDIUM';
  int _quantity = 1;
  bool _group = true;
  String? _imageUrl;
  bool _saving = false;
  bool _fetching = false;
  bool _uploading = false;

  Future<void> _choosePhoto() async {
    setState(() => _uploading = true);
    try {
      final url = await chooseAndUploadPhoto(ref.read(apiClientProvider));
      if (mounted && url != null) setState(() => _imageUrl = url);
    } catch (error) {
      if (mounted) showMessage(context, error is FormatException ? error.message : ApiFailure.from(error).message, error: true);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  @override
  void initState() {
    super.initState();
    final g = widget.existing;
    final p = widget.prefill;
    if (g != null) {
      _title.text = g.title;
      _price.text = g.priceInr.toString();
      _url.text = g.productUrl ?? '';
      _store.text = g.storeName ?? '';
      _note.text = g.hostNote ?? '';
      _category = g.category;
      _priority = g.priority;
      _quantity = g.quantity;
      _group = g.allowContributions;
      _imageUrl = g.imageUrl;
    } else if (p != null) {
      _applyPreview(p);
    }
  }

  @override
  void dispose() {
    for (final c in [_title, _price, _url, _store, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  void _applyPreview(LinkPreview p) {
    _title.text = p.title;
    _url.text = p.url;
    _store.text = p.storeName ?? '';
    _imageUrl = p.imageUrl;
    if (p.priceInr != null) {
      _price.text = p.priceInr.toString();
      _priority = defaultPriorityFor(p.priceInr!);
    }
  }

  Future<void> _fetch() async {
    final url = _url.text.trim();
    if (!url.startsWith('http')) {
      showMessage(context, context.tr('Paste a full product link starting with https://'), error: true);
      return;
    }
    setState(() => _fetching = true);
    try {
      final preview = await ref.read(giftRepositoryProvider).linkPreview(url);
      if (mounted) setState(() => _applyPreview(preview));
    } catch (e) {
      if (mounted) showMessage(context, ApiFailure.from(e).message, error: true);
    } finally {
      if (mounted) setState(() => _fetching = false);
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    final draft = GiftDraft(
      title: _title.text.trim(),
      category: _category,
      priority: _priority,
      priceInr: int.parse(_price.text.trim()),
      quantity: _quantity,
      storeName: _store.text.trim().isEmpty ? null : _store.text.trim(),
      productUrl: _url.text.trim().isEmpty ? null : _url.text.trim(),
      imageUrl: _imageUrl,
      emoji: widget.existing?.emoji ?? categoryOf(_category).emoji,
      hostNote: _note.text.trim().isEmpty ? null : _note.text.trim(),
      allowContributions: _quantity == 1 && _group,
    );
    try {
      final repo = ref.read(giftRepositoryProvider);
      if (widget.existing == null) {
        await repo.addAll(widget.eventId, [draft]);
      } else {
        await repo.update(widget.eventId, widget.existing!.id, draft);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) showMessage(context, ApiFailure.from(e).message, error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.existing != null;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Form(
        key: _form,
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          children: [
            Text(editing ? context.tr('Edit gift') : context.tr('Add your own item'), style: AppTheme.display(21)),
            const SizedBox(height: 14),
            Row(children: [
              GiftArt(category: _category, imageUrl: _imageUrl, size: 60),
              const SizedBox(width: 12),
              Expanded(child: TextButton.icon(
                onPressed: _uploading ? null : _choosePhoto,
                icon: const Icon(Icons.add_a_photo_outlined),
                label: Text(_uploading ? context.tr('Uploading...') : context.tr('Choose a photo')),
              )),
              if (_imageUrl != null) IconButton(tooltip: context.tr('Remove photo'), onPressed: _uploading ? null : () => setState(() => _imageUrl = null), icon: const Icon(Icons.close)),
            ]),
            const SizedBox(height: 14),
            if (!editing) ...[
              _label('Product link (optional)'),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _url,
                      keyboardType: TextInputType.url,
                      decoration: InputDecoration(hintText: context.tr('Paste Amazon / Flipkart link')),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    height: 52,
                    child: FilledButton(
                      onPressed: _fetching ? null : _fetch,
                      style: FilledButton.styleFrom(backgroundColor: AppColors.plum, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                      child: _fetching
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : Text(context.tr('Fetch')),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
            ],
            _label('Gift name *'),
            TextFormField(
              controller: _title,
              maxLength: 150,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(hintText: context.tr('e.g. Refrigerator'), counterText: ''),
              validator: (v) => (v == null || v.trim().isEmpty) ? context.tr('Gift name is required') : null,
            ),
            const SizedBox(height: 14),
            _label('Approx. price (₹) *'),
            TextFormField(
              controller: _price,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(hintText: '35000', prefixText: '₹ '),
              validator: (v) {
                final n = int.tryParse((v ?? '').trim());
                if (n == null || n < 1) return context.tr('Enter a valid price');
                if (n > 10000000) return context.tr('Price is too high');
                return null;
              },
            ),
            const SizedBox(height: 14),
            _label('Category'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in categories)
                  ChoiceChip(
                    label: Text('${c.emoji} ${context.tr(c.label)}'),
                    selected: _category == c.key,
                    selectedColor: AppColors.plumSoft,
                    onSelected: (_) => setState(() => _category = c.key),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            _label('How much do you want it?'),
            Wrap(
              spacing: 8,
              children: [
                for (final p in priorities)
                  ChoiceChip(
                    label: Text('${p.emoji} ${context.tr(p.label)}'),
                    selected: _priority == p.key,
                    selectedColor: AppColors.plumSoft,
                    onSelected: (_) => setState(() => _priority = p.key),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(child: _label('Quantity needed')),
                IconButton(tooltip: context.tr('Decrease quantity'), onPressed: _quantity > 1 ? () => setState(() => _quantity--) : null, icon: const Icon(Icons.remove_circle_outline)),
                Text('$_quantity', style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w700)),
                IconButton(tooltip: context.tr('Increase quantity'), onPressed: _quantity < 20 ? () => setState(() => _quantity++) : null, icon: const Icon(Icons.add_circle_outline)),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(context.tr('Allow group gifting'), style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
              subtitle: Text(
                _quantity > 1 ? context.tr('Only available when you need 1 piece') : context.tr('Guests can pledge an amount together'),
                style: const TextStyle(fontSize: 12),
              ),
              value: _quantity == 1 && _group,
              onChanged: _quantity == 1 ? (v) => setState(() => _group = v) : null,
            ),
            const SizedBox(height: 6),
            _label('Store (optional)'),
            TextFormField(controller: _store, maxLength: 60, decoration: const InputDecoration(hintText: 'Amazon', counterText: '')),
            const SizedBox(height: 14),
            _label('Note for guests (optional)'),
            TextFormField(controller: _note, maxLength: 300, maxLines: 2, decoration: InputDecoration(hintText: context.tr('A fridge for our new home ❤️'), counterText: '')),
            const SizedBox(height: 16),
            PrimaryButton(label: editing ? context.tr('Save changes') : context.tr('Add to registry'), loading: _saving || _uploading, onPressed: _uploading ? null : _save),
          ],
        ),
      ),
    );
  }

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 6, left: 2),
        child: Text(context.tr(t), style: GoogleFonts.poppins(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.muted)),
      );
}

Future<bool> showGiftForm(BuildContext context, {required int eventId, Gift? existing, LinkPreview? prefill}) async {
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.cream,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
    builder: (_) => GiftFormSheet(eventId: eventId, existing: existing, prefill: prefill),
  );
  return saved ?? false;
}
