import 'package:intl/intl.dart';

final _inr = NumberFormat.decimalPattern('en_IN');

String rupees(num value) => '₹${_inr.format(value)}';

String formatDate(DateTime d) => DateFormat('d MMM yyyy').format(d);

String timeAgo(DateTime time) {
  final diff = DateTime.now().difference(time.toLocal());
  if (diff.inMinutes < 1) return 'just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  if (diff.inDays < 7) return '${diff.inDays}d ago';
  return formatDate(time.toLocal());
}

String initials(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  String first(String s) => String.fromCharCode(s.runes.first).toUpperCase();
  if (parts.length == 1) return first(parts.first);
  return first(parts.first) + first(parts.last);
}

/// Accepts "rahul-priya-7k2m", "shagun://r/rahul-priya-7k2m" or "https://.../r/rahul-priya-7k2m".
String? parseRegistryCode(String raw) {
  final s = raw.trim();
  final link = RegExp(r'(?:shagun://r/|/r/)([a-z0-9-]+)', caseSensitive: false).firstMatch(s);
  if (link != null) return link.group(1)!.toLowerCase();
  if (RegExp(r'^[a-z0-9-]{4,40}$', caseSensitive: false).hasMatch(s)) return s.toLowerCase();
  return null;
}
