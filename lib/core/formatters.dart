import 'package:intl/intl.dart';

/// Pure formatting helpers shared by screens and widgets.
class Formatters {
  Formatters._();

  /// 42:18 for < 1h, otherwise 1h 05m.
  static String clockDuration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes % 60;
    final s = d.inSeconds % 60;
    if (h > 0) return '${h}h ${m.toString().padLeft(2, '0')}m';
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  /// 2h 18m / 45m / 0m
  static String hoursMinutes(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes % 60;
    if (h == 0) return '${m}m';
    return '${h}h ${m.toString().padLeft(2, '0')}m';
  }

  /// Hours as a double (e.g. 2.5) to "2h 30m".
  static String fromHours(double hours) =>
      hoursMinutes(Duration(seconds: (hours * 3600).round()));

  static String date(DateTime d) => DateFormat('MMM d, yyyy').format(d);
  static String time(DateTime d) => DateFormat('h:mm a').format(d);
  static String dateTime(DateTime d) =>
      DateFormat('MMM d, yyyy • h:mm a').format(d);
  static String shortDate(DateTime d) => DateFormat('MMM d').format(d);

  static String relative(DateTime d, {DateTime? now}) {
    final diff = (now ?? DateTime.now()).difference(d);
    if (diff.isNegative || diff.inMinutes < 1) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return shortDate(d);
  }

  static String signedPercent(double pct) {
    final sign = pct > 0 ? '+' : '';
    return '$sign${pct.toStringAsFixed(1)}%';
  }
}
