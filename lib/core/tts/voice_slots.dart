import 'dart:convert';

import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:shared_preferences/shared_preferences.dart';

import '../storage/local_storage.dart';

/// 🎭 صدای دلخواهِ «مرد» و «زن» برای هر زبان (انتخاب‌شده از تنظیمات).
///
///  • تب مکالمات: A («می‌شنوی») = صدای مرد، B («می‌گی») = صدای زن
///  • تمرینِ ویدیو کال (مکالمات و لغات): هر اواتار با صدای هم‌جنسِ خودش
///
/// کاربر در تنظیمات صدای یک زبان را عوض کرد → همان برای جنسیتِ آن صدا ثبت می‌شود
/// و صدای جنسیتِ دیگر دست‌نخورده می‌ماند (تا هر دو را مستقل عوض کند).
class VoiceSlots {
  VoiceSlots._();

  static const String _key = 'convVoicePrefs'; // { lang: { male: id, female: id } }

  /// صدای ثبت‌شده‌ی [gender] ('male' / 'female') برای [lang]؛ نبود = null.
  static String? pref(LocalStorage store, String lang, String gender) {
    final m = store.readJson(_key)[lang.trim().toLowerCase()];
    if (m is Map) {
      final v = m[gender];
      if (v is String && v.isNotEmpty) return v;
    }
    return null;
  }

  /// مثلِ [pref] برای جاهایی که به Riverpod دسترسی ندارند (static).
  static Future<String?> prefAsync(String lang, String gender) async {
    try {
      final sp = await SharedPreferences.getInstance();
      return pref(LocalStorage(sp), lang, gender);
    } catch (_) {
      return null;
    }
  }

  // ── 🎭 صدای دلخواهِ هر بخشِ مکالمه: 'a' = «می‌شنوی»، 'b' = «می‌گی» ──

  /// آخرین بخشی که کاربر شنیده؛ صدایی که بعدش در تنظیمات انتخاب کند مالِ همین بخش است.
  static String? lastRole;

  /// true = کاربر خودش 🔊 یک خط را زده؛ خوانشِ خودکارِ خط‌های بعد بخش را عوض نمی‌کند.
  static bool rolePinned = false;

  /// صدای فعلیِ دو بخش برای هر زبان (تبِ مکالمات پر می‌کند).
  static final Map<String, ({String? a, String? b})> current = {};

  /// با هر انتخابِ تازه زیاد می‌شود تا تبِ مکالمات صداها را دوباره بخواند.
  static final ValueNotifier<int> changes = ValueNotifier<int>(0);

  /// ثبتِ [id] برای آخرین بخشِ شنیده‌شده؛ صدای بخشِ دیگر همان که بود می‌ماند.
  static void recordRole(LocalStorage store, String lang, String id) {
    final role = lastRole;
    if (role == null || id.isEmpty) return;
    final l = lang.trim().toLowerCase();
    final all = store.readJson(_key);
    final raw = all[l];
    final m = raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
    final other = role == 'a' ? 'b' : 'a';
    final keep = role == 'a' ? current[l]?.b : current[l]?.a;
    if (m[other] == null && keep != null) m[other] = keep;
    m[role] = id;
    all[l] = m;
    store.writeJson(_key, all);
    changes.value++;
  }

  /// ثبتِ صدای دلخواهِ یک جنسیت (فقط اگر عوض شده باشد نوشته می‌شود).
  static void record(LocalStorage store, String lang, String gender, String id) {
    if (id.isEmpty || (gender != 'male' && gender != 'female')) return;
    final l = lang.trim().toLowerCase();
    final all = store.readJson(_key);
    final raw = all[l];
    final m = raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
    if (m[gender] == id) return;
    m[gender] = id;
    all[l] = m;
    store.writeJson(_key, all);
  }
}
