import 'package:intl/intl.dart';

/// تنسيق وقت عربي بسيط للاستخدام في «آخر تحديث».
/// أمثلة: النهاردة 9 م · امبارح 9:30 م · الأحد 2 م · 21 ديسمبر
String arRelative(DateTime input) {
  final now = DateTime.now();
  final d = input.toLocal();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(d.year, d.month, d.day);
  final diff = today.difference(day).inDays;
  final time = _arTime(d);
  if (diff <= 0) return 'النهاردة $time';
  if (diff == 1) return 'امبارح $time';
  if (diff < 7) return '${DateFormat('EEEE', 'ar').format(d)} $time';
  return DateFormat('d MMMM', 'ar').format(d);
}

String _arTime(DateTime d) {
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final period = d.hour < 12 ? 'ص' : 'م';
  if (d.minute == 0) return '$h $period';
  return '$h:${d.minute.toString().padLeft(2, '0')} $period';
}
