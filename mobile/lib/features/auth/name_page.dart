import 'package:flutter/material.dart';
import 'package:shagun/core/localization/language.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shagun/core/network/api_client.dart';
import 'package:shagun/core/theme/app_colors.dart';
import 'package:shagun/core/theme/app_theme.dart';
import 'package:shagun/core/widgets/ui.dart';
import 'package:shagun/features/auth/auth_controller.dart';

/// Shown once after the first login so hosts and guests see a real name instead of a number.
class NamePage extends ConsumerStatefulWidget {
  const NamePage({super.key});

  @override
  ConsumerState<NamePage> createState() => _NamePageState();
}

class _NamePageState extends ConsumerState<NamePage> {
  final _name = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.length < 2) {
      setState(() => _error = context.tr('Please enter your name'));
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final user = await ref.read(authRepositoryProvider).updateName(name);
      ref.read(authControllerProvider.notifier).setUser(user);
    } catch (e) {
      if (mounted) setState(() => _error = context.tr(ApiFailure.from(e).message));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 24),
              const Text('👋', style: TextStyle(fontSize: 56)),
              const SizedBox(height: 16),
              Text(context.tr('What should we call you?'), style: AppTheme.display(28)),
              const SizedBox(height: 8),
              Text(context.tr('Hosts see your name when you reserve a gift.'), style: TextStyle(color: AppColors.muted)),
              const SizedBox(height: 28),
              TextField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                maxLength: 60,
                onSubmitted: (_) => _save(),
                decoration: InputDecoration(hintText: context.tr('Your full name'), errorText: _error, counterText: ''),
              ),
              const SizedBox(height: 20),
              PrimaryButton(label: context.tr('Continue'), loading: _loading, onPressed: _save),
            ],
          ),
        ),
      ),
    );
  }
}
