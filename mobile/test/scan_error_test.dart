import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shagun/features/registry/scan_page.dart';

void main() {
  for (final locale in const [Locale('en'), Locale('hi')]) {
    testWidgets('camera error offers code entry at large ${locale.languageCode} text', (tester) async {
      tester.view.physicalSize = const Size(640, 1136);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MaterialApp(locale: locale, supportedLocales: const [Locale('en'), Locale('hi')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(
          textScaler: const TextScaler.linear(2)), child: child!),
        home: Scaffold(body: Builder(builder: (context) => TextButton(
          onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) =>
            const Scaffold(body: ScanErrorView(permissionDenied: true)))),
          child: const Text('Open'),
        ))),
      ));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      final fallback = find.text(locale.languageCode == 'hi' ? 'रजिस्ट्री कोड दर्ज करें' : 'Enter registry code');
      expect(fallback, findsOneWidget);
      await tester.ensureVisible(fallback);
      await tester.pumpAndSettle();
      await tester.tap(fallback);
      await tester.pumpAndSettle();
      expect(find.text('Open'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
