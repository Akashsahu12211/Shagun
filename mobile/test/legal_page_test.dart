import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shagun/features/auth/login_page.dart';
import 'package:shagun/features/profile/legal_page.dart';

void main() {
  testWidgets('privacy policy is reachable before login on a small screen', (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    tester.view.physicalSize = const Size(640, 1136);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(ProviderScope(child: MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(2)), child: child!),
      home: const LoginPage(),
    )));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Privacy policy'), 250, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Privacy policy'));
    await tester.pumpAndSettle();
    expect(find.byType(LegalPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  for (final document in LegalDocument.values) {
    testWidgets('${document.name} fits a small screen with large text', (tester) async {
      tester.view.physicalSize = const Size(640, 1136);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(2)), child: child!),
        home: LegalPage(document: document),
      ));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Contact Shagun'), 250);
      expect(tester.takeException(), isNull);
    });
    testWidgets('${document.name} fits a small screen in Hindi', (tester) async {
      tester.view.physicalSize = const Size(640, 1136);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MaterialApp(
        locale: const Locale('hi'),
        supportedLocales: const [Locale('en'), Locale('hi')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(2)), child: child!),
        home: LegalPage(document: document),
      ));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Shagun से संपर्क करें'), 250);
      expect(tester.takeException(), isNull);
    });
  }
}
