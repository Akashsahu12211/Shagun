class EventModel {
  const EventModel({
    required this.id,
    required this.code,
    required this.occasion,
    required this.title,
    required this.eventDate,
    required this.city,
    required this.visibility,
    required this.status,
    required this.hostName,
    required this.giftCount,
    this.message,
    this.coverUrl,
  });

  final int id;
  final String code;
  final String occasion;
  final String title;
  final DateTime eventDate;
  final String city;
  final String? message;
  final String? coverUrl;
  final String visibility;
  final String status;
  final String hostName;
  final int giftCount;

  bool get isDraft => status == 'DRAFT';
  bool get isArchived => status == 'ARCHIVED';

  factory EventModel.fromJson(Map<String, dynamic> j) => EventModel(
        id: (j['id'] as num).toInt(),
        code: j['code'] as String,
        occasion: j['occasion'] as String,
        title: j['title'] as String,
        eventDate: DateTime.parse(j['eventDate'] as String),
        city: j['city'] as String,
        message: j['message'] as String?,
        coverUrl: j['coverUrl'] as String?,
        visibility: j['visibility'] as String,
        status: j['status'] as String,
        hostName: (j['hostName'] as String?) ?? '',
        giftCount: (j['giftCount'] as num).toInt(),
      );
}

class ShareInfo {
  const ShareInfo({required this.code, required this.link, required this.qrData, required this.message});
  final String code;
  final String link;
  final String qrData;
  final String message;

  factory ShareInfo.fromJson(Map<String, dynamic> j) => ShareInfo(
        code: j['code'] as String,
        link: j['link'] as String,
        qrData: j['qrData'] as String,
        message: j['message'] as String,
      );
}

class EventDraft {
  const EventDraft({
    required this.occasion,
    required this.title,
    required this.eventDate,
    required this.city,
    required this.visibility,
    this.message,
    this.coverUrl,
  });
  final String occasion;
  final String title;
  final DateTime eventDate;
  final String city;
  final String? message;
  final String? coverUrl;
  final String visibility;

  Map<String, dynamic> toJson() {
    String two(int n) => n.toString().padLeft(2, '0');
    return {
      'occasion': occasion,
      'title': title,
      'eventDate': '${eventDate.year}-${two(eventDate.month)}-${two(eventDate.day)}',
      'city': city,
      'message': message,
      'coverUrl': coverUrl,
      'visibility': visibility,
    };
  }
}
