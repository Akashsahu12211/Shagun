import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shagun/features/notifications/notifications.dart';

void main() {
  test('legacy Hindi translation preserves names and avoids ambiguous or truncated messages', () {
    expect(legacyHindiNotification('Aman reserved Dinner Set'), 'Aman ने Dinner Set आरक्षित किया');
    expect(legacyHindiNotification('Aman pledged ₹1500 for Coffee Maker'), 'Aman ने Coffee Maker के लिए ₹1500 का वादा किया');
    expect(legacyHindiNotification('Aman cancelled their reservation of Dinner Set'), 'Aman ने Dinner Set का आरक्षण रद्द किया');
    expect(legacyHindiNotification('Aman withdrew their pledge for Coffee Maker'), 'Aman ने Coffee Maker के लिए योगदान का वादा वापस लिया');
    expect(legacyHindiNotification('The host closed Wedding'), 'मेज़बान ने Wedding बंद किया');
    expect(legacyHindiNotification('The host updated Dinner Set'), 'मेज़बान ने Dinner Set अपडेट किया');
    const ambiguous = 'A reserved B reserved C';
    expect(legacyHindiNotification(ambiguous), ambiguous);
    final truncated = 'A reserved ${'x' * 289}';
    expect(legacyHindiNotification(truncated), truncated);
    expect(legacyHindiNotification('Unknown old message'), 'Unknown old message');
  });

  testWidgets('Hindi notifications use translated text and preserve older messages', (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [notificationsProvider.overrideWith((ref) async => [
        {'id': 1, 'eventId': 1, 'giftId': 1, 'code': 'test', 'host': true,
         'read': false, 'message': 'Guest reserved a gift', 'messageHi': 'मेहमान ने उपहार आरक्षित किया'},
        {'id': 3, 'eventId': 1, 'giftId': 1, 'code': 'test', 'host': true,
         'read': false, 'message': 'Aman reserved Dinner Set'},
        {'id': 2, 'eventId': 1, 'giftId': 1, 'code': 'test', 'host': true,
         'read': false, 'message': 'Older notification'},
      ])],
      child: const MaterialApp(locale: Locale('hi'), supportedLocales: [Locale('en'), Locale('hi')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates, home: NotificationsPage()),
    ));
    await tester.pumpAndSettle();
    expect(find.text('मेहमान ने उपहार आरक्षित किया'), findsOneWidget);
    expect(find.text('Aman ने Dinner Set आरक्षित किया'), findsOneWidget);
    expect(find.text('Older notification'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('notification list fits a small screen with large text', (tester) async {
    tester.view.physicalSize = const Size(640, 1136);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(ProviderScope(
      overrides: [notificationsProvider.overrideWith((ref) async => [
        {'id': 1, 'eventId': 1, 'giftId': 1, 'code': 'test', 'host': true,
         'read': false, 'message': 'A guest reserved a gift for your celebration'},
      ])],
      child: MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.3)),
          child: child!,
        ),
        home: const NotificationsPage(),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('A guest reserved a gift for your celebration'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
