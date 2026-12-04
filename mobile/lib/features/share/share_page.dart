import 'package:flutter/material.dart';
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
        leading: IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => context.go('/events/$eventId/dashboard')),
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
          data: (s) => _content(context, e, s),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, EventModel e, ShareInfo s) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
      children: [
        const StepHeader(current: 3),
        const SizedBox(height: 22),
        Text('Share your registry\non WhatsApp', textAlign: TextAlign.center, style: AppTheme.display(27, height: 1.2)),
        const SizedBox(height: 8),
        const Text('Let your family and friends know about your gift wishlist.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted, height: 1.4)),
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
                    Text('${formatDate(e.eventDate)} • ${e.city}', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                    const SizedBox(height: 10),
                    const Text('🎁 View Gift Registry', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: () async {
                        await Clipboard.setData(ClipboardData(text: s.code));
                        if (context.mounted) showMessage(context, 'Registry code copied');
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Flexible(child: Text(s.code, overflow: TextOverflow.ellipsis, style: GoogleFonts.robotoMono(fontSize: 12.5, fontWeight: FontWeight.w700))),
                          const SizedBox(width: 6),
                          const Icon(Icons.copy_rounded, size: 14, color: AppColors.muted),
                        ]),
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
        const SizedBox(height: 22),
        PrimaryButton(label: 'Share on WhatsApp', icon: Icons.send_rounded, color: AppColors.whatsappDark, onPressed: () => _whatsapp(context, s.message)),
        const SizedBox(height: 10),
        SecondaryButton(label: 'More ways to share', icon: Icons.ios_share_rounded, onPressed: () => Share.share(s.message)),
        const SizedBox(height: 14),
        const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.verified_rounded, color: AppColors.success, size: 18),
            SizedBox(width: 6),
            Flexible(child: Text('Guests join with the code or QR — just their mobile number', style: TextStyle(fontSize: 12.5, color: AppColors.muted))),
          ],
        ),
        const SizedBox(height: 18),
        TextButton(onPressed: () => context.go('/events/$eventId/dashboard'), child: const Text('Go to my dashboard →', style: TextStyle(fontWeight: FontWeight.w700))),
      ],
    );
  }
}
