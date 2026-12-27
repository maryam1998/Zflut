// 📁 مسیر: lib/core/sync/account_vault.dart
//
// جداسازیِ داده‌ی حساب‌ها روی یک گوشی:
// وقتی حسابی غیر از حسابِ قبلی وارد می‌شود، داده‌ی حسابِ قبلی در یک دیتابیسِ
// محلی (فقط روی همین گوشی) کنار گذاشته می‌شود و داده‌ی محلیِ حسابِ جدید (اگر قبلاً
// روی این گوشی بوده) برمی‌گردد. چیزی پاک نمی‌شود و چیزی هم قاطی نمی‌شود.
// تنظیماتِ خودِ دستگاه (زبان، صدا، ظاهر، راهنماهای دیده‌شده و ...) دست نمی‌خورد.

import 'dart:convert';

import 'package:sembast/sembast.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../storage/db_factory.dart';
import '../storage/durable_store.dart';

class AccountVault {
  AccountVault._();

  /// همان کلیدِ متادیتای CloudSync
  static const String _kMeta = 'zflut-cloud-meta-v1';
  static const String _kFrom = 'switchFrom'; // جابه‌جاییِ نیمه‌تمام
  static const String _dbName = 'zflut-accounts.db';

  static final StoreRef<String, String> _store = StoreRef<String, String>('vault');
  static Database? _db;
  static DateTime? _failedAt;

  /// کلیدهای phrasebook-* که داده‌ی شخصی‌اند (بقیه تنظیماتِ دستگاه‌اند).
  static const Set<String> _personalPhrasebook = {
    'phrasebook-state-v1',
    'phrasebook-word-favorites-v1',
    'phrasebook-word-examples-v1',
    'phrasebook-example-favorites-v1',
  };

  /// کلیدهای zflut-* که مالِ دستگاه‌اند، نه حساب.
  static const List<String> _devicePrefixes = [
    'zflut-cloud-',
    'zflut-auth-',
    'zflut-onboarding-',
    'zflut-intro-seen',
    'zflut-guide-seen-',
    'zflut-tour-',
    'zflut-coach-',
    'zflut-feature-dock-',
    'zflut-panel-navy',
    'zflut-read-example',
    'zflut-read-trans-',
    'zflut-story-trans-mode',
    'zflut-sync-follow',
    'zflut-user-audio-rate',
    'zflut-speak-delay-hint',
    'zflut-ai-guide-hide',
    'zflut-speaking-autoread',
    'zflut-speaking-intro',
    'zflut-ads-',
    'zflut-word-voice-',
  ];

  static bool _isAccountKey(String k) {
    if (k.startsWith('phrasebook-')) return _personalPhrasebook.contains(k);
    if (!k.startsWith('zflut-')) return false;
    // گرامرِ هر حساب از قبل با پسوندِ ::uid جداست
    if (k.startsWith('zflut-grammar-notes-v1::')) return false;
    return !_devicePrefixes.any(k.startsWith);
  }

  static Map<String, dynamic> _readMeta(SharedPreferences sp) {
    try {
      final d = jsonDecode(sp.getString(_kMeta) ?? '');
      return d is Map ? Map<String, dynamic>.from(d) : <String, dynamic>{};
    } catch (_) {
      return <String, dynamic>{};
    }
  }

  /// داده‌ی روی گوشی مالِ حسابِ دیگری است؟
  /// اگر تلاشِ قبلی ناموفق بوده، تا یک دقیقه خطا می‌دهد (تا چیزی همگام نشود).
  static bool needsSwitch(SharedPreferences sp, String uid) {
    final meta = _readMeta(sp);
    final owner = meta['userId'];
    final need = meta[_kFrom] != null ||
        (owner is String && owner.isNotEmpty && owner != uid);
    final failed = _failedAt;
    if (need &&
        failed != null &&
        DateTime.now().difference(failed) < const Duration(minutes: 1)) {
      throw StateError('account switch failed recently');
    }
    return need;
  }

  /// 🗑️ بعد از حذفِ حساب: داده‌ی محلیِ همان حساب پاک می‌شود (تنظیماتِ دستگاه می‌ماند).
  /// فقط از AppRestarter.restartWith صدا زده شود.
  static Future<void> forget(SharedPreferences sp, String uid) async {
    final keys = sp.getKeys().where(_isAccountKey).toList();
    for (final k in keys) {
      await sp.remove(k);
    }
    await DurableStore.instance.removeKeys(keys);
    final db = _db ??= await openCacheDatabase(_dbName);
    await _store.record(uid).delete(db);
    await sp.remove(_kMeta);
    await DurableStore.instance.removeKeys(<String>[_kMeta]);
  }

  /// فقط وقتی صدا زده شود که هیچ providerای زنده نیست (AppRestarter.restartWith).
  static Future<void> switchTo(SharedPreferences sp, String uid) async {
    try {
      final db = _db ??= await openCacheDatabase(_dbName);
      final meta = _readMeta(sp);
      final pending = meta[_kFrom];
      final from = '${pending ?? meta['userId']}';

      // ۱) داده‌ی حسابِ قبلی کنار گذاشته شود
      if (pending == null) {
        final data = <String, Object?>{
          for (final k in sp.getKeys().where(_isAccountKey)) k: sp.get(k),
        };
        await _store.record(from).put(db, jsonEncode(data));
        meta[_kFrom] = from;
        await sp.setString(_kMeta, jsonEncode(meta));
      }

      // ۲) از حافظه‌ی زنده و نسخه‌ی دائمی برداشته شود
      final old = sp.getKeys().where(_isAccountKey).toList();
      for (final k in old) {
        await sp.remove(k);
      }
      await DurableStore.instance.removeKeys(old);

      // ۳) داده‌ی محلیِ حسابِ جدید (اگر هست) برگردد
      final raw = await _store.record(uid).get(db);
      if (raw != null) {
        final saved = jsonDecode(raw) as Map;
        for (final e in saved.entries) {
          final k = e.key.toString();
          final v = e.value;
          if (v is String) {
            await sp.setString(k, v);
          } else if (v is bool) {
            await sp.setBool(k, v);
          } else if (v is int) {
            await sp.setInt(k, v);
          } else if (v is double) {
            await sp.setDouble(k, v);
          } else if (v is List) {
            await sp.setStringList(k, [for (final x in v) '$x']);
          }
        }
      }

      // ۴) صاحبِ داده عوض شد؛ داده‌ی ابریِ این حساب دوباره دریافت می‌شود
      meta
        ..remove(_kFrom)
        ..remove('lastSyncAt')
        ..remove('lastBackupAt')
        ..['userId'] = uid
        ..['lastHash'] = '';
      await sp.setString(_kMeta, jsonEncode(meta));
      await DurableStore.instance.flush();
      _failedAt = null;
    } catch (_) {
      _failedAt = DateTime.now();
      rethrow;
    }
  }
}
