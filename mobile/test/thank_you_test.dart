import 'package:flutter_test/flutter_test.dart';
import 'package:shagun/features/dashboard/commitments_page.dart';
import 'package:shagun/features/dashboard/dashboard_models.dart';

void main() {
  test('thank you link addresses the guest and encodes the gift message', () {
    final item = Commitment(
      kind: 'RESERVED', giftTitle: 'Tea & Coffee Set', guestName: 'Aman',
      guestMobile: '+919876543210', createdAt: DateTime(2026),
    );
    final uri = thankYouLink(item);
    expect(uri.host, 'wa.me');
    expect(uri.path, '/919876543210');
    expect(uri.queryParameters['text'], contains('Aman'));
    expect(uri.queryParameters['text'], contains('Tea & Coffee Set'));
    final hindi = thankYouLink(item, hindi: true);
    expect(hindi.path, uri.path);
    expect(hindi.queryParameters['text'], contains('धन्यवाद'));
    expect(hindi.queryParameters['text'], contains('Tea & Coffee Set'));
  });
}
