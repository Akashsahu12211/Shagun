import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// Renders a high-resolution, self-contained card for saving or printing.
Future<Uint8List> renderRegistryQrCard({
  required String title,
  required String details,
  required String code,
  required String qrData,
  bool hindi = false,
}) async {
  const width = 900.0;
  const height = 1200.0;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawColor(const Color(0xFFFFF7EF), BlendMode.src);
  final border = RRect.fromRectAndRadius(const Rect.fromLTWH(35, 35, 830, 1130), const Radius.circular(48));
  canvas.drawRRect(border, Paint()..color = const Color(0xFFFFE8D7));
  canvas.drawRRect(border.deflate(4), Paint()..color = Colors.white);

  void text(String value, double y, double size, Color color,
      {FontWeight weight = FontWeight.normal, int lines = 1}) {
    final painter = TextPainter(
      text: TextSpan(text: value, style: TextStyle(fontSize: size, color: color, fontWeight: weight, height: 1.2)),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
      maxLines: lines,
      ellipsis: '…',
    )..layout(maxWidth: 720);
    painter.paint(canvas, Offset((width - painter.width) / 2, y));
  }

  const plum = Color(0xFF641B50);
  text('✦  SHAGUN  ✦', 100, 35, plum, weight: FontWeight.w700);
  text(hindi ? 'खुशियाँ बाँटें, साथ मनाएँ' : 'A little joy, shared together', 170, 29, const Color(0xFF8C687D));
  text(title, 245, 49, const Color(0xFF30212C), weight: FontWeight.w700, lines: 2);
  text(details, 380, 27, const Color(0xFF766470));
  final qr = QrPainter(data: qrData, version: QrVersions.auto, gapless: false,
      eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: Color(0xFF21151D)),
      dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: Color(0xFF21151D)));
  canvas.save();
  canvas.translate(220, 445);
  qr.paint(canvas, const Size(460, 460));
  canvas.restore();
  text(hindi ? 'उपहार सूची देखने के लिए स्कैन करें' : 'Scan to view our gift wishlist', 930, 32, plum, weight: FontWeight.w600);
  text(hindi ? 'रजिस्ट्री कोड: $code' : 'Registry code: $code', 995, 27, const Color(0xFF766470));
  text(hindi ? 'उपहार  •  साझा करें  •  जश्न मनाएँ' : 'GIFT  •  SHARE  •  CELEBRATE', 1080, 22, const Color(0xFFBF8439), weight: FontWeight.w600);
  final picture = recorder.endRecording();
  final image = await picture.toImage(width.toInt(), height.toInt());
  try {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) throw StateError('Unable to create image');
    return data.buffer.asUint8List();
  } finally {
    image.dispose();
    picture.dispose();
  }
}

class QrCardSaver {
  const QrCardSaver();
  static const _channel = MethodChannel('shagun/qr_card');

  /// Returns false when the user closes the save dialog without saving.
  Future<bool> save(Uint8List png) async =>
      await _channel.invokeMethod<bool>('save', {'bytes': png, 'filename': 'Shagun-QR.png'}) ?? false;
}
