import 'package:shagun/features/gifts/gift_models.dart';

class Registry {
  const Registry({
    required this.eventId,
    required this.code,
    required this.occasion,
    required this.title,
    required this.eventDate,
    required this.city,
    required this.hostName,
    required this.host,
    required this.gifts,
    this.message,
    this.coverUrl,
  });
  final int eventId;
  final String code;
  final String occasion;
  final String title;
  final DateTime eventDate;
  final String city;
  final String? message;
  final String? coverUrl;
  final String hostName;
  final bool host;
  final List<Gift> gifts;

  factory Registry.fromJson(Map<String, dynamic> j) => Registry(
        eventId: (j['eventId'] as num).toInt(),
        code: j['code'] as String,
        occasion: j['occasion'] as String,
        title: j['title'] as String,
        eventDate: DateTime.parse(j['eventDate'] as String),
        city: j['city'] as String,
        message: j['message'] as String?,
        coverUrl: j['coverUrl'] as String?,
        hostName: (j['hostName'] as String?) ?? '',
        host: j['host'] as bool,
        gifts: ((j['gifts'] as List?) ?? []).map((e) => Gift.fromJson(Map<String, dynamic>.from(e as Map))).toList(),
      );
}

class MyGift {
  const MyGift({
    required this.kind,
    required this.giftId,
    required this.giftTitle,
    required this.eventTitle,
    required this.registryCode,
    required this.hostName,
    required this.eventDate,
    required this.createdAt,
    this.emoji,
    this.imageUrl,
    this.amountInr,
    this.message,
  });
  final String kind; // RESERVED | PLEDGED
  final int giftId;
  final String giftTitle;
  final String? emoji;
  final String? imageUrl;
  final String eventTitle;
  final String registryCode;
  final String hostName;
  final DateTime eventDate;
  final int? amountInr;
  final String? message;
  final DateTime createdAt;

  factory MyGift.fromJson(Map<String, dynamic> j) => MyGift(
        kind: j['kind'] as String,
        giftId: (j['giftId'] as num).toInt(),
        giftTitle: j['giftTitle'] as String,
        emoji: j['emoji'] as String?,
        imageUrl: j['imageUrl'] as String?,
        eventTitle: j['eventTitle'] as String,
        registryCode: j['registryCode'] as String,
        hostName: (j['hostName'] as String?) ?? '',
        eventDate: DateTime.parse(j['eventDate'] as String),
        amountInr: (j['amountInr'] as num?)?.toInt(),
        message: j['message'] as String?,
        createdAt: DateTime.parse(j['createdAt'] as String),
      );
}

/// A registry I opened or picked gifts in (so I can always come back to it).
class JoinedRegistry {
  const JoinedRegistry({
    required this.code,
    required this.occasion,
    required this.title,
    required this.eventDate,
    required this.city,
    required this.hostName,
    required this.giftCount,
    required this.myReservations,
    required this.myPledges,
    required this.lastActivityAt,
  });
  final String code;
  final String occasion;
  final String title;
  final DateTime eventDate;
  final String city;
  final String hostName;
  final int giftCount;
  final int myReservations;
  final int myPledges;
  final DateTime lastActivityAt;

  int get myPicks => myReservations + myPledges;

  factory JoinedRegistry.fromJson(Map<String, dynamic> j) => JoinedRegistry(
        code: j['code'] as String,
        occasion: j['occasion'] as String,
        title: j['title'] as String,
        eventDate: DateTime.parse(j['eventDate'] as String),
        city: j['city'] as String,
        hostName: (j['hostName'] as String?) ?? '',
        giftCount: (j['giftCount'] as num).toInt(),
        myReservations: (j['myReservations'] as num).toInt(),
        myPledges: (j['myPledges'] as num).toInt(),
        lastActivityAt: DateTime.parse(j['lastActivityAt'] as String),
      );
}
