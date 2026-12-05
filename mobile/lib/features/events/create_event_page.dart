import 'package:flutter/material.dart';
import 'package:shagun/core/localization/language.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shagun/core/network/api_client.dart';
import 'package:shagun/core/network/providers.dart';
import 'package:shagun/core/theme/app_colors.dart';
import 'package:shagun/core/theme/app_theme.dart';
import 'package:shagun/core/utils/format.dart';
import 'package:shagun/core/utils/meta.dart';
import 'package:shagun/core/widgets/step_header.dart';
import 'package:shagun/core/widgets/ui.dart';
import 'package:shagun/features/events/event_models.dart';
import 'package:shagun/features/events/event_repository.dart';
import 'package:shagun/core/widgets/gift_art.dart';
import 'package:shagun/features/photos/photo_upload.dart';

/// Step 1-2 of the registry flow (occasion + details). With [eventId] it edits an existing event.
class CreateEventPage extends ConsumerStatefulWidget {
  const CreateEventPage({super.key, this.initialOccasion, this.eventId});
  final String? initialOccasion;
  final int? eventId;

  @override
  ConsumerState<CreateEventPage> createState() => _CreateEventPageState();
}

class _CreateEventPageState extends ConsumerState<CreateEventPage> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _city = TextEditingController();
  final _message = TextEditingController();
  String _occasion = 'WEDDING';
  String _visibility = 'ANYONE_WITH_LINK';
  DateTime? _date;
  bool _saving = false;
  bool _loadingExisting = false;
  String? _dateError;
  String? _coverUrl;
  bool _uploading = false;

  Future<void> _chooseCover() async {
    setState(() => _uploading = true);
    try {
      final url = await chooseAndUploadPhoto(ref.read(apiClientProvider));
      if (mounted && url != null) setState(() => _coverUrl = url);
    } catch (error) {
      if (mounted) showMessage(context, error is FormatException ? error.message : ApiFailure.from(error).message, error: true);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  bool get _editing => widget.eventId != null;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialOccasion;
    if (initial != null && occasions.any((o) => o.key == initial)) _occasion = initial;
    if (_editing) _loadExisting();
  }

  @override
  void dispose() {
    _title.dispose();
    _city.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _loadExisting() async {
    setState(() => _loadingExisting = true);
    try {
      final e = await ref.read(eventRepositoryProvider).get(widget.eventId!);
      _title.text = e.title;
      _city.text = e.city;
      _message.text = e.message ?? '';
      _occasion = e.occasion;
      _visibility = e.visibility;
      _date = e.eventDate;
      _coverUrl = e.coverUrl;
    } catch (e) {
      if (mounted) showMessage(context, ApiFailure.from(e).message, error: true);
    } finally {
      if (mounted) setState(() => _loadingExisting = false);
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? now.add(const Duration(days: 30)),
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365 * 5)),
    );
    if (picked != null) {
      setState(() {
        _date = picked;
        _dateError = null;
      });
    }
  }

  Future<void> _changePrivacy() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.tr('Who can view your registry?'), style: AppTheme.display(19)),
              const SizedBox(height: 12),
              _privacyOption(ctx, 'ANYONE_WITH_LINK', Icons.link_rounded, context.tr('Anyone with the code'), context.tr('Guests who have your registry code can view it')),
              _privacyOption(ctx, 'PRIVATE', Icons.lock_outline_rounded, context.tr('Only me'), context.tr('Keep it hidden while you are still setting up')),
            ],
          ),
        ),
      ),
    );
    if (choice != null) setState(() => _visibility = choice);
  }

  Widget _privacyOption(BuildContext ctx, String key, IconData icon, String title, String subtitle) {
    final selected = _visibility == key;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: AppColors.plum),
      title: Text(ctx.tr(title), style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(ctx.tr(subtitle), style: const TextStyle(fontSize: 12)),
      trailing: Icon(selected ? Icons.check_circle_rounded : Icons.circle_outlined, color: selected ? AppColors.plum : AppColors.border),
      onTap: () => Navigator.pop(ctx, key),
    );
  }

  Future<void> _submit() async {
    final valid = _form.currentState!.validate();
    if (_date == null) setState(() => _dateError = context.tr('Pick the event date'));
    if (!valid || _date == null) return;
    setState(() => _saving = true);
    final draft = EventDraft(
      occasion: _occasion,
      title: _title.text.trim(),
      eventDate: _date!,
      city: _city.text.trim(),
      message: _message.text.trim().isEmpty ? null : _message.text.trim(),
      visibility: _visibility,
      coverUrl: _coverUrl,
    );
    try {
      final repo = ref.read(eventRepositoryProvider);
      if (_editing) {
        await repo.update(widget.eventId!, draft);
        ref.invalidate(eventProvider(widget.eventId!));
        ref.invalidate(myEventsProvider);
        if (mounted) context.pop();
      } else {
        final event = await repo.create(draft);
        ref.invalidate(myEventsProvider);
        if (mounted) context.pushReplacement('/events/${event.id}/builder');
      }
    } catch (e) {
      if (mounted) showMessage(context, ApiFailure.from(e).message, error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final visibilityLabel = _visibility == 'PRIVATE' ? context.tr('Only me') : context.tr('Anyone with the code can view');
    return Scaffold(
      appBar: AppBar(title: Text(_editing ? context.tr('Edit details') : context.tr('Create registry'))),
      body: _loadingExisting
          ? const Center(child: CircularProgressIndicator(color: AppColors.plum))
          : SafeArea(
              child: Form(
                key: _form,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                  children: [
                    if (!_editing) ...[const StepHeader(current: 0), const SizedBox(height: 22)],
                    Text(context.tr("What's the occasion?"), style: AppTheme.display(23)),
                    const SizedBox(height: 4),
                    Text(context.tr('Choose the event type'), style: TextStyle(color: AppColors.muted)),
                    const SizedBox(height: 14),
                    AdaptiveTiles(
                      minTileWidth: MediaQuery.textScalerOf(context).scale(14) / 14 > 1.4 ? 115 : 84,
                      spacing: 10,
                      children: [
                        for (final o in occasions)
                          Semantics(
                            button: true,
                            selected: _occasion == o.key,
                            child: GestureDetector(
                              onTap: () => setState(() => _occasion = o.key),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                                decoration: BoxDecoration(
                                  color: _occasion == o.key ? AppColors.plumSoft : Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: _occasion == o.key ? AppColors.plum : AppColors.border, width: _occasion == o.key ? 2 : 1),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(o.emoji, textScaler: TextScaler.noScaling, style: const TextStyle(fontSize: 30)),
                                    const SizedBox(height: 6),
                                    Text(context.tr(o.label), textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    _label('Event Name *'),
                    TextFormField(
                      controller: _title,
                      textCapitalization: TextCapitalization.words,
                      maxLength: 150,
                      decoration: InputDecoration(hintText: context.tr('Give your event a name'), counterText: ''),
                      validator: (v) => (v == null || v.trim().isEmpty) ? context.tr('Event name is required') : null,
                    ),
                    const SizedBox(height: 14),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _label('Event Date *'),
                              InkWell(
                                borderRadius: BorderRadius.circular(14),
                                onTap: _pickDate,
                                child: Container(
                                  height: 52,
                                  padding: const EdgeInsets.symmetric(horizontal: 14),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: _dateError == null ? AppColors.border : AppColors.danger),
                                  ),
                                  child: Row(children: [
                                    const Icon(Icons.calendar_today_outlined, size: 18, color: AppColors.muted),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        _date == null ? context.tr('Select date') : formatDate(_date!, hindi: Localizations.localeOf(context).languageCode == 'hi'),
                                        style: GoogleFonts.poppins(fontSize: 14, color: _date == null ? AppColors.muted : AppColors.ink),
                                      ),
                                    ),
                                  ]),
                                ),
                              ),
                              if (_dateError != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 6, left: 4),
                                  child: Text(_dateError!, style: const TextStyle(color: AppColors.danger, fontSize: 12)),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _label('City *'),
                              TextFormField(
                                controller: _city,
                                textCapitalization: TextCapitalization.words,
                                maxLength: 80,
                                decoration: InputDecoration(
                                  hintText: context.tr('New Delhi'),
                                  counterText: '',
                                  prefixIcon: const Icon(Icons.location_on_outlined, size: 18, color: AppColors.muted),
                                ),
                                validator: (v) => (v == null || v.trim().isEmpty) ? context.tr('City is required') : null,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _label('Message for guests (optional)'),
                    TextFormField(
                      controller: _message,
                      maxLength: 200,
                      decoration: InputDecoration(hintText: context.tr('Your presence is the greatest gift!'), counterText: ''),
                    ),
                    const SizedBox(height: 14),
                    Row(children: [
                      GiftArt(category: 'OTHER', emoji: occasionOf(_occasion).emoji, imageUrl: _coverUrl, size: 60),
                      const SizedBox(width: 12),
                      Expanded(child: TextButton.icon(
                        onPressed: _uploading ? null : _chooseCover,
                        icon: const Icon(Icons.add_a_photo_outlined),
                        label: Text(_uploading ? context.tr('Uploading...') : context.tr('Choose cover photo')),
                      )),
                      if (_coverUrl != null) IconButton(tooltip: context.tr('Remove cover photo'), onPressed: _uploading ? null : () => setState(() => _coverUrl = null), icon: const Icon(Icons.close)),
                    ]),
                    const SizedBox(height: 14),
                    AppCard(
                      onTap: _changePrivacy,
                      child: Row(
                        children: [
                          const Icon(Icons.lock_outline_rounded, color: AppColors.plum),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(context.tr('Privacy Settings'), style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                                Text(visibilityLabel, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                              ],
                            ),
                          ),
                          Text(context.tr('Change'), style: TextStyle(color: AppColors.plum, fontWeight: FontWeight.w600, fontSize: 12.5)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    PrimaryButton(label: _editing ? context.tr('Save changes') : context.tr('Next: Build Your Registry →'), loading: _saving || _uploading, onPressed: _uploading ? null : _submit),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6, left: 2),
        child: Text(context.tr(text), style: GoogleFonts.poppins(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.muted)),
      );
}
