import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shagun/features/notifications/notifications.dart';

void main() {
  testWidgets('Hindi notifications use translated text and preserve older messages', (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [notificationsProvider.overrideWith((ref) async => [
        {'id': 1, 'eventId': 1, 'giftId': 1, 'code': 'test', 'host': true,
         'read': false, 'message': 'Guest reserved a gift', 'messageHi': 'मेहमान ने उपहार आरक्षित किया'},
        {'id': 2, 'eventId': 1, 'giftId': 1, 'code': 'test', 'host': true,
         'read': false, 'message': 'Older notification'},
      ])],
      child: const MaterialApp(locale: Locale('hi'), supportedLocales: [Locale('en'), Locale('hi')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates, home: NotificationsPage()),
    ));
    await tester.pumpAndSettle();
    expect(find.text('मेहमान ने उपहार आरक्षित किया'), findsOneWidget);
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
