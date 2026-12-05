import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shagun/features/auth/auth_controller.dart';
import 'package:shagun/features/auth/login_page.dart';
import 'package:shagun/features/auth/name_page.dart';
import 'package:shagun/features/auth/otp_page.dart';
import 'package:shagun/features/auth/splash_page.dart';
import 'package:shagun/features/dashboard/commitments_page.dart';
import 'package:shagun/features/dashboard/dashboard_page.dart';
import 'package:shagun/features/events/create_event_page.dart';
import 'package:shagun/features/events/my_events_page.dart';
import 'package:shagun/features/gifts/registry_builder_page.dart';
import 'package:shagun/features/home/home_page.dart';
import 'package:shagun/features/home/main_shell.dart';
import 'package:shagun/features/notifications/notifications.dart';
import 'package:shagun/features/profile/profile_page.dart';
import 'package:shagun/features/registry/contribute_page.dart';
import 'package:shagun/features/registry/gift_detail_page.dart';
import 'package:shagun/features/registry/guest_registry_page.dart';
import 'package:shagun/features/registry/join_page.dart';
import 'package:shagun/features/registry/my_gifts_page.dart';
import 'package:shagun/features/registry/scan_page.dart';
import 'package:shagun/features/share/share_page.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  final redirector = RegistryAuthRedirect();
  ref.listen<AuthState>(authControllerProvider, (_, __) => refresh.value++);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refresh,
    redirect: (context, state) {
      return redirector.redirect(ref.read(authControllerProvider), state.matchedLocation);
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, __) => const SplashPage()),
      GoRoute(path: '/login', builder: (_, __) => const LoginPage()),
      GoRoute(path: '/otp', builder: (_, state) => OtpPage(mobile: state.extra as String? ?? '')),
      GoRoute(path: '/name', builder: (_, __) => const NamePage()),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => MainShell(shell: shell),
        branches: [
          StatefulShellBranch(routes: [GoRoute(path: '/home', builder: (_, __) => const HomePage())]),
          StatefulShellBranch(routes: [GoRoute(path: '/events', builder: (_, __) => const MyEventsPage())]),
          StatefulShellBranch(routes: [GoRoute(path: '/my-gifts', builder: (_, __) => const MyGiftsPage())]),
          StatefulShellBranch(routes: [GoRoute(path: '/profile', builder: (_, __) => const ProfilePage())]),
        ],
      ),
      GoRoute(
        path: '/create',
        builder: (_, state) => CreateEventPage(initialOccasion: state.uri.queryParameters['occasion']),
      ),
      GoRoute(path: '/events/:id/edit', builder: (_, state) => CreateEventPage(eventId: int.parse(state.pathParameters['id']!))),
      GoRoute(path: '/events/:id/builder', builder: (_, state) => RegistryBuilderPage(eventId: int.parse(state.pathParameters['id']!))),
      GoRoute(path: '/events/:id/share', builder: (_, state) => SharePage(eventId: int.parse(state.pathParameters['id']!))),
      GoRoute(path: '/events/:id/dashboard', builder: (_, state) => DashboardPage(eventId: int.parse(state.pathParameters['id']!))),
      GoRoute(path: '/events/:id/guests', builder: (_, state) => CommitmentsPage(eventId: int.parse(state.pathParameters['id']!))),
      GoRoute(path: '/join', builder: (_, __) => const JoinPage()),
      GoRoute(path: '/notifications', builder: (_, __) => const NotificationsPage()),
      GoRoute(path: '/scan', builder: (_, __) => const ScanPage()),
      GoRoute(path: '/r/:code', builder: (_, state) => GuestRegistryPage(code: state.pathParameters['code']!)),
      GoRoute(
        path: '/r/:code/gift/:giftId',
        builder: (_, state) => GiftDetailPage(code: state.pathParameters['code']!, giftId: int.parse(state.pathParameters['giftId']!)),
      ),
      GoRoute(
        path: '/r/:code/gift/:giftId/contribute',
        builder: (_, state) => ContributePage(code: state.pathParameters['code']!, giftId: int.parse(state.pathParameters['giftId']!)),
      ),
    ],
  );
});

/// Holds an incoming registry until authentication and profile setup finish.
class RegistryAuthRedirect {
  String? _pendingRegistry;

  String? redirect(AuthState auth, String loc) {
    final onAuthRoute = loc == '/login' || loc == '/otp';
    final match = RegExp(r'^/r/([a-z0-9-]{4,40})$').firstMatch(loc);
    if (match != null && (auth.status != AuthStatus.authenticated || !(auth.user?.profileComplete ?? false))) {
      _pendingRegistry = match.group(1);
    }
    switch (auth.status) {
      case AuthStatus.unknown:
      case AuthStatus.error:
        return loc == '/splash' ? null : '/splash';
      case AuthStatus.unauthenticated:
        return onAuthRoute ? null : '/login';
      case AuthStatus.authenticated:
        if (!(auth.user?.profileComplete ?? false)) return loc == '/name' ? null : '/name';
        if (_pendingRegistry != null) {
          final destination = '/r/$_pendingRegistry';
          _pendingRegistry = null;
          if (loc != destination) return destination;
        }
        if (onAuthRoute || loc == '/splash' || loc == '/name') return '/home';
        return null;
    }
  }
}
