import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shagun/features/auth/login_page.dart';
import 'package:shagun/features/registry/join_page.dart';
import 'package:shagun/features/registry/registry_repository.dart';

void main() {
  for (final entry in <String, Widget>{'login': const LoginPage(), 'join': const JoinPage()}.entries) {
    testWidgets('${entry.key} entry and validation fit a small screen with large text', (tester) async {
      GoogleFonts.config.allowRuntimeFetching = false;
      tester.view.physicalSize = const Size(640, 1136);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(ProviderScope(overrides: [
        joinedRegistriesProvider.overrideWith((ref) async => []),
      ], child: MaterialApp(
        builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(
          textScaler: const TextScaler.linear(2)), child: child!),
        home: entry.value,
      )));
      await tester.pumpAndSettle();
      final button = find.text(entry.key == 'login' ? 'Get OTP' : 'Open registry');
      await tester.scrollUntilVisible(button, 180, scrollable: find.byType(Scrollable).first);
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.text(entry.key == 'login' ? 'Enter a valid 10-digit mobile number' : 'Enter the registry code shared by the host'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
