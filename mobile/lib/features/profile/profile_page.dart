import 'package:flutter/material.dart';
import 'package:shagun/core/localization/language.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shagun/core/network/api_client.dart';
import 'package:shagun/core/theme/app_colors.dart';
import 'package:shagun/core/theme/app_theme.dart';
import 'package:shagun/core/utils/format.dart';
import 'package:shagun/core/widgets/ui.dart';
import 'package:shagun/features/auth/auth_controller.dart';
import 'package:shagun/features/profile/legal_page.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  Future<void> _editName(BuildContext context, WidgetRef ref, String current) async {
    final controller = TextEditingController(text: current);
    final saved = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        title: Text(context.tr('Your name'), style: AppTheme.display(19)),
        content: TextField(controller: controller, autofocus: true, textCapitalization: TextCapitalization.words, maxLength: 60),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(context.tr('Cancel'))),
          TextButton(onPressed: () => Navigator.pop(ctx, controller.text.trim()), child: Text(context.tr('Save'), style: TextStyle(fontWeight: FontWeight.w700))),
        ],
      ),
    );
    if (saved == null || saved.length < 2 || saved == current || !context.mounted) return;
    try {
      final user = await ref.read(authRepositoryProvider).updateName(saved);
      ref.read(authControllerProvider.notifier).setUser(user);
      if (context.mounted) showMessage(context, context.tr('Name updated'));
    } catch (e) {
      if (context.mounted) showMessage(context, ApiFailure.from(e).message, error: true);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).user;
    final name = user?.name ?? '';
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Profile'))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: CircleAvatar(
              radius: 44,
              backgroundColor: AppColors.plumSoft,
              child: Text(initials(name), style: GoogleFonts.poppins(fontSize: 30, fontWeight: FontWeight.w700, color: AppColors.plum)),
            ),
          ),
          const SizedBox(height: 14),
          Center(child: Text(name, style: AppTheme.display(24))),
          const SizedBox(height: 4),
          Center(child: Text(user?.mobile ?? '', style: const TextStyle(color: AppColors.muted))),
          const SizedBox(height: 28),
          _SectionHeading('ACCOUNT'),
          AppCard(
            onTap: () => _editName(context, ref, name),
            child: Row(children: [
              Icon(Icons.edit_outlined, color: AppColors.plum),
              SizedBox(width: 14),
              Expanded(child: Text(context.tr('Edit name'), style: TextStyle(fontWeight: FontWeight.w600))),
              Icon(Icons.chevron_right_rounded, color: AppColors.muted),
            ]),
          ),
          const SizedBox(height: 12),
          AppCard(
            onTap: () => showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
              scrollable: true,
              title: Text(context.tr('Choose language')),
              content: Column(mainAxisSize: MainAxisSize.min, children: [
                for (final choice in const [(Locale('en'), 'English'), (Locale('hi'), 'हिन्दी')])
                  ListTile(
                    title: Text(choice.$2),
                    trailing: ref.read(languageProvider).languageCode == choice.$1.languageCode
                      ? const Icon(Icons.check, color: AppColors.plum) : null,
                    onTap: () {
                      ref.read(languageProvider.notifier).select(choice.$1);
                      Navigator.pop(dialogContext);
                    },
                  ),
              ]),
            )),
            child: Row(children: [
              const Icon(Icons.language_rounded, color: AppColors.plum),
              const SizedBox(width: 14),
              Expanded(child: Text(context.tr('Language'), style: const TextStyle(fontWeight: FontWeight.w600))),
              const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
            ]),
          ),
          const SizedBox(height: 10),
          _SectionHeading('PRIVACY & INFORMATION'),
          for (final item in <(String, LegalDocument, IconData)>[
            ('Privacy policy', LegalDocument.privacy, Icons.shield_outlined),
            ('Terms of use', LegalDocument.terms, Icons.article_outlined),
            ('Account deletion help', LegalDocument.deletion, Icons.help_outline_rounded),
          ]) ...[
            AppCard(
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => LegalPage(document: item.$2))),
              child: Row(children: [
                Icon(item.$3, color: AppColors.plum),
                const SizedBox(width: 14),
                Expanded(child: Text(context.tr(item.$1), style: const TextStyle(fontWeight: FontWeight.w600))),
                const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
              ]),
            ),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 10),
          _SectionHeading('SESSION & SECURITY'),
          AppCard(
            onTap: () async {
              final ok = await confirmDialog(context, title: context.tr('Log out on all devices?'),
                message: context.tr('You will need to log in again on this device and every other device.'),
                confirmLabel: context.tr('Log out everywhere'), danger: true);
              if (!ok || !context.mounted) return;
              try {
                await ref.read(authControllerProvider.notifier).logoutAll();
              } catch (e) {
                if (context.mounted) showMessage(context, ApiFailure.from(e).message, error: true);
              }
            },
            child: Row(children: [
              Icon(Icons.phonelink_erase_rounded, color: AppColors.plum),
              SizedBox(width: 14),
              Expanded(child: Text(context.tr('Log out on all devices'), style: TextStyle(fontWeight: FontWeight.w600))),
              Icon(Icons.chevron_right_rounded, color: AppColors.muted),
            ]),
          ),
          const SizedBox(height: 12),
          AppCard(
            onTap: () async {
              final ok = await confirmDialog(context, title: context.tr('Log out?'), message: context.tr('You will need your mobile number and an OTP to log in again.'), confirmLabel: context.tr('Log out'), danger: true);
              if (ok) await ref.read(authControllerProvider.notifier).logout();
            },
            child: Row(children: [
              Icon(Icons.logout_rounded, color: AppColors.danger),
              SizedBox(width: 14),
              Expanded(child: Text(context.tr('Log out'), style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.danger))),
            ]),
          ),
          const SizedBox(height: 10),
          _SectionHeading('ACCOUNT MANAGEMENT'),
          AppCard(
            onTap: () async {
              final ok = await confirmDialog(context, title: context.tr('Delete your account?'),
                message: context.tr('Your registries will close. Your name and phone number will be removed from existing gift commitments, but gift details, amounts and times remain. Uploaded photos will be removed. This cannot be undone.'),
                confirmLabel: context.tr('Delete account'), danger: true);
              if (!ok || !context.mounted) return;
              try {
                await ref.read(authControllerProvider.notifier).deleteAccount();
              } catch (e) {
                if (context.mounted) showMessage(context, ApiFailure.from(e).message, error: true);
              }
            },
            child: Row(children: [
              Icon(Icons.person_remove_outlined, color: AppColors.danger),
              SizedBox(width: 14),
              Expanded(child: Text(context.tr('Delete my account'), style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.danger))),
              Icon(Icons.chevron_right_rounded, color: AppColors.muted),
            ]),
          ),
          const SizedBox(height: 24),
          const Center(child: ShagunLogo(size: 20)),
          const SizedBox(height: 4),
          const Center(child: Text('Version 0.1.0', style: TextStyle(color: AppColors.muted, fontSize: 12))),
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading(this.title);
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 4, bottom: 10),
    child: Text(context.tr(title), style: const TextStyle(color: AppColors.muted,
      fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.8)),
  );
}
