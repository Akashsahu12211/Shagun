import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shagun/core/theme/app_colors.dart';
import 'package:shagun/core/theme/app_theme.dart';
import 'package:shagun/core/utils/format.dart';
import 'package:shagun/core/utils/meta.dart';
import 'package:shagun/core/widgets/ui.dart';
import 'package:shagun/features/auth/auth_controller.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).user;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            Row(
              children: [
                const ShagunLogo(size: 26),
                const Spacer(),
                GestureDetector(
                  onTap: () => context.go('/profile'),
                  child: CircleAvatar(
                    radius: 19,
                    backgroundColor: AppColors.plumSoft,
                    child: Text(initials(user?.name ?? ''), style: GoogleFonts.poppins(fontWeight: FontWeight.w700, color: AppColors.plum, fontSize: 13)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            _Hero(onCreate: () => context.push('/create')),
            const SizedBox(height: 16),
            AppCard(
              onTap: () => context.push('/join'),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(color: AppColors.plumSoft, borderRadius: BorderRadius.circular(14)),
                    child: const Icon(Icons.qr_code_scanner_rounded, color: AppColors.plum),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Got a registry code?', style: TextStyle(fontWeight: FontWeight.w700)),
                        SizedBox(height: 2),
                        Text('Enter it or scan the QR to pick a gift', style: TextStyle(color: AppColors.muted, fontSize: 12.5)),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
                ],
              ),
            ),
            const SizedBox(height: 24),
            SectionTitle('Popular Occasions', actionLabel: 'View all', onAction: () => context.push('/create')),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.95,
              children: [for (final o in occasions) _OccasionTile(info: o, onTap: () => context.push('/create?occasion=${o.key}'))],
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 18),
              decoration: BoxDecoration(color: AppColors.plumSoft, borderRadius: BorderRadius.circular(18)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.card_giftcard_rounded, color: AppColors.gold, size: 26),
                  const SizedBox(width: 10),
                  Text('One link. All gifts. No duplicates!', style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 14)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.onCreate});
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 200,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFFFE3C8), Color(0xFFFCD3C4)]),
      ),
      child: Stack(
        children: [
          const Positioned(right: -10, bottom: -14, child: Text('🎁', style: TextStyle(fontSize: 118))),
          const Positioned(right: 78, top: 14, child: Text('✨', style: TextStyle(fontSize: 26))),
          const Positioned(right: 14, top: 22, child: Text('💍', style: TextStyle(fontSize: 30))),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(width: 190, child: Text('Celebrate together. Gift what matters.', style: AppTheme.display(23, height: 1.2))),
                const SizedBox(height: 8),
                const SizedBox(
                  width: 180,
                  child: Text('Create a wishlist for any occasion and let your loved ones choose with ease.', style: TextStyle(fontSize: 11.5, color: AppColors.ink, height: 1.4)),
                ),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: onCreate,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.plum,
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text('Create your registry →', style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 13)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OccasionTile extends StatelessWidget {
  const _OccasionTile({required this.info, required this.onTap});
  final OptionInfo info;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(8),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 54,
            height: 54,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: AppColors.peach, shape: BoxShape.circle),
            child: Text(info.emoji, style: const TextStyle(fontSize: 28)),
          ),
          const SizedBox(height: 8),
          Text(info.label, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
