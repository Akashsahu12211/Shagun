import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shagun/features/auth/auth_controller.dart';
import 'package:shagun/features/dashboard/commitments_page.dart';
import 'package:shagun/features/dashboard/dashboard_models.dart';
import 'package:shagun/features/dashboard/dashboard_page.dart';
import 'package:shagun/features/events/event_repository.dart';
import 'package:shagun/features/notifications/notifications.dart';

class HostAuth extends AuthController {
  @override
  AuthState build() => const AuthState(AuthStatus.authenticated,
      user: AppUser(id: 1, mobile: '+919876543210', name: 'Test Host'));
}

void main() {
  for (final locale in const [Locale('en'), Locale('hi')]) {
    for (final page in const ['dashboard', 'guests']) {
      testWidgets('$page fits 320dp with large ${locale.languageCode} text', (tester) async {
        GoogleFonts.config.allowRuntimeFetching = false;
        tester.view.physicalSize = const Size(640, 1136);
        tester.view.devicePixelRatio = 2;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final now = DateTime(2026, 12, 5);
        await tester.pumpWidget(ProviderScope(overrides: [
          authControllerProvider.overrideWith(HostAuth.new),
          unreadNotificationsProvider.overrideWith((ref) async => 0),
          dashboardProvider(1).overrideWith((ref) async => Dashboard(
            eventId: 1, title: 'A special celebration', code: 'test', status: 'PUBLISHED',
            totalGifts: 10, giftsReserved: 4, guestsVisited: 7, groupFundInr: 1000000,
            recentActivity: [ActivityItem(id: 1, type: 'RESERVED', text: 'A guest reserved a gift', createdAt: now)],
          )),
          commitmentsProvider(1).overrideWith((ref) async => [
            Commitment(kind: 'PLEDGED', giftTitle: 'A very special celebration gift', guestName: 'Test Guest',
              guestMobile: '+919876543210', createdAt: now, amountInr: 1000000, message: 'Best wishes'),
          ]),
        ], child: MaterialApp(locale: locale, supportedLocales: const [Locale('en'), Locale('hi')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(
            textScaler: const TextScaler.linear(2)), child: child!),
          home: page == 'dashboard' ? const DashboardPage(eventId: 1) : const CommitmentsPage(eventId: 1),
        )));
        await tester.pumpAndSettle();
        await tester.drag(find.byType(ListView).first, const Offset(0, -500));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  }
}
