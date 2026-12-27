// 📁 مسیر: lib/core/stats/conv_progress.dart
//
// 📊 «خوانده‌شده»‌ی مکالمه‌ها به‌تفکیکِ سطح.
//   'موضوع::شماره'     → کلِ سناریو (نمای «همه سطح‌ها» و علامت‌های قدیمی)
//   'موضوع::شماره@A1'  → فقط جمله‌های A1 همان سناریو

class ConvProgress {
  ConvProgress._();

  /// سطحِ انتخاب‌شده در تبِ مکالمه (خالی = همه سطح‌ها)
  static Set<String> activeLevels = const <String>{};

  static List<String> keys(String topic, int i, Iterable<String> levels) => levels.isEmpty
      ? ['$topic::$i']
      : [for (final lv in levels) '$topic::$i@$lv'];

  /// سطح‌هایی از سناریو که در فیلترِ فعلی حساب می‌شوند
  static Set<String> wanted(Set<String> scenario, Set<String> filter) =>
      filter.isEmpty ? scenario : scenario.intersection(filter);

  static bool isRead(Set<String> ids, String topic, int i, Set<String> wanted) =>
      ids.contains('$topic::$i') ||
      (wanted.isNotEmpty && wanted.every((lv) => ids.contains('$topic::$i@$lv')));

  /// مجموعه‌ی تازه بعد از برداشتنِ تیکِ سطح‌های [wanted]؛ بقیه‌ی سطح‌ها خوانده می‌مانند.
  static Set<String> unmarked(
      Set<String> ids, String topic, int i, Set<String> scenario, Set<String> wanted) {
    final next = {...ids};
    if (next.remove('$topic::$i')) {
      next.addAll(keys(topic, i, scenario.difference(wanted)).where((k) => k.contains('@')));
    }
    next.removeAll([for (final lv in wanted) '$topic::$i@$lv']);
    return next;
  }
}
