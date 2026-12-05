import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shagun/features/auth/auth_controller.dart';
import 'package:shagun/features/profile/profile_page.dart';

class TestAuth extends AuthController {
  @override
  AuthState build() => const AuthState(AuthStatus.authenticated,
      user: AppUser(id: 1, mobile: '+919876543210', name: 'Test User'));
}

void main() {
  testWidgets('logout everywhere asks for confirmation on a small screen', (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    tester.view.physicalSize = const Size(640, 1136);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(ProviderScope(overrides: [authControllerProvider.overrideWith(TestAuth.new)],
      child: MaterialApp(builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.3)), child: child!),
        home: const ProfilePage())));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Log out on all devices'), 150);
    await tester.ensureVisible(find.text('Log out on all devices'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log out on all devices'));
    await tester.pumpAndSettle();
    expect(find.text('Log out on all devices?'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(find.text('Log out on all devices?'), findsNothing);
    await tester.ensureVisible(find.text('Delete my account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete my account'));
    await tester.pumpAndSettle();
    expect(find.text('Delete your account?'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(find.text('Delete your account?'), findsNothing);
  });
}
