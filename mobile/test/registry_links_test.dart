import 'package:flutter_test/flutter_test.dart';
import 'package:shagun/core/router/registry_links.dart';
import 'package:shagun/core/router/app_router.dart';
import 'package:shagun/features/auth/auth_controller.dart';

void main() {
  test('accepts the configured HTTPS host and existing custom QR links', () {
    expect(registryCodeFromLink(Uri.parse('shagun://r/family-wedding')), 'family-wedding');
    expect(registryCodeFromLink(Uri.parse('https://shagun.app/r/Family-Wedding')), 'family-wedding');
    expect(registryCodeFromLink(Uri.parse('https://example.org/r/test-code'), host: 'example.org'), 'test-code');
  });

  test('rejects unrelated or malformed links', () {
    for (final value in [
      'https://evil.example/r/family-wedding', 'http://shagun.app/r/family-wedding',
      'shagun://other/family-wedding', 'https://shagun.app/r/abc',
      'https://shagun.app/r/family-wedding/other', 'https://shagun.app/r/family-wedding?x=1',
      'https://shagun.app:444/r/family-wedding', 'https://user@shagun.app/r/family-wedding',
    ]) {
      expect(registryCodeFromLink(Uri.parse(value)), isNull, reason: value);
    }
  });

  test('keeps the latest incoming registry through login and profile setup', () {
    final guard = RegistryAuthRedirect();
    const unknown = AuthState(AuthStatus.unknown);
    const loggedOut = AuthState(AuthStatus.unauthenticated);
    const noName = AuthState(AuthStatus.authenticated, user: AppUser(id: 1, mobile: 'test'));
    const ready = AuthState(AuthStatus.authenticated, user: AppUser(id: 1, mobile: 'test', name: 'Guest'));
    expect(guard.redirect(unknown, '/r/first-code'), '/splash');
    expect(guard.redirect(loggedOut, '/splash'), '/login');
    expect(guard.redirect(loggedOut, '/r/second-code'), '/login');
    expect(guard.redirect(noName, '/otp'), '/name');
    expect(guard.redirect(ready, '/name'), '/r/second-code');
    expect(guard.redirect(ready, '/r/second-code'), isNull);
    expect(guard.redirect(ready, '/login'), '/home');
  });
}
