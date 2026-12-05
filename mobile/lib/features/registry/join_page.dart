import 'package:flutter/material.dart';
import 'package:shagun/core/localization/language.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shagun/core/theme/app_colors.dart';
import 'package:shagun/core/theme/app_theme.dart';
import 'package:shagun/core/utils/format.dart';
import 'package:shagun/core/widgets/ui.dart';
import 'package:shagun/features/registry/joined_registry_card.dart';
import 'package:shagun/features/registry/registry_repository.dart';

/// Enter a registry code (or scan its QR). Registries opened before are listed so nobody has to retype codes.
class JoinPage extends ConsumerStatefulWidget {
  const JoinPage({super.key});

  @override
  ConsumerState<JoinPage> createState() => _JoinPageState();
}

class _JoinPageState extends ConsumerState<JoinPage> {
  final _code = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _open([String? raw]) async {
    final code = parseRegistryCode(raw ?? _code.text);
    if (code == null) {
      setState(() => _error = context.tr('Enter the registry code shared by the host'));
      return;
    }
    _code.clear();
    await context.push('/r/$code');
    if (mounted) ref.invalidate(joinedRegistriesProvider);
  }

  Future<void> _scan() async {
    final scanned = await context.push<String>('/scan');
    if (scanned != null && mounted) _open(scanned);
  }

  @override
  Widget build(BuildContext context) {
    final joined = ref.watch(joinedRegistriesProvider).valueOrNull ?? const [];
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Join a registry'))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 4),
            const Center(child: Text('🔑', style: TextStyle(fontSize: 56))),
            const SizedBox(height: 12),
            Text(context.tr('Enter registry code'), textAlign: TextAlign.center, style: AppTheme.display(26)),
            const SizedBox(height: 6),
            Text(context.tr('The host shares this code on WhatsApp'), textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted)),
            const SizedBox(height: 22),
            TextField(
              controller: _code,
              autocorrect: false,
              textInputAction: TextInputAction.go,
              onSubmitted: (_) => _open(),
              onChanged: (_) => setState(() => _error = null),
              decoration: InputDecoration(hintText: 'rahul-priya-7k2m', errorText: _error),
            ),
            const SizedBox(height: 14),
            PrimaryButton(label: context.tr('Open registry'), onPressed: _open),
            const SizedBox(height: 10),
            SecondaryButton(label: context.tr('Scan QR code'), icon: Icons.qr_code_scanner_rounded, onPressed: _scan),
            if (joined.isNotEmpty) ...[
              const SizedBox(height: 28),
              SectionTitle(context.tr('Recently opened')),
              const SizedBox(height: 12),
              for (final r in joined.take(6)) ...[
                JoinedRegistryCard(registry: r, onTap: () => context.push('/r/${r.code}')),
                const SizedBox(height: 10),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
