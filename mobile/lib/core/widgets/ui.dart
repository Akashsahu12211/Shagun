import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shagun/core/localization/language.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shagun/core/theme/app_colors.dart';
import 'package:shagun/core/theme/app_theme.dart';

class ShagunLogo extends StatelessWidget {
  const ShagunLogo({super.key, this.size = 24});
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.card_giftcard_rounded, color: AppColors.gold, size: size * 1.2),
        const SizedBox(width: 6),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text('Shagun', style: AppTheme.display(size, color: AppColors.plum)),
          ),
        ),
      ],
    );
  }
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.icon,
    this.color,
    this.height = 52,
    this.wrap = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;
  final Color? color;
  final double height;
  final bool wrap;

  @override
  Widget build(BuildContext context) {
    final bg = color ?? AppColors.plum;
    return SizedBox(
      width: double.infinity,
      height: height,
      child: FilledButton(
        onPressed: loading || onPressed == null ? null : () {
          HapticFeedback.lightImpact();
          onPressed!();
        },
        style: FilledButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: Colors.white,
          disabledBackgroundColor: color == null ? AppColors.plumDisabled : AppColors.muted,
          disabledForegroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 15),
        ),
        child: loading
            ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 8)],
                  Flexible(child: Text(label, textAlign: TextAlign.center,
                      overflow: wrap ? TextOverflow.clip : TextOverflow.ellipsis, softWrap: wrap)),
                ],
              ),
      ),
    );
  }
}

class SecondaryButton extends StatelessWidget {
  const SecondaryButton({super.key, required this.label, required this.onPressed, this.icon, this.height = 52, this.danger = false, this.wrap = false});
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double height;
  final bool danger;
  final bool wrap;

  @override
  Widget build(BuildContext context) {
    final c = danger ? AppColors.danger : AppColors.plum;
    return SizedBox(
      width: double.infinity,
      height: height,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: c,
          backgroundColor: Colors.white,
          side: BorderSide(color: c, width: 1.4),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 14.5),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[Icon(icon, size: 19), const SizedBox(width: 8)],
            Flexible(child: Text(label, textAlign: TextAlign.center,
                overflow: wrap ? TextOverflow.clip : TextOverflow.ellipsis, softWrap: wrap)),
          ],
        ),
      ),
    );
  }
}

class StatusPill extends StatelessWidget {
  const StatusPill(this.label, {super.key, required this.background, required this.foreground, this.onTap});
  final String label;
  final Color background;
  final Color foreground;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final pill = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(20)),
      child: Text(onTap == null ? label : '$label ↕', style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w600, color: foreground)),
    );
    if (onTap == null) return pill;
    return Semantics(
      button: true,
      label: '${context.tr('Change priority')}: $label',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          child: Align(alignment: Alignment.centerLeft, child: pill),
        ),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.actionLabel, this.onAction});
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(title, style: AppTheme.display(19))),
        if (actionLabel != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              tapTargetSize: MaterialTapTargetSize.padded,
            ),
            child: Text(actionLabel!, style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.plum)),
          ),
      ],
    );
  }
}

class AdaptiveTiles extends StatelessWidget {
  const AdaptiveTiles({
    super.key,
    required this.children,
    this.minTileWidth = 84,
    this.spacing = 12,
    this.maxColumns = 3,
  });

  final List<Widget> children;
  final double minTileWidth;
  final double spacing;
  final int maxColumns;

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = ((width + spacing) / (minTileWidth * textScale + spacing))
            .floor()
            .clamp(1, maxColumns);
        final tileWidth = (width - (columns - 1) * spacing) / columns;
        return Column(
          children: [
            for (var start = 0; start < children.length; start += columns)
              Padding(
                padding: EdgeInsets.only(top: start == 0 ? 0 : spacing),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = start; i < start + columns && i < children.length; i++) ...[
                        if (i > start) SizedBox(width: spacing),
                        SizedBox(width: tileWidth, child: children[i]),
                      ],
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.padding = const EdgeInsets.all(14), this.onTap, this.color = Colors.white, this.borderColor = AppColors.border});
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color color;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(18),
      elevation: onTap == null ? 0 : 1,
      shadowColor: AppColors.plum.withValues(alpha: 0.16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        splashColor: AppColors.plum.withValues(alpha: 0.10),
        highlightColor: AppColors.plum.withValues(alpha: 0.05),
        child: Ink(
          padding: padding,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: borderColor)),
          child: child,
        ),
      ),
    );
  }
}

void showMessage(BuildContext context, String message, {bool error = false}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(context.tr(message)),
      backgroundColor: error ? AppColors.danger : AppColors.plumDark,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
}

Future<bool> confirmDialog(BuildContext context, {required String title, required String message, String confirmLabel = 'Yes', bool danger = false}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      scrollable: true,
      backgroundColor: Colors.white,
      title: Text(title, style: AppTheme.display(19)),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.tr('Not now'))),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(confirmLabel, style: TextStyle(color: danger ? AppColors.danger : AppColors.plum, fontWeight: FontWeight.w700)),
        ),
      ],
    ),
  );
  return result ?? false;
}
