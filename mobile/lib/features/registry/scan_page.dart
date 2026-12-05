import 'package:flutter/material.dart';
import 'package:shagun/core/localization/language.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:shagun/core/theme/app_colors.dart';
import 'package:shagun/core/utils/format.dart';

class ScanPage extends StatefulWidget {
  const ScanPage({super.key});

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  bool _done = false;

  void _onDetect(BarcodeCapture capture) {
    if (_done) return;
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue;
      if (raw != null && parseRegistryCode(raw) != null) {
        _done = true;
        context.pop(raw);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(context.tr('Scan registry QR')),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
      ),
      body: MobileScanner(
        onDetect: _onDetect,
        errorBuilder: (context, error, _) => ScanErrorView(
          permissionDenied: error.errorCode == MobileScannerErrorCode.permissionDenied,
        ),
        overlayBuilder: (context, constraints) => Stack(
          children: [
            Center(
              child: Container(
                width: 240,
                height: 240,
                decoration: BoxDecoration(border: Border.all(color: AppColors.gold, width: 3), borderRadius: BorderRadius.circular(24)),
              ),
            ),
            Positioned(
              bottom: 48,
              left: 0,
              right: 0,
              child: Text(context.tr("Point the camera at the host's QR code"), textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ),
    );
  }
}

class ScanErrorView extends StatelessWidget {
  const ScanErrorView({super.key, required this.permissionDenied});
  final bool permissionDenied;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.black,
      child: Center(child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.no_photography_outlined, color: AppColors.gold, size: 48),
          const SizedBox(height: 16),
          Text(context.tr(permissionDenied
              ? 'Camera access is off. Allow it in your phone settings or enter the registry code.'
              : 'Camera could not start. You can enter the registry code instead.'),
              textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, height: 1.4)),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.keyboard_alt_outlined),
            label: Text(context.tr('Enter registry code')),
            style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
          ),
        ]),
      )),
    );
  }
}
