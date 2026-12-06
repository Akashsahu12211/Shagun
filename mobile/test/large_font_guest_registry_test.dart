import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shagun/features/gifts/gift_models.dart';
import 'package:shagun/features/registry/gift_detail_page.dart';
import 'package:shagun/features/registry/guest_registry_page.dart';
import 'package:shagun/features/registry/registry_models.dart';
import 'package:shagun/features/registry/registry_repository.dart';

const gift = Gift(id: 1, title: 'A special celebration gift', category: 'HOME', priority: 'HIGH',
  priceInr: 10000000, quantity: 1, allowContributions: true, status: 'FUNDING', reservedCount: 0,
  pledgedInr: 5000000, contributorCount: 3, fundedPercent: 50, reservedByMe: false);

void main() {
  for (final locale in const [Locale('en'), Locale('hi')]) {
    for (final page in const ['registry', 'gift']) {
      testWidgets('$page is usable at large ${locale.languageCode} text', (tester) async {
        GoogleFonts.config.allowRuntimeFetching = false;
        tester.view.physicalSize = const Size(640, 1136);
        tester.view.devicePixelRatio = 2;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final registry = Registry(eventId: 1, code: 'test', occasion: 'WEDDING', title: 'Special celebration',
          eventDate: DateTime(2027, 2, 15), city: 'New Delhi', hostName: 'Test Host', host: false, gifts: const [gift]);
        await tester.pumpWidget(ProviderScope(overrides: [
          registryProvider('test').overrideWith((ref) async => registry),
          giftDetailProvider((code: 'test', id: 1)).overrideWith((ref) async => gift),
        ], child: MaterialApp(locale: locale, supportedLocales: const [Locale('en'), Locale('hi')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(
            textScaler: const TextScaler.linear(2)), child: child!),
          home: page == 'registry' ? const GuestRegistryPage(code: 'test') : const GiftDetailPage(code: 'test', giftId: 1),
        )));
        await tester.pumpAndSettle();
        if (page == 'registry') {
          expect(tester.getSize(find.text('Special celebration')).width, greaterThan(220));
        }
        await tester.drag(find.byType(ListView).first, const Offset(0, -600));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  }
  testWidgets('guest can open picks at large text', (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    tester.view.physicalSize = const Size(640, 1136);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const picked = Gift(id: 2, title: 'A gift for our celebration', category: 'HOME', priority: 'HIGH',
      priceInr: 50000, quantity: 1, allowContributions: false, status: 'RESERVED', reservedCount: 1,
      pledgedInr: 0, contributorCount: 0, fundedPercent: 0, reservedByMe: true);
    final registry = Registry(eventId: 1, code: 'test', occasion: 'WEDDING', title: 'Celebration',
      eventDate: DateTime(2027, 2, 15), city: 'New Delhi', hostName: 'Host', host: false, gifts: const [picked]);
    await tester.pumpWidget(ProviderScope(overrides: [registryProvider('test').overrideWith((ref) async => registry)],
      child: MaterialApp(builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(
        textScaler: const TextScaler.linear(2)), child: child!), home: const GuestRegistryPage(code: 'test'))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('View').last);
    await tester.pumpAndSettle();
    expect(find.text('Your picks here'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
