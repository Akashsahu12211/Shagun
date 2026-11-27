class OptionInfo {
  const OptionInfo(this.key, this.label, this.emoji);
  final String key;
  final String label;
  final String emoji;
}

const occasions = [
  OptionInfo('WEDDING', 'Wedding', '💍'),
  OptionInfo('ENGAGEMENT', 'Engagement', '💎'),
  OptionInfo('BIRTHDAY', 'Birthday', '🎂'),
  OptionInfo('BABY_SHOWER', 'Baby Shower', '👶'),
  OptionInfo('HOUSEWARMING', 'Housewarming', '🏠'),
  OptionInfo('OTHER', 'Other', '✨'),
];

const categories = [
  OptionInfo('ELECTRONICS', 'Electronics', '📺'),
  OptionInfo('HOME', 'Home', '🏠'),
  OptionInfo('KITCHEN', 'Kitchen', '🍳'),
  OptionInfo('BABY', 'Baby', '🍼'),
  OptionInfo('TRAVEL', 'Travel', '🧳'),
  OptionInfo('FASHION', 'Fashion', '👗'),
  OptionInfo('OTHER', 'Other', '🎁'),
];

const priorities = [
  OptionInfo('HIGH', 'High', '🔥'),
  OptionInfo('MEDIUM', 'Medium', '⭐'),
  OptionInfo('LOW', 'Low', '🌱'),
];

OptionInfo occasionOf(String key) => occasions.firstWhere((o) => o.key == key, orElse: () => occasions.last);
OptionInfo categoryOf(String key) => categories.firstWhere((o) => o.key == key, orElse: () => categories.last);
OptionInfo priorityOf(String key) => priorities.firstWhere((o) => o.key == key, orElse: () => priorities[1]);

/// Sensible default priority for a catalog item based on its price.
String defaultPriorityFor(int priceInr) => priceInr >= 15000 ? 'HIGH' : (priceInr >= 5000 ? 'MEDIUM' : 'LOW');
