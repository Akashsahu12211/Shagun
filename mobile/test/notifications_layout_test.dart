import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shagun/features/notifications/notifications.dart';

void main() {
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
