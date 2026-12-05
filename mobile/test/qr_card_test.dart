import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shagun/features/events/event_models.dart';
import 'package:shagun/features/events/event_repository.dart';
import 'package:shagun/features/share/qr_card.dart';
import 'package:shagun/features/share/share_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('QR card is a full-size PNG, even with long event details', (tester) async {
    final bytes = await tester.runAsync(() => renderRegistryQrCard(
      title: 'A very long celebration title ' * 12,
      details: 'A very long city name ' * 12,
      code: 'family-celebration',
      qrData: 'https://shagun.app/r/family-celebration',
    ));
    expect(bytes, isNotNull);
    final png = bytes!;
    expect(png.sublist(0, 8), [137, 80, 78, 71, 13, 10, 26, 10]);
    final image = await tester.runAsync(() => decode(png));
    expect(image!.width, 900);
    expect(image.height, 1200);
    image.dispose();
  });

  testWidgets('Hindi QR card renders a full-size PNG', (tester) async {
    final bytes = await tester.runAsync(() => renderRegistryQrCard(
      title: 'खुशियों का उत्सव', details: '5 दिस॰ 2026 • दिल्ली',
      code: 'family-celebration', qrData: 'https://shagun.app/r/family-celebration', hindi: true,
    ));
    expect(bytes, isNotNull);
    final image = await tester.runAsync(() => decode(bytes!));
    expect(image!.width, 900);
    expect(image.height, 1200);
    image.dispose();
  });

  test('saver passes PNG to the system and handles cancellation', () async {
    const channel = MethodChannel('shagun/qr_card');
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    var saved = true;
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'save');
      expect(call.arguments['filename'], 'Shagun-QR.png');
      expect(call.arguments['bytes'], Uint8List.fromList([1, 2, 3]));
      return saved;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    expect(await const QrCardSaver().save(Uint8List.fromList([1, 2, 3])), isTrue);
    saved = false;
    expect(await const QrCardSaver().save(Uint8List.fromList([1, 2, 3])), isFalse);
  });

  testWidgets('download control fits a small screen with large text', (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    tester.view.physicalSize = const Size(640, 1136);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(ProviderScope(overrides: [
      eventProvider(1).overrideWith((ref) async => EventModel(
        id: 1, code: 'family-party', occasion: 'WEDDING', title: 'A long celebration title',
        eventDate: DateTime(2027, 2, 15), city: 'New Delhi', visibility: 'PUBLIC',
        status: 'PUBLISHED', hostName: 'Host', giftCount: 1)),
      shareInfoProvider(1).overrideWith((ref) async => const ShareInfo(
        code: 'family-party', link: 'https://shagun.app/r/family-party',
        qrData: 'https://shagun.app/r/family-party', message: 'Welcome')),
    ], child: MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(2)), child: child!),
      home: const SharePage(eventId: 1),
    )));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byIcon(Icons.copy_rounded), 150);
    final copyButton = find.ancestor(of: find.text('family-party'), matching: find.byType(InkWell)).first;
    await tester.ensureVisible(copyButton);
    await tester.pumpAndSettle();
    expect(tester.getSize(copyButton).height, greaterThanOrEqualTo(48));
    String? copied;
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await tester.tap(copyButton);
    await tester.pump();
    expect(copied, 'family-party');
    await tester.scrollUntilVisible(find.text('Download QR card'), 200);
    expect(tester.takeException(), isNull);
  });
}

Future<ui.Image> decode(Uint8List bytes) async {
  final codec = await ui.instantiateImageCodec(bytes);
  try {
    return (await codec.getNextFrame()).image;
  } finally {
    codec.dispose();
  }
}
