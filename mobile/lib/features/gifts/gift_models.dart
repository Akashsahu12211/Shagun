enum GiftSort { priority, priceLow, priceHigh }

List<Gift> sortGifts(List<Gift> gifts, GiftSort sort) {
  final result = List<Gift>.of(gifts);
  const priority = {'HIGH': 0, 'MEDIUM': 1, 'LOW': 2};
  result.sort((a, b) {
    final comparison = switch (sort) {
      GiftSort.priority => (priority[a.priority] ?? 3).compareTo(priority[b.priority] ?? 3),
      GiftSort.priceLow => a.priceInr.compareTo(b.priceInr),
      GiftSort.priceHigh => b.priceInr.compareTo(a.priceInr),
    };
    return comparison != 0 ? comparison : a.id.compareTo(b.id);
  });
  return result;
}

class Gift {
  const Gift({
    required this.id,
    required this.title,
    required this.category,
    required this.priority,
    required this.priceInr,
    required this.quantity,
    required this.allowContributions,
    required this.status,
    required this.reservedCount,
    required this.pledgedInr,
    required this.contributorCount,
    required this.fundedPercent,
    required this.reservedByMe,
    this.storeName,
    this.productUrl,
    this.imageUrl,
    this.emoji,
    this.hostNote,
    this.myPledgeInr,
    this.received = false,
  });

  final int id;
  final String title;
  final String category;
  final String priority;
  final int priceInr;
  final int quantity;
  final String? storeName;
  final String? productUrl;
  final String? imageUrl;
  final String? emoji;
  final String? hostNote;
  final bool allowContributions;
  final String status; // AVAILABLE | RESERVED | FUNDING | FUNDED
  final int reservedCount;
  final int pledgedInr;
  final int contributorCount;
  final int fundedPercent;
  final bool reservedByMe;
  final int? myPledgeInr;
  final bool received;

  int get remainingInr => (priceInr - pledgedInr).clamp(0, priceInr).toInt();
  bool get isAvailable => status == 'AVAILABLE' && !received;

  factory Gift.fromJson(Map<String, dynamic> j) => Gift(
        id: (j['id'] as num).toInt(),
        title: j['title'] as String,
        category: j['category'] as String,
        priority: j['priority'] as String,
        priceInr: (j['priceInr'] as num).toInt(),
        quantity: (j['quantity'] as num).toInt(),
        storeName: j['storeName'] as String?,
        productUrl: j['productUrl'] as String?,
        imageUrl: j['imageUrl'] as String?,
        emoji: j['emoji'] as String?,
        hostNote: j['hostNote'] as String?,
        allowContributions: j['allowContributions'] as bool,
        status: j['status'] as String,
        reservedCount: (j['reservedCount'] as num).toInt(),
        pledgedInr: (j['pledgedInr'] as num).toInt(),
        contributorCount: (j['contributorCount'] as num).toInt(),
        fundedPercent: (j['fundedPercent'] as num).toInt(),
        reservedByMe: j['reservedByMe'] as bool,
        myPledgeInr: (j['myPledgeInr'] as num?)?.toInt(),
        received: j['received'] as bool? ?? false,
      );
}

/// What the host sends when adding or editing a gift.
class GiftDraft {
  const GiftDraft({
    required this.title,
    required this.category,
    required this.priority,
    required this.priceInr,
    this.quantity = 1,
    this.storeName,
    this.productUrl,
    this.imageUrl,
    this.emoji,
    this.hostNote,
    this.allowContributions = true,
  });

  final String title;
  final String category;
  final String priority;
  final int priceInr;
  final int quantity;
  final String? storeName;
  final String? productUrl;
  final String? imageUrl;
  final String? emoji;
  final String? hostNote;
  final bool allowContributions;

  Map<String, dynamic> toJson() => {
        'title': title,
        'category': category,
        'priority': priority,
        'priceInr': priceInr,
        'quantity': quantity,
        'storeName': storeName,
        'productUrl': productUrl,
        'imageUrl': imageUrl,
        'emoji': emoji,
        'hostNote': hostNote,
        'allowContributions': allowContributions,
      };
}

class CatalogItem {
  const CatalogItem({required this.id, required this.title, required this.category, required this.priceInr, required this.emoji});
  final int id;
  final String title;
  final String category;
  final int priceInr;
  final String emoji;

  factory CatalogItem.fromJson(Map<String, dynamic> j) => CatalogItem(
        id: (j['id'] as num).toInt(),
        title: j['title'] as String,
        category: j['category'] as String,
        priceInr: (j['priceInr'] as num).toInt(),
        emoji: j['emoji'] as String,
      );
}

class LinkPreview {
  const LinkPreview({required this.url, required this.title, this.imageUrl, this.storeName, this.priceInr});
  final String url;
  final String title;
  final String? imageUrl;
  final String? storeName;
  final int? priceInr;

  factory LinkPreview.fromJson(Map<String, dynamic> j) => LinkPreview(
        url: j['url'] as String,
        title: j['title'] as String,
        imageUrl: j['imageUrl'] as String?,
        storeName: j['storeName'] as String?,
        priceInr: (j['priceInr'] as num?)?.toInt(),
      );
}
