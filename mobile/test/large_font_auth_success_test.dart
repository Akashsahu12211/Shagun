import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shagun/core/widgets/success_sheet.dart';
import 'package:shagun/features/auth/name_page.dart';
import 'package:shagun/features/auth/otp_page.dart';

void main() {
  Future<void> setup(WidgetTester tester, Widget page, {Locale locale = const Locale('en')}) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    tester.view.physicalSize = const Size(640, 1136);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(ProviderScope(child: MaterialApp(locale: locale,
      supportedLocales: const [Locale('en'), Locale('hi')], localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(
        textScaler: const TextScaler.linear(2)), child: child!), home: page,
    )));
    await tester.pump();
  }

  testWidgets('OTP entry fits a small screen at large text', (tester) async {
    await setup(tester, const OtpPage(mobile: '9876543210'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Verify your number'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('name entry validation fits a small screen at large text', (tester) async {
    await setup(tester, const NamePage());
    await tester.scrollUntilVisible(find.text('Continue'), 160, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Continue'));
    await tester.pump();
    expect(find.text('Please enter your name'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Hindi OTP and name entry fit a small screen at large text', (tester) async {
    await setup(tester, const OtpPage(mobile: '9876543210'), locale: const Locale('hi'));
    expect(find.text('अपना नंबर सत्यापित करें'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await setup(tester, const NamePage(), locale: const Locale('hi'));
    await tester.scrollUntilVisible(find.text('आगे बढ़ें'), 160, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('आगे बढ़ें'));
    await tester.pump();
    expect(find.text('कृपया अपना नाम दर्ज करें'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('success sheet actions remain reachable at large text', (tester) async {
    await setup(tester, Scaffold(body: Builder(builder: (context) => TextButton(
      onPressed: () => showSuccessSheet(context, title: 'Gift reserved!',
        message: 'The host will see your message and the gift you selected.',
        primaryLabel: 'Pick another gift', secondaryLabel: 'Stay on this gift'),
      child: const Text('Open'),
    ))));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Stay on this gift'), 120, scrollable: find.byType(Scrollable).last);
    await tester.tap(find.text('Stay on this gift'));
    await tester.pumpAndSettle();
    expect(find.text('Gift reserved!'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
