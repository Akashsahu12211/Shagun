class ActivityItem {
  const ActivityItem({required this.id, required this.type, required this.text, required this.createdAt,
    this.actorName, this.giftTitle, this.amountInr});
  final int id;
  final String type;
  final String text;
  final DateTime createdAt;
  final String? actorName;
  final String? giftTitle;
  final int? amountInr;

  factory ActivityItem.fromJson(Map<String, dynamic> j) => ActivityItem(
        id: (j['id'] as num).toInt(),
        type: j['type'] as String,
        text: j['text'] as String,
        createdAt: DateTime.parse(j['createdAt'] as String),
        actorName: j['actorName'] as String?,
        giftTitle: j['giftTitle'] as String?,
        amountInr: (j['amountInr'] as num?)?.toInt(),
      );
}

class Dashboard {
  const Dashboard({
    required this.eventId,
    required this.title,
    required this.code,
    required this.status,
    required this.totalGifts,
    required this.giftsReserved,
    required this.guestsVisited,
    required this.groupFundInr,
    required this.recentActivity,
  });
  final int eventId;
  final String title;
  final String code;
  final String status;
  final int totalGifts;
  final int giftsReserved;
  final int guestsVisited;
  final int groupFundInr;
  final List<ActivityItem> recentActivity;

  bool get isDraft => status == 'DRAFT';

  factory Dashboard.fromJson(Map<String, dynamic> j) => Dashboard(
        eventId: (j['eventId'] as num).toInt(),
        title: j['title'] as String,
        code: j['code'] as String,
        status: j['status'] as String,
        totalGifts: (j['totalGifts'] as num).toInt(),
        giftsReserved: (j['giftsReserved'] as num).toInt(),
        guestsVisited: (j['guestsVisited'] as num).toInt(),
        groupFundInr: (j['groupFundInr'] as num).toInt(),
        recentActivity: ((j['recentActivity'] as List?) ?? [])
            .map((e) => ActivityItem.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );
}

class Commitment {
  const Commitment({
    required this.kind,
    required this.giftTitle,
    required this.guestName,
    required this.guestMobile,
    required this.createdAt,
    this.amountInr,
    this.message,
  });
  final String kind; // RESERVED | PLEDGED
  final String giftTitle;
  final String guestName;
  final String guestMobile;
  final int? amountInr;
  final String? message;
  final DateTime createdAt;

  factory Commitment.fromJson(Map<String, dynamic> j) => Commitment(
        kind: j['kind'] as String,
        giftTitle: j['giftTitle'] as String,
        guestName: j['guestName'] as String,
        guestMobile: j['guestMobile'] as String,
        amountInr: (j['amountInr'] as num?)?.toInt(),
        message: j['message'] as String?,
        createdAt: DateTime.parse(j['createdAt'] as String),
      );
}
