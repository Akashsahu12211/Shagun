import 'package:flutter/material.dart';
import 'package:shagun/core/localization/language.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shagun/core/theme/app_colors.dart';
import 'package:shagun/core/theme/app_theme.dart';
import 'package:shagun/core/utils/format.dart';
import 'package:shagun/core/utils/meta.dart';
import 'package:shagun/core/widgets/states.dart';
import 'package:shagun/core/widgets/step_header.dart';
import 'package:shagun/core/widgets/ui.dart';
import 'package:shagun/core/widgets/gift_art.dart';
import 'package:shagun/features/events/event_models.dart';
import 'package:shagun/features/events/event_repository.dart';
import 'package:shagun/features/share/qr_card.dart';

/// Step 4: share the registry code / QR on WhatsApp.
class SharePage extends ConsumerWidget {
  const SharePage({super.key, required this.eventId});
  final int eventId;

  Future<void> _whatsapp(BuildContext context, String text) async {
    final uri = Uri.parse('https://wa.me/?text=${Uri.encodeComponent(text)}');
    var launched = false;
    try {
      launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      launched = false;
    }
    if (!launched) await Share.share(text);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final event = ref.watch(eventProvider(eventId));
    final share = ref.watch(shareInfoProvider(eventId));
    return Scaffold(
      appBar: AppBar(
        title: const ShagunLogo(size: 22),
        leading: IconButton(tooltip: context.tr('Close'), icon: const Icon(Icons.close_rounded), onPressed: () => context.go('/events/$eventId/dashboard')),
      ),
      body: event.when(
        loading: () => const SkeletonList(count: 3, height: 140),
        error: (e, _) => ErrorState(error: e, onRetry: () {
          ref.invalidate(eventProvider(eventId));
          ref.invalidate(shareInfoProvider(eventId));
        }),
        data: (e) => share.when(
          loading: () => const SkeletonList(count: 3, height: 140),
          error: (err, _) => ErrorState(error: err, onRetry: () => ref.invalidate(shareInfoProvider(eventId))),
          data: (s) => RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(eventProvider(eventId));
              ref.invalidate(shareInfoProvider(eventId));
              try {
                await Future.wait([ref.read(eventProvider(eventId).future), ref.read(shareInfoProvider(eventId).future)]);
              } catch (_) {
                // The existing error state provides a retry action.
              }
            },
            child: _content(context, e, s),
          ),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, EventModel e, ShareInfo s) {
    final shareMessage = Localizations.localeOf(context).languageCode == 'hi'
        ? '${e.title} के लिए हमारी उपहार सूची देखें 🎁\nरजिस्ट्री कोड: ${s.code}\n${s.link}'
        : s.message;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
      children: [
        const StepHeader(current: 3),
        const SizedBox(height: 22),
        Text(context.tr('Share your registry\non WhatsApp'), textAlign: TextAlign.center, style: AppTheme.display(27, height: 1.2)),
        const SizedBox(height: 8),
        Text(context.tr('Let your family and friends know about your gift wishlist.'), textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted, height: 1.4)),
        const SizedBox(height: 22),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: AppColors.whatsappSoft, borderRadius: BorderRadius.circular(22), border: Border.all(color: const Color(0xFFBFEBCB))),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GiftArt(category: 'OTHER', emoji: occasionOf(e.occasion).emoji, imageUrl: e.coverUrl, size: 58, radius: 14),
                    const SizedBox(height: 6),
                    Text(e.title, style: AppTheme.display(17)),
                    const SizedBox(height: 4),
                    Text('${formatDate(e.eventDate, hindi: Localizations.localeOf(context).languageCode == 'hi')} • ${e.city}', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                    const SizedBox(height: 10),
                    Text(context.tr('🎁 View Gift Registry'), style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                    const SizedBox(height: 8),
                    Material(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      clipBehavior: Clip.antiAlias,
                      child: Semantics(
                        button: true,
                        label: '${context.tr('Copy registry code')}: ${s.code}',
                        child: InkWell(
                          onTap: () async {
                            await Clipboard.setData(ClipboardData(text: s.code));
                            if (context.mounted) showMessage(context, context.tr('Registry code copied'));
                          },
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 48),
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            child: Row(mainAxisSize: MainAxisSize.min, children: [
                              Flexible(child: Text(s.code, overflow: TextOverflow.ellipsis, style: GoogleFonts.robotoMono(fontSize: 12.5, fontWeight: FontWeight.w700))),
                              const SizedBox(width: 6),
                              const Icon(Icons.copy_rounded, size: 16, color: AppColors.plum),
                            ]),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
                child: QrImageView(data: s.qrData, size: 112, backgroundColor: Colors.white),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        _DownloadQrButton(event: e, share: s),
        const SizedBox(height: 22),
        PrimaryButton(label: context.tr('Share on WhatsApp'), icon: Icons.send_rounded, color: AppColors.whatsappDark, onPressed: () => _whatsapp(context, shareMessage)),
        const SizedBox(height: 10),
        SecondaryButton(label: context.tr('More ways to share'), icon: Icons.ios_share_rounded, onPressed: () => Share.share(shareMessage)),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.verified_rounded, color: AppColors.success, size: 18),
            const SizedBox(width: 6),
            Flexible(child: Text(context.tr('Guests join with the code or QR — just their mobile number'), style: const TextStyle(fontSize: 12.5, color: AppColors.muted))),
          ],
        ),
        const SizedBox(height: 18),
        TextButton(onPressed: () => context.go('/events/$eventId/dashboard'), child: Text(context.tr('Go to my dashboard →'), style: TextStyle(fontWeight: FontWeight.w700))),
      ],
    );
  }
}

class _DownloadQrButton extends StatefulWidget {
  const _DownloadQrButton({required this.event, required this.share});
  final EventModel event;
  final ShareInfo share;

  @override
  State<_DownloadQrButton> createState() => _DownloadQrButtonState();
}

class _DownloadQrButtonState extends State<_DownloadQrButton> {
  bool _saving = false;

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final bytes = await renderRegistryQrCard(
        hindi: Localizations.localeOf(context).languageCode == 'hi',
        title: widget.event.title,
        details: '${formatDate(widget.event.eventDate, hindi: Localizations.localeOf(context).languageCode == 'hi')} • ${widget.event.city}',
        code: widget.share.code,
        qrData: widget.share.qrData,
      );
      final saved = await const QrCardSaver().save(bytes);
      if (mounted && saved) showMessage(context, context.tr('QR card saved'));
    } catch (_) {
      if (mounted) showMessage(context, context.tr('Could not save the QR card. Please try again.'));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerRight,
    child: TextButton.icon(
      onPressed: _saving ? null : _save,
      icon: const Icon(Icons.download_rounded),
      label: Text(_saving ? context.tr('Preparing QR card…') : context.tr('Download QR card')),
    ),
  );
}
