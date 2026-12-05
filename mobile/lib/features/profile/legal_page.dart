import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shagun/core/theme/app_colors.dart';
import 'package:shagun/core/widgets/ui.dart';

enum LegalDocument { privacy, terms, deletion }

class LegalPage extends StatelessWidget {
  const LegalPage({super.key, required this.document});
  final LegalDocument document;

  @override
  Widget build(BuildContext context) {
    final (title, paragraphs) = switch (document) {
      LegalDocument.privacy => ('Privacy policy', const [
        'Shagun uses your mobile number and name to create your account and connect you with registries.',
        'We store registry details, gifts, reservations, pledges, messages and photos you choose to add. Hosts can see the name, mobile number and message associated with an active commitment to their registry.',
        'Photo links can be opened by anyone who has the link and may be cached. Do not upload sensitive photos. External product links, sharing apps and their providers have their own privacy practices.',
        'The app can use your camera to scan a registry QR code and opens the system photo picker when you choose an image.',
        'Shagun records pledges but does not process payments. We also use technical and session information to operate and protect the service.',
        'You can request account deletion from Profile. Some older records cannot be safely identified automatically; contact us for help. Backups, logs and copies cached by others can remain separately from the app database. Contact us for details of the retention practices of the deployed service.',
      ]),
      LegalDocument.terms => ('Terms of use', const [
        'Shagun helps hosts share gift wishlists and guests record reservations or pledges. A pledge is an arrangement between people; Shagun does not transfer money.',
        'Only share content and photos you have permission to use. Share registry codes and photo links with care. Product listings and external websites are provided by their respective owners.',
        'A host can close a registry. Availability, purchases, delivery and fulfillment depend on the people and services involved. Contact us if you need help with your account.',
      ]),
      LegalDocument.deletion => ('Account deletion', const [
        'In Profile, choose Delete my account and confirm your choice. Your sessions are revoked, your registries are closed, and account details and identifiable messages are removed.',
        'Existing gift commitments are retained without your name or phone number so other people’s registries remain consistent. Uploaded photo links are disabled and the stored photos are queued for removal. Cached copies held by other services cannot be recalled.',
        'If old records cannot be safely identified automatically, the app will ask you to contact us rather than report a false success. You may also email us from outside the app to request help with deletion. We will need to verify account ownership.',
        'Backups, operational logs and freely written text may require separate handling. Ask us about the deployed service’s retention and deletion process.',
      ]),
    };
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        for (final paragraph in paragraphs) ...[
          Text(paragraph, style: const TextStyle(height: 1.5)),
          const SizedBox(height: 16),
        ],
        const Text('Contact Shagun', style: TextStyle(fontWeight: FontWeight.w700)),
        TextButton.icon(
          onPressed: () async {
            final uri = Uri(scheme: 'mailto', path: 'akashsahu4252@gmail.com', queryParameters: {'subject': 'Shagun support'});
            try {
              if (await launchUrl(uri)) return;
            } catch (_) {}
            if (context.mounted) showMessage(context, 'Email us at akashsahu4252@gmail.com');
          },
          icon: const Icon(Icons.mail_outline, color: AppColors.plum),
          label: const Text('akashsahu4252@gmail.com'),
        ),
      ]),
    );
  }
}
