import 'package:flutter_test/flutter_test.dart';
import 'package:shagun/features/gifts/gift_models.dart';
import 'package:shagun/features/registry/registry_models.dart';
import 'package:shagun/features/dashboard/dashboard_models.dart';

void main() {
  test('activity parses structured translation data and supports older responses', () {
    final data = {'id': 1, 'type': 'CONTRIBUTED', 'text': 'Guest pledged',
      'createdAt': '2026-11-20T10:15:30Z', 'actorName': 'Guest', 'giftTitle': 'Gift', 'amountInr': 500};
    final activity = ActivityItem.fromJson(data);
    expect(activity.actorName, 'Guest');
    expect(activity.giftTitle, 'Gift');
    expect(activity.amountInr, 500);
    data.remove('actorName');
    expect(ActivityItem.fromJson(data).actorName, isNull);
  });
  test('host can sort gifts by priority and price without mutating source', () {
    Gift gift(int id, String priority, int price) => Gift(
      id: id, title: 'Gift $id', category: 'HOME', priority: priority, priceInr: price,
      quantity: 1, allowContributions: true, status: 'AVAILABLE', reservedCount: 0,
      pledgedInr: 0, contributorCount: 0, fundedPercent: 0, reservedByMe: false,
    );
    final gifts = [gift(1, 'LOW', 100), gift(2, 'HIGH', 900), gift(3, 'MEDIUM', 500)];
    expect(sortGifts(gifts, GiftSort.priority).map((g) => g.id), [2, 3, 1]);
    expect(sortGifts(gifts, GiftSort.priceLow).map((g) => g.id), [1, 3, 2]);
    expect(sortGifts(gifts, GiftSort.priceHigh).map((g) => g.id), [2, 3, 1]);
    expect(gifts.map((g) => g.id), [1, 2, 3]);
  });
  test('JoinedRegistry parses the API response', () {
    final r = JoinedRegistry.fromJson({
      'code': 'rahul-priya-7k2m',
      'occasion': 'WEDDING',
      'title': "Rahul & Priya's Wedding",
      'eventDate': '2027-02-14',
      'city': 'New Delhi',
      'hostName': 'Rahul',
      'giftCount': 12,
      'myReservations': 2,
      'myPledges': 1,
      'lastActivityAt': '2026-11-20T10:15:30.123456Z',
    });
    expect(r.myPicks, 3);
    expect(r.eventDate.year, 2027);
  });

  test('Gift.remainingInr never goes below zero', () {
    final g = Gift.fromJson({
      'id': 1,
      'title': 'Fridge',
      'category': 'HOME',
      'priority': 'HIGH',
      'priceInr': 1000,
      'quantity': 1,
      'allowContributions': true,
      'status': 'FUNDED',
      'reservedCount': 0,
      'pledgedInr': 1500,
      'contributorCount': 2,
      'fundedPercent': 100,
      'reservedByMe': false,
    });
    expect(g.remainingInr, 0);
  });
}
