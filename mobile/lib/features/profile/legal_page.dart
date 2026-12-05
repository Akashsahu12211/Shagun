import 'package:flutter/material.dart';
import 'package:shagun/core/localization/language.dart';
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
    final hindi = Localizations.localeOf(context).languageCode == 'hi';
    final translated = hindi ? _hindiDocuments[document]! : paragraphs;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr(title))),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        for (final paragraph in translated) ...[
          Text(paragraph, style: const TextStyle(height: 1.5)),
          const SizedBox(height: 16),
        ],
        Text(context.tr('Contact Shagun'), style: TextStyle(fontWeight: FontWeight.w700)),
        TextButton.icon(
          onPressed: () async {
            final uri = Uri(scheme: 'mailto', path: 'akashsahu4252@gmail.com', queryParameters: {'subject': 'Shagun support'});
            try {
              if (await launchUrl(uri)) return;
            } catch (_) {}
            if (context.mounted) showMessage(context, context.tr('Email us at akashsahu4252@gmail.com'));
          },
          icon: const Icon(Icons.mail_outline, color: AppColors.plum),
          label: const Text('akashsahu4252@gmail.com'),
        ),
      ]),
    );
  }
}

const Map<LegalDocument, List<String>> _hindiDocuments = {
  LegalDocument.privacy: [
    'Shagun आपका खाता बनाने और आपको रजिस्ट्रियों से जोड़ने के लिए आपका मोबाइल नंबर और नाम उपयोग करता है।',
    'हम रजिस्ट्री का विवरण, उपहार, आरक्षण, योगदान के वादे, संदेश और आपके द्वारा चुनी गई तस्वीरें सहेजते हैं। मेज़बान अपनी रजिस्ट्री में सक्रिय चुनाव से जुड़ा नाम, मोबाइल नंबर और संदेश देख सकते हैं।',
    'जिसके पास तस्वीर का लिंक है वह उसे खोल सकता है और उसकी प्रति कैश में रह सकती है। संवेदनशील तस्वीरें अपलोड न करें। बाहरी उत्पाद लिंक, शेयर करने वाले ऐप और उनके प्रदाताओं की अपनी गोपनीयता नीतियाँ हैं।',
    'रजिस्ट्री का QR कोड स्कैन करने के लिए ऐप कैमरा उपयोग कर सकता है और तस्वीर चुनने पर फ़ोन का फोटो पिकर खोलता है।',
    'Shagun योगदान के वादे दर्ज करता है, लेकिन भुगतान नहीं करता। सेवा चलाने और सुरक्षित रखने के लिए हम तकनीकी और सत्र से जुड़ी जानकारी भी उपयोग करते हैं।',
    'आप Profile से खाता हटाने का अनुरोध कर सकते हैं। कुछ पुराने रिकॉर्ड को अपने आप सुरक्षित तरीके से पहचानना संभव नहीं है; मदद के लिए हमसे संपर्क करें। बैकअप, लॉग और दूसरों की कैश की हुई प्रतियाँ ऐप के डेटाबेस से अलग रह सकती हैं। संचालित सेवा की डेटा रखने की प्रक्रिया की जानकारी के लिए संपर्क करें।',
  ],
  LegalDocument.terms: [
    'Shagun मेज़बानों को उपहार सूची साझा करने और मेहमानों को आरक्षण या योगदान के वादे दर्ज करने में मदद करता है। योगदान का वादा लोगों के बीच का समझौता है; Shagun पैसे स्थानांतरित नहीं करता।',
    'केवल वही सामग्री और तस्वीरें साझा करें जिनका उपयोग करने की आपको अनुमति है। रजिस्ट्री कोड और तस्वीरों के लिंक सावधानी से साझा करें। उत्पाद सूची और बाहरी वेबसाइट उनके संबंधित मालिकों द्वारा उपलब्ध कराई जाती हैं।',
    'मेज़बान रजिस्ट्री बंद कर सकता है। उपलब्धता, खरीदारी, डिलीवरी और पूर्ति संबंधित लोगों और सेवाओं पर निर्भर करती है। खाते में मदद के लिए हमसे संपर्क करें।',
  ],
  LegalDocument.deletion: [
    'Profile में मेरा खाता हटाएँ चुनें और पुष्टि करें। आपके सत्र समाप्त कर दिए जाएँगे, रजिस्ट्रियाँ बंद होंगी और खाते की जानकारी तथा पहचान वाले संदेश हटाए जाएँगे।',
    'दूसरे लोगों की रजिस्ट्रियों को सही बनाए रखने के लिए मौजूदा उपहार वादे आपके नाम या फ़ोन नंबर के बिना रखे जाते हैं। अपलोड की गई तस्वीरों के लिंक बंद कर दिए जाते हैं और फ़ाइलें हटाने की कतार में रखी जाती हैं। दूसरी सेवाओं के पास कैश की गई प्रतियाँ वापस नहीं ली जा सकतीं।',
    'यदि पुराने रिकॉर्ड को सुरक्षित तरीके से अपने आप पहचानना संभव नहीं है, तो ऐप गलत सफलता दिखाने के बजाय आपको हमसे संपर्क करने को कहेगा। आप ऐप के बाहर से ईमेल करके भी खाता हटाने में मदद माँग सकते हैं। हमें खाते के स्वामित्व की पुष्टि करनी होगी।',
    'बैकअप, संचालन लॉग और लोगों द्वारा स्वतंत्र रूप से लिखा गया पाठ अलग से संभालना पड़ सकता है। संचालित सेवा की डेटा रखने और हटाने की प्रक्रिया के बारे में हमसे पूछें।',
  ],
};
