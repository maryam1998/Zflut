import 'dart:io';

/// true فقط روی اندرویدِ کم‌رم (گوشیِ ۲ گیگ). اگر خواندن ممکن نبود → false.
bool isLowRamPhone() {
  if (!Platform.isAndroid) return false;
  try {
    final info = File('/proc/meminfo').readAsStringSync();
    final kb = int.parse(RegExp(r'MemTotal:\s*(\d+)').firstMatch(info)![1]!);
    return kb * 1024 < 2800000000; // همان آستانه‌ی بخشِ صدا
  } catch (_) {
    return false;
  }
}
