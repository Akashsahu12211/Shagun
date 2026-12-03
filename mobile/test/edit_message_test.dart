import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shagun/features/registry/gift_detail_page.dart';

void main() {
  testWidgets('message dialog preserves and saves text on a small screen', (tester) async {
    tester.view.physicalSize = const Size(640, 1136);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    String? saved;
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.3)),
        child: child!,
      ),
      home: Scaffold(body: Builder(builder: (context) => TextButton(
        onPressed: () async => saved = await showDialog<String>(
          context: context,
          builder: (_) => const EditMessageDialog(initialMessage: 'Old note'),
        ),
        child: const Text('Open'),
      ))),
    ));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Old note'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'New note');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(saved, 'New note');
    expect(tester.takeException(), isNull);
  });
}
