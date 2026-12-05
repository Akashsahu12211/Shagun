import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shagun/core/localization/language.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shagun/core/network/api_client.dart';
import 'package:shagun/core/theme/app_colors.dart';
import 'package:shagun/core/theme/app_theme.dart';
import 'package:shagun/core/widgets/ui.dart';
import 'package:shagun/features/auth/auth_controller.dart';

class OtpPage extends ConsumerStatefulWidget {
  const OtpPage({super.key, required this.mobile});
  final String mobile;

  @override
  ConsumerState<OtpPage> createState() => _OtpPageState();
}

class _OtpPageState extends ConsumerState<OtpPage> {
  final _otp = TextEditingController();
  Timer? _timer;
  int _seconds = 30;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _otp.dispose();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _seconds = 30);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_seconds <= 1) {
        t.cancel();
      }
      if (mounted) setState(() => _seconds = _seconds - 1);
    });
  }

  Future<void> _verify() async {
    if (_otp.text.length != 6 || _loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final user = await ref.read(authRepositoryProvider).verifyOtp(widget.mobile, _otp.text);
      // The router redirects to the right screen as soon as the session changes.
      ref.read(authControllerProvider.notifier).setUser(user);
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = context.tr(ApiFailure.from(e).message);
          _otp.clear();
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resend() async {
    try {
      await ref.read(authRepositoryProvider).requestOtp(widget.mobile);
      if (mounted) {
        _startTimer();
        showMessage(context, context.tr('New OTP sent'));
      }
    } catch (e) {
      if (mounted) showMessage(context, context.tr(ApiFailure.from(e).message), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const ShagunLogo(size: 22)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 12),
              Text(context.tr('Verify your number'), style: AppTheme.display(28)),
              const SizedBox(height: 8),
              Text('${context.tr('Enter the 6-digit code sent to')} +91 ${widget.mobile}', style: const TextStyle(color: AppColors.muted, height: 1.5)),
              const SizedBox(height: 30),
              TextField(
                controller: _otp,
                autofocus: true,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
                style: GoogleFonts.poppins(fontSize: 30, fontWeight: FontWeight.w700, letterSpacing: 14),
                onChanged: (v) {
                  if (_error != null) setState(() => _error = null);
                  if (v.length == 6) _verify();
                },
                decoration: InputDecoration(hintText: '······', errorText: _error),
              ),
              const SizedBox(height: 22),
              PrimaryButton(label: context.tr('Verify & continue'), loading: _loading, onPressed: _otp.text.length == 6 ? _verify : null),
              const SizedBox(height: 18),
              Center(
                child: _seconds > 0
                    ? Text('${context.tr('Resend OTP in')} ${_seconds}s', style: const TextStyle(color: AppColors.muted))
                    : TextButton(onPressed: _resend, child: Text(context.tr('Resend OTP'), style: TextStyle(fontWeight: FontWeight.w700))),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
