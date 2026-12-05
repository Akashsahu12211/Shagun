import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shagun/core/network/api_client.dart';
import 'package:shagun/features/auth/auth_controller.dart';
import 'package:shagun/features/events/event_repository.dart';
import 'package:shagun/features/home/home_page.dart';
import 'package:shagun/features/notifications/notifications.dart';
import 'package:shagun/features/registry/registry_repository.dart';
import 'package:shagun/features/registry/registry_models.dart';

class TestAuth extends AuthController {
  @override
  AuthState build() => const AuthState(AuthStatus.authenticated,
      user: AppUser(id: 1, mobile: '+919876543210', name: 'Test User'));
}

void main() {
  testWidgets('home refresh waits for joined registries as well as hosted registries', (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    final joinedRefresh = Completer<List<JoinedRegistry>>();
    var joinedLoads = 0;
    await tester.pumpWidget(ProviderScope(overrides: [
      authControllerProvider.overrideWith(TestAuth.new),
      unreadNotificationsProvider.overrideWith((ref) async => 0),
      myEventsProvider.overrideWith((ref) async => []),
      joinedRegistriesProvider.overrideWith((ref) {
        joinedLoads++;
        return joinedLoads == 1 ? Future.value([]) : joinedRefresh.future;
      }),
    ], child: const MaterialApp(home: HomePage())));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, 400));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(joinedLoads, 2);
    expect(find.byType(RefreshProgressIndicator), findsOneWidget);
    joinedRefresh.complete([]);
    await tester.pumpAndSettle();
    expect(find.byType(RefreshProgressIndicator), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('home shows a connection error and reloads registries on retry', (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    tester.view.physicalSize = const Size(640, 1136);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var attempts = 0;
    await tester.pumpWidget(ProviderScope(overrides: [
      authControllerProvider.overrideWith(TestAuth.new),
      unreadNotificationsProvider.overrideWith((ref) async => 0),
      joinedRegistriesProvider.overrideWith((ref) async => []),
      myEventsProvider.overrideWith((ref) async {
        attempts++;
        if (attempts == 1) throw ApiFailure('network', code: 'NETWORK');
        return [];
      }),
    ], child: MaterialApp(
      builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(
        textScaler: const TextScaler.linear(1.3)), child: child!),
      home: const HomePage(),
    )));
    await tester.pumpAndSettle();
    expect(find.text("Can't reach Shagun. Check your internet connection."), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(attempts, 2);
    expect(find.text("Can't reach Shagun. Check your internet connection."), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('home shows a Hindi retry notice for a registry error', (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    tester.view.physicalSize = const Size(640, 1136);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(ProviderScope(overrides: [
      authControllerProvider.overrideWith(TestAuth.new),
      unreadNotificationsProvider.overrideWith((ref) async => 0),
      myEventsProvider.overrideWith((ref) async => []),
      joinedRegistriesProvider.overrideWith((ref) async => throw ApiFailure('server', status: 500)),
    ], child: const MaterialApp(
      locale: Locale('hi'), supportedLocales: [Locale('en'), Locale('hi')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: HomePage(),
    )));
    await tester.pumpAndSettle();
    expect(find.text('कुछ रजिस्ट्री लोड नहीं हो पाईं।'), findsOneWidget);
    expect(find.text('दोबारा कोशिश करें'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('home fits a small phone with large system text', (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    tester.view.physicalSize = const Size(640, 1136);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(ProviderScope(overrides: [
      authControllerProvider.overrideWith(TestAuth.new),
      unreadNotificationsProvider.overrideWith((ref) async => 0),
      myEventsProvider.overrideWith((ref) async => []),
      joinedRegistriesProvider.overrideWith((ref) async => []),
    ], child: MaterialApp(
      builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(
        textScaler: const TextScaler.linear(2)), child: child!),
      home: const HomePage(),
    )));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Popular Occasions'), 250);
    await tester.scrollUntilVisible(find.text('How it works'), 250);
    expect(tester.takeException(), isNull);
  });
}
