import 'package:flutter/foundation.dart';

/// قياس بسيط: من لحظة فتح الشاشة لحد ما البيانات تظهر.
/// بيتطبع في الكونسول بصيغة [perf] عشان نقدر نقيس قبل/بعد.
class Perf {
  static Stopwatch start(String label) => Stopwatch()..start();

  static void mark(String label, Stopwatch sw, {int? requests, bool? cached}) {
    sw.stop();
    final ms = sw.elapsedMilliseconds;
    final extra = [
      if (requests != null) 'requests=$requests',
      if (cached != null) 'cache=$cached',
    ].join(' ');
    // ignore: avoid_print
    print('[perf] $label ${ms}ms $extra');
  }
}
