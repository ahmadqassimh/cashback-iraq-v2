import 'package:intl/intl.dart';

/// أدوات تنسيق الأرقام والتواريخ بالعربية.
class Fmt {
  static final NumberFormat _int = NumberFormat.decimalPattern('en');
  static final DateFormat _date = DateFormat('d MMM y', 'ar');
  static final DateFormat _dateTime = DateFormat('d MMM y — h:mm a', 'ar');

  /// 25,000 د.ع
  static String money(num? v) {
    if (v == null) return '0 د.ع';
    return '${_int.format(v.round())} د.ع';
  }

  static String number(num? v) => _int.format((v ?? 0).round());

  static String percent(num? v) {
    if (v == null) return '0%';
    final s = v == v.roundToDouble() ? v.round().toString() : v.toStringAsFixed(1);
    return '$s%';
  }

  static String date(DateTime? d) => d == null ? '—' : _date.format(d.toLocal());

  static String dateTime(DateTime? d) => d == null ? '—' : _dateTime.format(d.toLocal());

  /// منذ 5 دقائق / منذ ساعتين / منذ 3 أيام
  static String ago(DateTime? d) {
    if (d == null) return '—';
    final diff = DateTime.now().difference(d.toLocal());
    if (diff.inMinutes < 1) return 'الآن';
    if (diff.inMinutes < 60) return 'قبل ${diff.inMinutes} دقيقة';
    if (diff.inHours < 24) return 'قبل ${diff.inHours} ساعة';
    if (diff.inDays < 30) return 'قبل ${diff.inDays} يوم';
    return date(d);
  }

  static String initials(String? name) {
    final n = (name ?? '').trim();
    if (n.isEmpty) return '؟';
    final parts = n.split(RegExp(r'\s+'));
    if (parts.length == 1) return parts.first.substring(0, 1);
    return '${parts.first.substring(0, 1)}${parts[1].substring(0, 1)}';
  }
}
