import 'package:flutter/material.dart';
import 'package:shagun/core/theme/app_colors.dart';
import 'package:shagun/core/utils/meta.dart';
import 'package:shagun/core/config/env.dart';

String resolvePhotoUrl(String url) => url.startsWith('/files/') ? Uri.parse(Env.apiBaseUrl).resolve(url).toString() : url;

const _tints = {
  'ELECTRONICS': Color(0xFFE8EEFB),
  'HOME': Color(0xFFFDEBDD),
  'KITCHEN': Color(0xFFFFF1D6),
  'BABY': Color(0xFFFDE8F0),
  'TRAVEL': Color(0xFFE3F3F1),
  'FASHION': Color(0xFFF3E6F8),
  'OTHER': Color(0xFFF1EEE9),
};

/// Product picture: a network image when available, otherwise a tinted tile with the item's emoji.
class GiftArt extends StatelessWidget {
  const GiftArt({super.key, required this.category, this.emoji, this.imageUrl, this.size = 80, this.radius = 16});
  final String category;
  final String? emoji;
  final String? imageUrl;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final tile = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: _tints[category] ?? AppColors.peach, borderRadius: BorderRadius.circular(radius)),
      child: Text(
        (emoji == null || emoji!.isEmpty) ? categoryOf(category).emoji : emoji!,
        style: TextStyle(fontSize: size * 0.48),
      ),
    );
    final url = imageUrl;
    if (url == null || url.isEmpty) return tile;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Image.network(
        resolvePhotoUrl(url),
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => tile,
        loadingBuilder: (context, child, progress) => progress == null ? child : tile,
      ),
    );
  }
}
