import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shagun/core/localization/language.dart';
import 'package:shagun/features/auth/auth_controller.dart';
import 'package:shagun/features/profile/profile_page.dart';
import 'language_test.dart' show FakeStorage;

class FakeAuth extends AuthController {
  @override
  AuthState build() => const AuthState(AuthStatus.authenticated,
    user: AppUser(id: 1, mobile: '+919876543210', name: 'Test User'));
}

void main() {
  testWidgets('profile switches to Hindi on a small screen', (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    tester.view.physicalSize = const Size(640, 1136);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final storage = FakeStorage(saved: 'en');
    await tester.pumpWidget(ProviderScope(overrides: [
      languageStorageProvider.overrideWithValue(storage),
      authControllerProvider.overrideWith(FakeAuth.new),
    ], child: Consumer(builder: (context, ref, child) => MaterialApp(
      locale: ref.watch(languageProvider),
      supportedLocales: const [Locale('en'), Locale('hi')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(
        textScaler: const TextScaler.linear(2)), child: child!),
      home: const ProfilePage(),
    ))));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Language'), 150);
    await tester.ensureVisible(find.text('Language'));
    await tester.tap(find.text('Language'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('हिन्दी'));
    await tester.pumpAndSettle();
    expect(find.text('प्रोफ़ाइल'), findsOneWidget);
    expect(storage.saved, 'hi');
    await tester.scrollUntilVisible(find.text('मेरा खाता हटाएँ'), 150);
    await tester.ensureVisible(find.text('मेरा खाता हटाएँ'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('मेरा खाता हटाएँ'));
    await tester.pumpAndSettle();
    expect(find.text('अपना खाता हटाएँ?'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

