// 📁 مسیر: lib/core/community/shared_cache.dart
//
// کشِ دائمیِ محتوای اشتراکی روی گوشی (موبایل = فایل، وب = IndexedDB)، فشرده با gzip:
// متنِ داستان/گرامر، ترجمه‌ها و لینکِ ویدیو. هیچ‌چیزِ آن در داده‌ی همگام‌سازی نمی‌رود.

import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:sembast/sembast.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../storage/db_factory.dart';
import '../storage/durable_store.dart';

class SharedContentCache {
  SharedContentCache._();

  static const int _keep = 300;
  static final StoreRef<String, Map<String, Object?>> _store =
      StoreRef<String, Map<String, Object?>>('items');
  static Future<Database?>? _opening;

  static Future<Database?> _db() => _opening ??= () async {
        try {
          final db = await openCacheDatabase('zflut-shared.db');
          await _dropOldPrefsCache();
          return db;
        } catch (_) {
          return null;
        }
      }();

  /// کشِ قدیمی (فشرده‌نشده، در SharedPreferences) یک‌بار پاک می‌شود.
  static Future<void> _dropOldPrefsCache() async {
    try {
      final p = await SharedPreferences.getInstance();
      final old = p
          .getKeys()
          .where((k) => k.startsWith('zflut-comm-item-'))
          .toList();
      for (final k in old) {
        await p.remove(k);
      }
      await DurableStore.instance.removeKeys(old);
    } catch (_) {}
  }

  static Future<({int rev, Map<String, dynamic> item})?> get(String key) async {
    try {
      final db = await _db();
      if (db == null) return null;
      final v = await _store.record(key).get(db);
      if (v == null) return null;
      final bytes = GZipDecoder().decodeBytes(base64Decode(v['z'] as String));
      return (
        rev: (v['rev'] as num?)?.toInt() ?? 0,
        item: Map<String, dynamic>.from(jsonDecode(utf8.decode(bytes)) as Map),
      );
    } catch (_) {
      return null;
    }
  }

  static Future<void> put(String key, int rev, Map<String, dynamic> item) async {
    try {
      final db = await _db();
      if (db == null) return;
      final List<int>? z = GZipEncoder().encode(utf8.encode(jsonEncode(item)));
      if (z == null) return;
      await _store.record(key).put(db, <String, Object?>{
        'rev': rev,
        't': DateTime.now().millisecondsSinceEpoch,
        'z': base64Encode(z),
      });
      final extra = await _store.count(db) - _keep;
      if (extra > 0) {
        final old = await _store.findKeys(db,
            finder: Finder(sortOrders: [SortOrder('t')], limit: extra));
        await _store.records(old).delete(db);
      }
    } catch (_) {}
  }

  /// حذفِ کشِ یک مورد؛ با id خالی همه‌ی موردها.
  static Future<void> drop(String id) async {
    try {
      final db = await _db();
      if (db == null) return;
      if (id.isEmpty) {
        await _store.delete(db);
        return;
      }
      final keys = await _store.findKeys(db);
      await _store
          .records([for (final k in keys) if (k.endsWith(':$id')) k])
          .delete(db);
    } catch (_) {}
  }
}
