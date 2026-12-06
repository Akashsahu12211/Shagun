import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shagun/features/gifts/gift_models.dart';
import 'package:shagun/features/gifts/gift_repository.dart';
import 'package:shagun/features/gifts/registry_builder_page.dart';

void main() {
  for (final locale in const [Locale('en'), Locale('hi')]) {
    testWidgets('catalog actions remain readable at 2x text in ${locale.languageCode}', (tester) async {
      GoogleFonts.config.allowRuntimeFetching = false;
      tester.view.physicalSize = const Size(640, 1136);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(ProviderScope(overrides: [
        eventGiftsProvider(1).overrideWith((ref) async => []),
        catalogProvider.overrideWith((ref) async => []),
      ], child: MaterialApp(locale: locale, supportedLocales: const [Locale('en'), Locale('hi')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(
          textScaler: const TextScaler.linear(2)), child: child!),
        home: const RegistryBuilderPage(eventId: 1),
      )));
      await tester.pumpAndSettle();
      for (final label in locale.languageCode == 'hi' ? ['ड्राफ़्ट सहेजें', 'आगे बढ़ें →'] : ['Save Draft', 'Continue →']) {
        final text = find.text(label);
        expect(text, findsOneWidget);
        final paragraph = tester.renderObject<RenderParagraph>(text);
        expect(paragraph.didExceedMaxLines, isFalse, reason: '$label: ${paragraph.size}');
      }
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('refreshing the catalog keeps the selected gift', (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    var loads = 0;
    await tester.pumpWidget(ProviderScope(overrides: [
      eventGiftsProvider(1).overrideWith((ref) async => []),
      catalogProvider.overrideWith((ref) async {
        loads++;
        return [const CatalogItem(id: 1, title: 'Refrigerator', category: 'HOME', priceInr: 1000, emoji: '🧊')];
      }),
    ], child: const MaterialApp(home: RegistryBuilderPage(eventId: 1))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Refrigerator'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check_box_rounded), findsOneWidget);
    final refresh = find.byType(RefreshIndicator).first;
    final list = find.descendant(of: refresh, matching: find.byType(ListView)).first;
    await tester.drag(list, const Offset(0, 300));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(loads, greaterThanOrEqualTo(2));
    expect(find.byIcon(Icons.check_box_rounded), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Hindi product search finds a translated catalog item', (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    tester.view.physicalSize = const Size(640, 1136);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(ProviderScope(overrides: [
      eventGiftsProvider(1).overrideWith((ref) async => []),
      catalogProvider.overrideWith((ref) async => [
        const CatalogItem(id: 1, title: 'Refrigerator', category: 'HOME', priceInr: 1000, emoji: '🧊'),
      ]),
    ], child: const MaterialApp(locale: Locale('hi'), supportedLocales: [Locale('en'), Locale('hi')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates, home: RegistryBuilderPage(eventId: 1))));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'रेफ्रिजरेटर');
    await tester.pumpAndSettle();
    expect(find.byWidgetPredicate((widget) => widget is Text && widget.data == 'रेफ्रिजरेटर'), findsOneWidget);
    await tester.tap(find.byWidgetPredicate((widget) => widget is Text && widget.data == 'रेफ्रिजरेटर'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check_box_rounded), findsOneWidget);
    await tester.ensureVisible(find.text('कम ↕'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('कम ↕'));
    await tester.pumpAndSettle();
    expect(find.text('अधिक ↕'), findsOneWidget);
    expect(find.byIcon(Icons.check_box_rounded), findsOneWidget);
    await tester.tap(find.byWidgetPredicate((widget) => widget is Text && widget.data == 'रेफ्रिजरेटर'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check_box_outline_blank_rounded), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('host sorting works on a small screen', (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    tester.view.physicalSize = const Size(640, 1136);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    Gift gift(int id, int price) => Gift(
      id: id, title: 'Gift $id', category: 'HOME', priority: 'HIGH', priceInr: price,
      quantity: 1, allowContributions: true, status: 'AVAILABLE', reservedCount: 0,
      pledgedInr: 0, contributorCount: 0, fundedPercent: 0, reservedByMe: false,
    );
    await tester.pumpWidget(ProviderScope(
      overrides: [
        eventGiftsProvider(1).overrideWith((ref) async => [gift(1, 900), gift(2, 100)]),
        catalogProvider.overrideWith((ref) async => []),
      ],
      child: MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.3)), child: child!,
        ),
        home: const RegistryBuilderPage(eventId: 1),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Your list (2)'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Priority').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Price: low to high').last);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Gift 2')).dy, lessThan(tester.getTopLeft(find.text('Gift 1')).dy));
    expect(tester.takeException(), isNull);
  });
}
