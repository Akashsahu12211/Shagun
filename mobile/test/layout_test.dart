import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shagun/core/theme/app_theme.dart';
import 'package:shagun/core/widgets/ui.dart';
import 'package:shagun/features/gifts/gift_models.dart';
import 'package:shagun/features/registry/gift_card.dart';
import 'package:shagun/features/registry/joined_registry_card.dart';
import 'package:shagun/features/registry/registry_models.dart';

Gift _gift(int id, {String title = 'Refrigerator', String status = 'AVAILABLE', bool mine = false, int? pledge}) => Gift(
      id: id,
      title: title,
      category: 'HOME',
      priority: 'HIGH',
      priceInr: 100000,
      quantity: 1,
      allowContributions: true,
      status: status,
      reservedCount: status == 'RESERVED' ? 1 : 0,
      pledgedInr: pledge ?? 0,
      contributorCount: pledge == null ? 0 : 1,
      fundedPercent: pledge == null ? 0 : 70,
      reservedByMe: mine,
      myPledgeInr: pledge,
      emoji: '🧊',
    );

const _longTitle = 'Samsung 653 L Side by Side Frost Free Smart Convertible Refrigerator with Digital Inverter';

Future<void> _pump(WidgetTester tester, Size size, double textScale, Widget child) async {
  tester.view.physicalSize = size * 2;
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.light,
    builder: (context, c) => MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
      child: c!,
    ),
    home: Scaffold(body: SingleChildScrollView(padding: const EdgeInsets.all(20), child: child)),
  ));
  await tester.pump();
}

void main() {
  testWidgets('priority control fits and responds at large text', (tester) async {
    var taps = 0;
    await _pump(tester, const Size(320, 640), 2, Align(
      alignment: Alignment.centerLeft,
      child: SizedBox(width: 110, child: StatusPill('Medium', background: Colors.white,
          foreground: Colors.black, onTap: () => taps++)),
    ));
    await tester.tap(find.text('Medium ↕'));
    await tester.pump();
    expect(taps, 1);
    expect(tester.takeException(), isNull);
  });
  testWidgets('gift card and its reserve action stay independently tappable', (tester) async {
    var opened = 0;
    var reserved = 0;
    await _pump(tester, const Size(360, 800), 1, AdaptiveTiles(children: [
      GiftCard(gift: _gift(1), isHost: false, onOpen: () => opened++,
        onReserve: () => reserved++, onContribute: () {}),
    ]));
    await tester.tap(find.text('Refrigerator'));
    await tester.pumpAndSettle();
    expect(opened, 1);
    expect(reserved, 0);
    await tester.tap(find.text('Reserve'));
    await tester.pumpAndSettle();
    expect(opened, 1);
    expect(reserved, 1);
    expect(tester.takeException(), isNull);
  });
  testWidgets('gift grid displays Hindi status and fits a small screen', (tester) async {
    tester.view.physicalSize = const Size(640, 1280);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('hi'),
      supportedLocales: const [Locale('en'), Locale('hi')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: AppTheme.light,
      builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(
        textScaler: const TextScaler.linear(1.3)), child: child!),
      home: Scaffold(body: SingleChildScrollView(child: AdaptiveTiles(minTileWidth: 150,
        maxColumns: 2, children: [
          GiftCard(gift: _gift(1), isHost: false, onOpen: () {}, onReserve: () {}, onContribute: () {}),
          GiftCard(gift: _gift(2, status: 'RESERVED'), isHost: false, onOpen: () {}, onReserve: () {}, onContribute: () {}),
        ]))),
    ));
    await tester.pumpAndSettle();
    expect(find.text('उपलब्ध'), findsOneWidget);
    expect(find.text('आरक्षित'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  test('received gifts show received status and are not available', () {
    const gift = Gift(id: 99, title: 'Gift', category: 'HOME', priority: 'HIGH', priceInr: 500,
        quantity: 1, allowContributions: true, status: 'RESERVED', reservedCount: 1,
        pledgedInr: 0, contributorCount: 0, fundedPercent: 0, reservedByMe: true, received: true);
    expect(gift.isAvailable, isFalse);
    expect(giftStatusStyle(gift).$1, 'Received');
  });
  const sizes = <String, Size>{'small 320x640': Size(320, 640), 'normal 360x800': Size(360, 800), 'large 412x915': Size(412, 915)};
  const scales = [1.0, 1.3, 2.0];

  for (final sizeEntry in sizes.entries) {
    for (final scale in scales) {
      testWidgets('gift grid does not overflow on ${sizeEntry.key} at text scale $scale', (tester) async {
        await _pump(
          tester,
          sizeEntry.value,
          scale,
          AdaptiveTiles(
            minTileWidth: 150,
            maxColumns: 2,
            children: [
              GiftCard(gift: _gift(1, title: _longTitle), isHost: false, onOpen: () {}, onReserve: () {}, onContribute: () {}),
              GiftCard(gift: _gift(2, status: 'RESERVED'), isHost: false, onOpen: () {}, onReserve: () {}, onContribute: () {}),
              GiftCard(gift: _gift(3, status: 'FUNDING', pledge: 70000), isHost: false, onOpen: () {}, onReserve: () {}, onContribute: () {}),
              GiftCard(gift: _gift(4, mine: true), isHost: false, onOpen: () {}, onReserve: () {}, onContribute: () {}),
              GiftCard(gift: _gift(5, status: 'FUNDING', pledge: 10000), isHost: false, onOpen: () {}, onReserve: () {}, onContribute: () {}),
              GiftCard(gift: _gift(6, title: _longTitle), isHost: true, onOpen: () {}, onReserve: () {}, onContribute: () {}),
            ],
          ),
        );
        expect(tester.takeException(), isNull);
        expect(find.byType(GiftCard), findsNWidgets(6));
      });

      testWidgets('joined registry card does not overflow on ${sizeEntry.key} at text scale $scale', (tester) async {
        final registry = JoinedRegistry(
          code: 'rahul-priya-7k2m',
          occasion: 'WEDDING',
          title: "Rahul & Priya's Grand Wedding Celebration and Reception Dinner",
          eventDate: DateTime(2027, 2, 14),
          city: 'New Delhi',
          hostName: 'Rahul Sharma',
          giftCount: 12,
          myReservations: 2,
          myPledges: 1,
          lastActivityAt: DateTime(2026, 11, 20),
        );
        await _pump(tester, sizeEntry.value, scale, JoinedRegistryCard(registry: registry, onTap: () {}));
        expect(tester.takeException(), isNull);
      });
    }
  }
}
