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
