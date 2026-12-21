// 💬 قاعده‌ی شمارشِ «نوبتِ مکالمه» (منطقِ خالص، برای تست).
//
//  • هر پیامِ واقعیِ کاربر یک turnId دارد و حداکثر یک بار «نوبت» حساب می‌شود.
//  • پاسخ دوباره / ویرایش / تلاشِ دوباره همان turnId را نگه می‌دارند.
class ConvTurn {
  final String id;

  /// true = این پیام قبلاً نوبت حساب شده؛ پاسخِ بعدی فقط «پاسخ» است.
  final bool counted;

  const ConvTurn(this.id, {this.counted = false});

  /// ارسالِ دوباره‌ی یک پیامِ موجود. پیامِ قدیمی (بدونِ turnId) که قبلاً جواب گرفته،
  /// شمرده‌شده فرض می‌شود تا آمارِ گذشته ساخته نشود.
  factory ConvTurn.resend({
    required String turnId,
    required bool counted,
    required bool answered,
    required String Function() newId,
  }) =>
      ConvTurn(turnId.isEmpty ? newId() : turnId,
          counted: counted || (turnId.isEmpty && answered));
}

/// دسته‌ی بعدیِ صفِ رویدادها: رویدادِ کاربرِ دیگر (کلیدِ `a`) با توکنِ کاربرِ فعلی فرستاده نمی‌شود.
List<Map<String, dynamic>> nextEventBatch(
        List<Map<String, dynamic>> queue, String? userId, int max) =>
    queue
        .where((e) => e['a'] == null || e['a'] == userId)
        .take(max)
        .toList();

/// حذف دقیقاً همان رویدادهای فرستاده‌شده (نه «N تای اولِ صف»؛ صف ممکن است وسطِ ارسال کوتاه شده باشد).
void removeSentEvents(
    List<Map<String, dynamic>> queue, List<Map<String, dynamic>> sent) {
  final done = Set<Map<String, dynamic>>.identity()..addAll(sent);
  queue.removeWhere(done.contains);
}
