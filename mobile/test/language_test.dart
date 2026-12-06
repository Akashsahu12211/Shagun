import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shagun/core/localization/language.dart';
import 'package:shagun/core/utils/format.dart';

class FakeStorage extends FlutterSecureStorage {
  FakeStorage({this.saved, this.readGate});
  String? saved;
  final Completer<void>? readGate;

  @override
  Future<String?> read({required String key, IOSOptions? iOptions, AndroidOptions? aOptions,
    LinuxOptions? lOptions, WebOptions? webOptions, MacOsOptions? mOptions, WindowsOptions? wOptions}) async {
    final snapshot = saved;
    await readGate?.future;
    return snapshot;
  }

  @override
  Future<void> write({required String key, required String? value, IOSOptions? iOptions,
    AndroidOptions? aOptions, LinuxOptions? lOptions, WebOptions? webOptions,
    MacOsOptions? mOptions, WindowsOptions? wOptions}) async { saved = value; }
}

void main() {
  test('dates and elapsed time use Hindi when requested', () {
    expect(formatDate(DateTime(2026, 12, 5), hindi: true), '5 दिस॰ 2026');
    expect(timeAgo(DateTime.now().subtract(const Duration(minutes: 5)), hindi: true), '5 मिनट पहले');
  });
  test('saved language is restored', () async {
    final storage = FakeStorage(saved: 'hi');
    final container = ProviderContainer(overrides: [languageStorageProvider.overrideWithValue(storage)]);
    addTearDown(container.dispose);
    container.read(languageProvider);
    await Future<void>.delayed(Duration.zero);
    expect(container.read(languageProvider), const Locale('hi'));
  });

  test('a late saved preference cannot replace a new selection', () async {
    final gate = Completer<void>();
    final storage = FakeStorage(saved: 'hi', readGate: gate);
    final container = ProviderContainer(overrides: [languageStorageProvider.overrideWithValue(storage)]);
    addTearDown(container.dispose);
    container.read(languageProvider);
    await container.read(languageProvider.notifier).select(const Locale('en'));
    gate.complete();
    await Future<void>.delayed(Duration.zero);
    expect(container.read(languageProvider), const Locale('en'));
    expect(storage.saved, 'en');
  });

  testWidgets('translated labels follow the current locale', (tester) async {
    await tester.pumpWidget(MaterialApp(locale: const Locale('hi'), supportedLocales: const [Locale('en'), Locale('hi')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: Builder(builder: (context) => Column(children: [
        Text(context.tr('Profile')),
        Text(context.catalogTitle('Refrigerator')),
        Text(context.catalogTitle('Home')),
        Text(context.tr('Minimum contribution is ₹100')),
        Text(context.tr('Only ₹3000 is left to fund this gift')),
        Text(context.tr('Use the uploaded image path')),
      ]))));
    expect(find.text('प्रोफ़ाइल'), findsOneWidget);
    expect(find.text('रेफ्रिजरेटर'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('न्यूनतम योगदान ₹100 है'), findsOneWidget);
    expect(find.text('इस उपहार के लिए केवल ₹3000 बाकी हैं'), findsOneWidget);
    expect(find.text('अपलोड की गई तस्वीर का पथ इस्तेमाल करें'), findsOneWidget);
  });
}
