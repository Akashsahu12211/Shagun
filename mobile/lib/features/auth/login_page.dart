import 'package:flutter/material.dart';
import 'package:shagun/core/localization/language.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shagun/core/network/api_client.dart';
import 'package:shagun/core/theme/app_colors.dart';
import 'package:shagun/features/profile/legal_page.dart';
import 'package:shagun/core/theme/app_theme.dart';
import 'package:shagun/core/widgets/ui.dart';
import 'package:shagun/features/auth/auth_controller.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _mobile = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _mobile.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final value = _mobile.text.trim();
    if (!RegExp(r'^[6-9]\d{9}$').hasMatch(value)) {
      setState(() => _error = context.tr('Enter a valid 10-digit mobile number'));
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).requestOtp(value);
      if (mounted) context.push('/otp', extra: value);
    } catch (e) {
      if (mounted) setState(() => _error = context.tr(ApiFailure.from(e).message));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [AppColors.peach, AppColors.cream], stops: [0, 0.55]),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const ShagunLogo(size: 28),
                const SizedBox(height: 44),
                const Center(child: Text('🎁', style: TextStyle(fontSize: 84))),
                const SizedBox(height: 28),
                Text(context.tr('Celebrate together.\nGift what matters.'), style: AppTheme.display(30, height: 1.2)),
                const SizedBox(height: 10),
                Text(
                  context.tr("Log in with your mobile number. We'll send you a 6-digit code."),
                  style: TextStyle(color: AppColors.muted, height: 1.5),
                ),
                const SizedBox(height: 28),
                Text(context.tr('Mobile number'), style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                TextField(
                  controller: _mobile,
                  keyboardType: TextInputType.phone,
                  autofocus: false,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
                  style: GoogleFonts.poppins(fontSize: 17, fontWeight: FontWeight.w600, letterSpacing: 1.2),
                  onSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    hintText: '98765 43210',
                    errorText: _error,
                    prefixIcon: const Padding(
                      padding: EdgeInsets.only(left: 16, right: 10),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Text('🇮🇳', style: TextStyle(fontSize: 20)),
                        SizedBox(width: 8),
                        Text('+91', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                      ]),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                PrimaryButton(label: context.tr('Get OTP'), loading: _loading, onPressed: _submit),
                const SizedBox(height: 18),
                Center(child: Text(context.tr('By continuing, you agree to our'), textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.muted, fontSize: 11.5))),
                Center(child: Wrap(alignment: WrapAlignment.center, children: [
                  TextButton(onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => const LegalPage(document: LegalDocument.terms))), child: Text(context.tr('Terms of use'))),
                  TextButton(onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => const LegalPage(document: LegalDocument.privacy))), child: Text(context.tr('Privacy policy'))),
                ])),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
