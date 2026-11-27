import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shagun/core/theme/app_colors.dart';
import 'package:shagun/core/theme/app_theme.dart';
import 'package:shagun/core/utils/format.dart';
import 'package:shagun/core/widgets/ui.dart';

class JoinPage extends StatefulWidget {
  const JoinPage({super.key});

  @override
  State<JoinPage> createState() => _JoinPageState();
}

class _JoinPageState extends State<JoinPage> {
  final _code = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _open([String? raw]) {
    final code = parseRegistryCode(raw ?? _code.text);
    if (code == null) {
      setState(() => _error = 'Enter the registry code shared by the host');
      return;
    }
    context.pushReplacement('/r/$code');
  }

  Future<void> _scan() async {
    final scanned = await context.push<String>('/scan');
    if (scanned != null && mounted) _open(scanned);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Join a registry')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 12),
            const Center(child: Text('🔑', style: TextStyle(fontSize: 64))),
            const SizedBox(height: 16),
            Text('Enter registry code', textAlign: TextAlign.center, style: AppTheme.display(26)),
            const SizedBox(height: 6),
            const Text('The host shares this code on WhatsApp', textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted)),
            const SizedBox(height: 26),
            TextField(
              controller: _code,
              autocorrect: false,
              textInputAction: TextInputAction.go,
              onSubmitted: (_) => _open(),
              onChanged: (_) => setState(() => _error = null),
              decoration: InputDecoration(hintText: 'rahul-priya-7k2m', errorText: _error),
            ),
            const SizedBox(height: 16),
            PrimaryButton(label: 'Open registry', onPressed: _open),
            const SizedBox(height: 12),
            SecondaryButton(label: 'Scan QR code', icon: Icons.qr_code_scanner_rounded, onPressed: _scan),
          ],
        ),
      ),
    );
  }
}
