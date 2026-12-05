import 'package:flutter/material.dart';
import 'package:shagun/core/localization/language.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shagun/core/theme/app_colors.dart';

/// Occasion -> Details -> Wishlist -> Share progress indicator used while creating a registry.
class StepHeader extends StatelessWidget {
  const StepHeader({super.key, required this.current});
  final int current; // 0..3

  static const labels = ['Occasion', 'Details', 'Wishlist', 'Share'];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < labels.length; i++)
          Expanded(
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(child: i == 0 ? const SizedBox() : _line(i <= current)),
                    _dot(i),
                    Expanded(child: i == labels.length - 1 ? const SizedBox() : _line(i < current)),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  context.tr(labels[i]),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: 11.5,
                    fontWeight: i == current ? FontWeight.w700 : FontWeight.w500,
                    color: i <= current ? AppColors.plum : AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _line(bool active) => Container(height: 2, color: active ? AppColors.plum : AppColors.border);

  Widget _dot(int i) {
    if (i < current) {
      return const CircleAvatar(radius: 11, backgroundColor: AppColors.plum, child: Icon(Icons.check, size: 14, color: Colors.white));
    }
    if (i == current) {
      return Container(
        width: 22,
        height: 22,
        decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white, border: Border.all(color: AppColors.plum, width: 2)),
        child: const Center(child: CircleAvatar(radius: 5, backgroundColor: AppColors.plum)),
      );
    }
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white, border: Border.all(color: AppColors.border, width: 2)),
    );
  }
}
