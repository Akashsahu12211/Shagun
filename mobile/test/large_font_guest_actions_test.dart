import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shagun/features/gifts/gift_models.dart';
import 'package:shagun/features/registry/contribute_page.dart';
import 'package:shagun/features/registry/reserve_sheet.dart';
import 'package:shagun/features/registry/registry_repository.dart';

const gift = Gift(id: 1, title: 'A gift for a special occasion', category: 'HOME', priority: 'HIGH',
  priceInr: 50000, quantity: 1, allowContributions: true, status: 'AVAILABLE',
  reservedCount: 0, pledgedInr: 2000, contributorCount: 1, fundedPercent: 4, reservedByMe: false);

void main() {
  Future<void> setup(WidgetTester tester, Widget child, {Locale locale = const Locale('en'), VoidCallback? onLoad}) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    tester.view.physicalSize = const Size(640, 1136);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(ProviderScope(overrides: [
      giftDetailProvider((code: 'test', id: 1)).overrideWith((ref) async { onLoad?.call(); return gift; }),
    ], child: MaterialApp(locale: locale, supportedLocales: const [Locale('en'), Locale('hi')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates, builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(2)), child: child!), home: child)));
    await tester.pumpAndSettle();
  }

  testWidgets('reservation sheet remains usable at large text', (tester) async {
    await setup(tester, Scaffold(body: Builder(builder: (context) => TextButton(
      onPressed: () => showReserveSheet(context, gift: gift), child: const Text('Open')))));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Confirm reservation'), 180, scrollable: find.byType(Scrollable).last);
    expect(find.text('Confirm reservation'), findsOneWidget);
    expect(tester.renderObject<RenderParagraph>(find.text('Confirm reservation')).didExceedMaxLines, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('contribution form remains usable at large text', (tester) async {
    var loads = 0;
    await setup(tester, const ContributePage(code: 'test', giftId: 1), onLoad: () => loads++);
    await tester.scrollUntilVisible(find.text('₹1,000'), 180, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('₹1,000'));
    await tester.pumpAndSettle();
    tester.state<ScrollableState>(find.byType(Scrollable).first).position.jumpTo(0);
    await tester.pump();
    await tester.drag(find.byType(ListView).first, const Offset(0, 300));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(loads, greaterThanOrEqualTo(2));
    await tester.scrollUntilVisible(find.text('Confirm pledge of ₹1,000'), 180, scrollable: find.byType(Scrollable).first);
    expect(find.text('Confirm pledge of ₹1,000'), findsOneWidget);
    expect(tester.renderObject<RenderParagraph>(find.text('Confirm pledge of ₹1,000')).didExceedMaxLines, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Hindi contribution form remains usable at large text', (tester) async {
    await setup(tester, const ContributePage(code: 'test', giftId: 1), locale: const Locale('hi'));
    await tester.scrollUntilVisible(find.text('योगदान का वादा पक्का करें'), 180, scrollable: find.byType(Scrollable).first);
    expect(tester.renderObject<RenderParagraph>(find.text('योगदान का वादा पक्का करें')).didExceedMaxLines, isFalse);
    expect(tester.takeException(), isNull);
  });
}
