import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shagun/core/network/api_client.dart';
import 'package:shagun/core/theme/app_colors.dart';
import 'package:shagun/core/theme/app_theme.dart';
import 'package:shagun/core/utils/format.dart';
import 'package:shagun/core/widgets/ui.dart';
import 'package:shagun/features/auth/auth_controller.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  Future<void> _editName(BuildContext context, WidgetRef ref, String current) async {
    final controller = TextEditingController(text: current);
    final saved = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        title: Text('Your name', style: AppTheme.display(19)),
        content: TextField(controller: controller, autofocus: true, textCapitalization: TextCapitalization.words, maxLength: 60),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, controller.text.trim()), child: const Text('Save', style: TextStyle(fontWeight: FontWeight.w700))),
        ],
      ),
    );
    if (saved == null || saved.length < 2 || saved == current || !context.mounted) return;
    try {
      final user = await ref.read(authRepositoryProvider).updateName(saved);
      ref.read(authControllerProvider.notifier).setUser(user);
      if (context.mounted) showMessage(context, 'Name updated');
    } catch (e) {
      if (context.mounted) showMessage(context, ApiFailure.from(e).message, error: true);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).user;
    final name = user?.name ?? '';
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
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
          AppCard(
            onTap: () => _editName(context, ref, name),
            child: const Row(children: [
              Icon(Icons.edit_outlined, color: AppColors.plum),
              SizedBox(width: 14),
              Expanded(child: Text('Edit name', style: TextStyle(fontWeight: FontWeight.w600))),
              Icon(Icons.chevron_right_rounded, color: AppColors.muted),
            ]),
          ),
          const SizedBox(height: 12),
          AppCard(
            onTap: () async {
              final ok = await confirmDialog(context, title: 'Log out on all devices?',
                message: 'You will need to log in again on this device and every other device.',
                confirmLabel: 'Log out everywhere', danger: true);
              if (!ok || !context.mounted) return;
              try {
                await ref.read(authControllerProvider.notifier).logoutAll();
              } catch (e) {
                if (context.mounted) showMessage(context, ApiFailure.from(e).message, error: true);
              }
            },
            child: const Row(children: [
              Icon(Icons.phonelink_erase_rounded, color: AppColors.plum),
              SizedBox(width: 14),
              Expanded(child: Text('Log out on all devices', style: TextStyle(fontWeight: FontWeight.w600))),
              Icon(Icons.chevron_right_rounded, color: AppColors.muted),
            ]),
          ),
          const SizedBox(height: 12),
          AppCard(
            onTap: () async {
              final ok = await confirmDialog(context, title: 'Log out?', message: 'You will need your mobile number and an OTP to log in again.', confirmLabel: 'Log out', danger: true);
              if (ok) await ref.read(authControllerProvider.notifier).logout();
            },
            child: const Row(children: [
              Icon(Icons.logout_rounded, color: AppColors.danger),
              SizedBox(width: 14),
              Expanded(child: Text('Log out', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.danger))),
            ]),
          ),
          const SizedBox(height: 32),
          const Center(child: ShagunLogo(size: 20)),
          const SizedBox(height: 4),
          const Center(child: Text('Version 0.1.0', style: TextStyle(color: AppColors.muted, fontSize: 12))),
        ],
      ),
    );
  }
}
