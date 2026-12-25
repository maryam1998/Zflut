// 📁 مسیر: lib/core/sync/cloud_sync.dart
//
// همگام‌سازیِ داده‌های کاربر با حساب (گوگل/ایمیل) روی Supabase — جدول user_sync
// (اسکریپت: supabase/user_sync.sql).
//
//  • key='data'  : فقط داستان‌ها، گرامرها و مثال‌های ذخیره‌شده‌ی کاربر و تنظیماتِ سبک.
//    لغات، لایتنر، مسیرِ عصبی، آمارِ گوش‌دادن، مرور، یادداشت‌ها، صف‌ها و عکس‌ها فقط روی گوشی‌اند.
//  • key='packs' : فهرستِ مدل‌های آفلاینِ دانلودشده، مثل 'tts:en' | 'speech:de' | 'song:base'
//
// خودِ فایلِ مدل‌ها (صدها مگابایت) ابری نمی‌شود؛ «فهرست» آن‌ها با حساب می‌ماند و
// روی دستگاه/نصبِ جدید پیشنهادِ دانلودِ دوباره داده می‌شود.
// کاربر مهمان (بدون حساب) هیچ‌چیز ابری نمی‌شود.

import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../bridge/linlearn_bridge.dart';
import '../constants/supported_languages.dart';
import '../providers/reader_providers.dart'
    show grammarNotesProvider, isOtherUsersGrammarKey;
import '../providers/story_library_provider.dart' show storyLibraryProvider;
import '../native/native_bridge.dart';
import '../ai/word_examples.dart' show kWordExamplesKey;
import '../storage/durable_store.dart';
import '../storage/local_storage.dart' show sharedPrefsProvider;
import 'account_vault.dart';
import 'app_restarter.dart';
import 'data_merge.dart';
import 'sync_codec.dart';

const String _kMeta = 'zflut-cloud-meta-v1';
const String _kDeleted = 'zflut-cloud-deleted-packs-v1';
const String _kDismissed = 'zflut-cloud-dismissed-packs-v1';
const String _kTable = 'user_sync';

const String _kStoriesKey = 'zflut-saved-stories-v1';
const String _kGrammarKey = 'zflut-grammar-notes-v1';

/// ☁️ تنها کلیدهایی که «آپلود» می‌شوند (به‌علاوه‌ی گرامرِ همین حساب).
/// هر کلیدِ دیگری، از جمله کلیدهای تازه، فقط روی گوشی می‌ماند.
const Set<String> _kCloudKeys = {
  _kStoriesKey,
  // مثال‌های مثال‌سازِ کاربر (با تعویضِ گوشی برمی‌گردند)
  kWordExamplesKey,
  // تنظیماتِ سبک
  'phrasebook-app-prefs',
  'phrasebook-language-selection-v1',
  'phrasebook-target-text-prefs-v1',
  'phrasebook-voice-prefs-v1',
  'zflut-speaking-personas-v1',
  'zflut-speaking-lang-v1',
  'zflut-speaking-level-v1',
  'voiceEnginePref',
};

bool _shouldUpload(String k) =>
    !isOtherUsersGrammarKey(k) &&
    (_kCloudKeys.contains(k) ||
        k == _kGrammarKey ||
        k.startsWith('$_kGrammarKey::'));

/// دریافت از ابر: ردیف‌هایی که نسخه‌های قبلی ساخته‌اند ممکن است لغات/لایتنر هم داشته باشند؛
/// آن‌ها همچنان روی گوشی بازیابی (ادغام) می‌شوند تا چیزی از دست نرود، ولی دیگر آپلود نمی‌شوند.
bool _shouldApply(String k) => !isOtherUsersGrammarKey(k) && _syncable(k);

/// مدل‌هایی که در حساب هستند ولی روی این دستگاه دانلود نشده‌اند (برای دیالوگِ بازیابی).
final missingPacksProvider = StateProvider<List<String>>((ref) => const <String>[]);

bool _syncable(String k) {
  if (k.startsWith('zflut-cloud-') || k.startsWith('zflut-auth-')) return false;
  // کشِ فهرست‌های «پیشنهاد برای شما»/اشتراکی فقط محلی است؛ هر تازه‌سازیِ آن نباید کلِ داده را به ابر بفرستد
  if (k.startsWith('zflut-home-sugg-') || k.startsWith('zflut-comm-list-')) return false;
  // صفِ آمار و کشِ تبلیغ/محتوای اشتراکی داده‌ی کاربر نیستند
  if (k == 'zflut-usage-events-v1' ||
      k == 'zflut-ads-v1' ||
      k.startsWith('zflut-comm-item-')) {
    return false;
  }
  if (k == 'zflut-speaking-chat-v1' ||
      k == 'zflut-mascot-daily-v1' ||
      k == 'phrasebook-backend-url') {
    return false;
  }
  return k.startsWith('phrasebook-') ||
      k.startsWith('zflut-') ||
      k == 'voiceEnginePref' ||
      k == 'syncModelSize';
}

const String _kPersonasKey = 'zflut-speaking-personas-v1';

/// عکسِ آواتارهای آپلودیِ کاربر (و مشخصاتِ لبِ آن) فقط روی گوشی می‌ماند.
const List<String> _kPhotoFields = ['image', 'photo', 'face'];

/// مقدارِ کلیدِ آواتارها بدونِ عکس‌ها (برای رفتن به دیتابیس / آمدن از آن).
String _withoutPhotos(String raw) {
  try {
    final d = jsonDecode(raw);
    if (d is! Map || d['items'] is! List) return raw;
    for (final it in d['items'] as List) {
      if (it is Map) it.removeWhere((k, _) => _kPhotoFields.contains(k));
    }
    return jsonEncode(d);
  } catch (_) {
    return ''; // مقدارِ خراب هرگز فرستاده نشود
  }
}

/// عکس‌های محلی دوباره روی نتیجه‌ی ادغام گذاشته می‌شوند.
String _mergePersonas(String local, String cloud) {
  final bare = _withoutPhotos(local);
  final merged = mergeSyncValue(bare, _withoutPhotos(cloud));
  if (merged == bare) return local;
  try {
    final l = jsonDecode(local);
    final m = jsonDecode(merged);
    if (l is! Map || m is! Map || m['items'] is! List) return merged;
    final mine = <String, Map>{
      if (l['items'] is List)
        for (final it in l['items'] as List)
          if (it is Map) '${it['id']}': it,
    };
    for (final it in m['items'] as List) {
      if (it is! Map) continue;
      final src = mine['${it['id']}'];
      if (src == null) continue;
      for (final f in _kPhotoFields) {
        if (src.containsKey(f)) it[f] = src[f];
      }
    }
    return jsonEncode(m);
  } catch (_) {
    return local;
  }
}

/// یادداشت‌های داستان فقط روی گوشی می‌مانند (خالی فرستاده می‌شوند).
String _withoutNotes(String raw) {
  try {
    final d = jsonDecode(raw);
    if (d is! Map || d['items'] is! List) return raw;
    for (final it in d['items'] as List) {
      if (it is Map && it.containsKey('notes')) it['notes'] = '';
    }
    return jsonEncode(d);
  } catch (_) {
    return ''; // مقدارِ خراب هرگز فرستاده نشود
  }
}

/// یادداشت‌های محلی دوباره روی نتیجه‌ی ادغام گذاشته می‌شوند.
String _mergeStories(String local, String cloud) {
  final bare = _withoutNotes(local);
  final merged = mergeSyncValue(bare, cloud);
  if (merged == bare) return local;
  try {
    final l = jsonDecode(local);
    final m = jsonDecode(merged);
    if (l is! Map || m is! Map || m['items'] is! List) return merged;
    final mine = <String, Object?>{
      if (l['items'] is List)
        for (final it in l['items'] as List)
          if (it is Map) '${it['id']}': it['notes'],
    };
    for (final it in m['items'] as List) {
      if (it is! Map) continue;
      final n = mine['${it['id']}'];
      if (n is String && n.isNotEmpty) it['notes'] = n;
    }
    return jsonEncode(m);
  } catch (_) {
    return local;
  }
}

/// فاصله‌ی کمینه بینِ دو آپلود برای تغییرهای جزئی و خودکار.
/// داستان/گرامرِ تازه و رفتن به پس‌زمینه منتظرِ این فاصله نمی‌مانند.
const Duration _kMinUploadGap = Duration(minutes: 3);

/// تأخیرِ کوتاه بعد از ذخیره‌ی داستان/گرامرِ تازه (چند ذخیره‌ی پشتِ‌هم = یک آپلود).
const Duration _kNewItemDelay = Duration(seconds: 10);

/// این‌ها خودبه‌خود (هنگامِ پخش/استفاده) تغییر می‌کنند و به‌تنهایی باعثِ آپلود
/// نمی‌شوند؛ همراهِ تغییرِ بعدی یا هنگامِ رفتنِ اپ به پس‌زمینه فرستاده می‌شوند.
const Set<String> _kPassiveKeys = {
  'zflut-listen-stats-v1',
  'zflut-neural-path-v1',
};

String _mainHash(Map<String, String> data) => _fnv1a(jsonEncode({
      for (final e in data.entries)
        if (!_kPassiveKeys.contains(e.key)) e.key: e.value,
    })).toString();

int _fnv1a(String s) {
  var h = 0x811c9dc5;
  for (final u in s.codeUnits) {
    h ^= u;
    h = (h * 0x01000193) & 0xFFFFFFFF;
  }
  return h;
}

class CloudSync with WidgetsBindingObserver {
  final Ref _ref;
  StreamSubscription<AuthState>? _authSub;
  StreamSubscription<NativeEvent>? _nativeSub;
  Timer? _timer;
  Timer? _debounce;
  String? _startedFor;
  String? _reconciledFor; // تا تطبیقِ موفق انجام نشده هیچ‌چیز روی ابر نوشته نمی‌شود
  Timer? _retry;
  Timer? _newItem;
  bool _pushing = false;
  bool _disposed = false;

  CloudSync(this._ref) {
    _init();
  }

  SharedPreferences get _sp => _ref.read(sharedPrefsProvider);

  SupabaseClient? get _client {
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  void _init() {
    final c = _client;
    if (c == null) return;
    WidgetsBinding.instance.addObserver(this);
    LinLearnBridge.onPackDeleted = noteDeleted;

    _authSub = c.auth.onAuthStateChange.listen((s) {
      if (s.session != null) {
        unawaited(_start());
      } else {
        _timer?.cancel();
        _startedFor = null;
        _reconciledFor = null;
      }
    }, onError: (Object _) {});
    if (c.auth.currentSession != null) unawaited(_start());

    // پایان دانلودِ مدل ← ثبت در حساب
    if (NativeBridge.instance.isSupported) {
      _nativeSub = NativeBridge.instance.events.listen((e) {
        switch (e.name) {
          case 'ttsModelDownloadDone':
            _packDone('tts', e.data['lang']);
            break;
          case 'modelDownloadDone':
            _packDone('speech', e.data['lang']);
            break;
          case 'whisperDownloadDone':
            _packDone('song', e.data['model']);
            break;
        }
      }, onError: (Object _) {});
    }
  }

  void dispose() {
    _disposed = true;
    _authSub?.cancel();
    _nativeSub?.cancel();
    _timer?.cancel();
    _debounce?.cancel();
    _retry?.cancel();
    _newItem?.cancel();
    if (LinLearnBridge.onPackDeleted == noteDeleted) {
      LinLearnBridge.onPackDeleted = null;
    }
    WidgetsBinding.instance.removeObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // رفتن به پس‌زمینه / بستنِ اپ ← آپلودِ نهاییِ هر تغییرِ مانده (بدونِ انتظارِ ۳ دقیقه)
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      unawaited(push(urgent: true));
    }
  }

  /// داستان یا گرامرِ تازه ذخیره شد ← آپلود بعد از چند ثانیه.
  void noteNewItem() {
    if (_disposed) return;
    _newItem?.cancel();
    _newItem = Timer(_kNewItemDelay, () {
      // آپلودِ دیگری در جریان است ← کمی بعد دوباره
      if (_pushing) {
        noteNewItem();
      } else {
        unawaited(push(urgent: true));
      }
    });
  }

  // ───────────────────────── متادیتای محلی ─────────────────────────
  Map<String, dynamic> _readMeta() {
    try {
      final raw = _sp.getString(_kMeta);
      if (raw == null || raw.isEmpty) return <String, dynamic>{};
      final d = jsonDecode(raw);
      return d is Map ? Map<String, dynamic>.from(d) : <String, dynamic>{};
    } catch (_) {
      return <String, dynamic>{};
    }
  }

  Future<void> _writeMeta(Map<String, dynamic> m) =>
      _sp.setString(_kMeta, jsonEncode(m));

  String _deviceId(Map<String, dynamic> meta) {
    final cur = meta['deviceId'];
    if (cur is String && cur.isNotEmpty) return cur;
    final r = Random.secure();
    final id = List.generate(16, (_) => r.nextInt(16).toRadixString(16)).join();
    meta['deviceId'] = id;
    return id;
  }

  Set<String> _readSet(String key) =>
      (_sp.getStringList(key) ?? const <String>[]).toSet();

  Future<void> _writeSet(String key, Set<String> v) =>
      _sp.setStringList(key, v.toList());

  // ───────────────────────── مدل‌ها ─────────────────────────
  /// کاربر مدلی را حذف کرد ← از فهرستِ حساب هم برداشته شود.
  void noteDeleted(String kind, String id) {
    final s = _readSet(_kDeleted)..add('$kind:$id');
    unawaited(_writeSet(_kDeleted, s));
    _schedulePush();
  }

  void _packDone(String kind, dynamic id) {
    if (id == null) return;
    final key = '$kind:$id';
    final del = _readSet(_kDeleted);
    if (del.remove(key)) unawaited(_writeSet(_kDeleted, del));
    _schedulePush();
  }

  void _schedulePush() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 3), () => unawaited(push()));
  }

  Future<Set<String>> _localPacks() async {
    final out = <String>{};
    if (!NativeBridge.instance.isSupported) return out;
    final n = NativeBridge.instance;
    try {
      final cat = await n.getTtsCatalog();
      final ls = cat['languages'];
      if (ls is List) {
        for (final l in ls) {
          if (l is Map && l['downloaded'] == true) out.add('tts:${l['lang']}');
        }
      }
    } catch (_) {}
    try {
      final s = await n.getWhisperStatus();
      final ms = s['models'];
      if (ms is List) {
        for (final m in ms) {
          if (m is Map && m['downloaded'] == true) out.add('song:${m['id']}');
        }
      }
    } catch (_) {}
    for (final l in kSupportedLanguages) {
      try {
        final s = await n.checkModelStatus(lang: l.code);
        if (s['downloaded'] == true) out.add('speech:${l.code}');
      } catch (_) {}
    }
    return out;
  }

  // ───────────────────────── داده‌ها ─────────────────────────
  Map<String, String> _collectData() {
    final sp = _sp;
    final keys = sp.getKeys().where(_shouldUpload).toList()..sort();
    final out = <String, String>{};
    for (final k in keys) {
      final v = sp.get(k);
      if (v is! String) continue;
      out[k] = k == _kPersonasKey
          ? _withoutPhotos(v)
          : (k == _kStoriesKey ? _withoutNotes(v) : v);
    }
    return out;
  }

  /// داده‌ی ابری را با داده‌ی محلی «ادغام» می‌کند (به‌جای جایگزینی).
  Future<bool> _applyData(dynamic raw) async {
    final v = await unpackSyncData(raw);
    if (v is! Map) return false;
    var changed = false;
    for (final e in v.entries) {
      final k = e.key.toString();
      final val = e.value;
      if (val is! String || !_shouldApply(k)) continue;
      final cur = _sp.getString(k);
      final next = k == _kPersonasKey
          ? (cur == null ? _withoutPhotos(val) : _mergePersonas(cur, val))
          : (cur == null
              ? val
              : (k == _kStoriesKey
                  ? _mergeStories(cur, val)
                  : mergeSyncValue(cur, val)));
      if (cur != next) {
        await _sp.setString(k, next);
        changed = true;
      }
    }
    if (changed) unawaited(DurableStore.instance.flush());
    return changed;
  }

  bool _cloudIsNewer(DateTime? cloudAt, DateTime? lastSync) =>
      cloudAt != null &&
      (lastSync == null ||
          cloudAt.isAfter(lastSync.add(const Duration(seconds: 2))));

  // ───────────────────────── شروع و تطبیق ─────────────────────────
  Future<void> _start() async {
    final user = _client?.auth.currentUser;
    if (user == null || _disposed) return;
    if (_startedFor == user.id) return;
    _startedFor = user.id;
    _reconciledFor = null;
    try {
      final restarting = await _reconcile(user.id);
      if (restarting) return;
    } catch (e) {
      debugPrint('CloudSync reconcile failed: $e');
      // اینترنت/سرور مشکل داشت: هرگز در این حالت چیزی روی ابر نمی‌نویسیم
      // (وگرنه داده‌ی خالیِ این دستگاه می‌توانست داده‌ی حساب را پاک کند).
      _startedFor = null;
      _retry?.cancel();
      _retry = Timer(const Duration(seconds: 20), () => unawaited(_start()));
      return;
    }
    _timer?.cancel();
    _timer = Timer.periodic(
        const Duration(seconds: 60), (_) => unawaited(push(periodic: true)));
  }

  /// true یعنی داده‌ی ابری روی دستگاه اعمال شد و اپ دوباره ساخته می‌شود.
  Future<bool> _reconcile(String uid) async {
    // 👤 داده‌ی روی گوشی مالِ حسابِ دیگری است → قبل از هر همگام‌سازی جدا شود
    final sp = _sp;
    if (AccountVault.needsSwitch(sp, uid)) {
      AppRestarter.restartWith(() => AccountVault.switchTo(sp, uid));
      return true;
    }

    final c = _client!;
    // 📉 فقط سرتیترِ ردیف‌ها؛ خودِ داده (value) فقط وقتی لازم باشد دانلود می‌شود
    final rows = await c
        .from(_kTable)
        .select('key,updated_at')
        .eq('user_id', uid);
    Map<String, dynamic>? dataRow;
    Map<String, dynamic>? packsRow;
    for (final r in (rows as List)) {
      if (r is! Map) continue;
      if (r['key'] == 'data') dataRow = Map<String, dynamic>.from(r);
      if (r['key'] == 'packs') packsRow = Map<String, dynamic>.from(r);
    }

    final meta = _readMeta();
    _deviceId(meta);
    var applied = false;

    if (dataRow != null) {
      final cloudAt = DateTime.tryParse('${dataRow['updated_at']}');
      final lastSync = DateTime.tryParse('${meta['lastSyncAt']}');
      final sameUser = meta['userId'] == uid;
      final cloudNewer = _cloudIsNewer(cloudAt, lastSync);

      if (!sameUser || cloudNewer) {
        // داده‌ی حسابِ دیگر قبلاً جدا شده (AccountVault)؛ اینجا فقط ادغام می‌شود
        // (داده‌ی مهمان یا همین حساب).
        final full = await c
            .from(_kTable)
            .select('value')
            .eq('user_id', uid)
            .eq('key', 'data');
        if ((full as List).isNotEmpty) {
          applied = await _applyData((full.first as Map)['value']);
        }
        meta['lastSyncAt'] = cloudAt?.toUtc().toIso8601String();
        // بعد از ادغام، نسخه‌ی محلی ممکن است از ابر کامل‌تر باشد ← یک‌بار ارسال شود
        meta['lastHash'] = '';
      }
    }
    meta['userId'] = uid;
    await _writeMeta(meta);
    _reconciledFor = uid; // از این لحظه ارسال به ابر مجاز است

    // فهرست مدل‌ها: آنچه در حساب هست ولی روی این دستگاه نیست
    if (packsRow != null) await _computeMissing(uid);

    if (applied) {
      AppRestarter.restart();
      return true;
    }
    await push(force: dataRow == null);
    return false;
  }

  Future<void> _computeMissing(String uid) async {
    if (!NativeBridge.instance.isSupported) return;
    dynamic v;
    try {
      final rows = await _client!
          .from(_kTable)
          .select('value')
          .eq('user_id', uid)
          .eq('key', 'packs');
      if ((rows as List).isNotEmpty) v = (rows.first as Map)['value'];
    } catch (e) {
      debugPrint('CloudSync packs failed: $e');
      return;
    }
    final items = (v is Map && v['items'] is List)
        ? (v['items'] as List).map((e) => e.toString()).toSet()
        : <String>{};
    if (items.isEmpty) return;
    final local = await _localPacks();
    final missing = items
        .difference(local)
        .difference(_readSet(_kDismissed))
        .difference(_readSet(_kDeleted))
        .toList()
      ..sort();
    if (missing.isNotEmpty && !_disposed) {
      _ref.read(missingPacksProvider.notifier).state = missing;
    }
  }

  /// کاربر در دیالوگِ بازیابی «بعداً» زد — دوباره مزاحم نشویم.
  void dismissMissing(List<String> ids) {
    final s = _readSet(_kDismissed)..addAll(ids);
    unawaited(_writeSet(_kDismissed, s));
    _ref.read(missingPacksProvider.notifier).state = const <String>[];
  }

  /// دانلودِ دوبارهٔ مدل‌های حساب روی این دستگاه (تکی‌تکی برای speech/song).
  Future<void> restorePacks(List<String> ids) async {
    _ref.read(missingPacksProvider.notifier).state = const <String>[];
    for (final id in ids) {
      final i = id.indexOf(':');
      if (i <= 0) continue;
      final kind = id.substring(0, i);
      final pid = id.substring(i + 1);
      final ok = await LinLearnBridge.packDownload(kind, pid);
      if (!ok || kind == 'tts') continue;
      await Future<void>.delayed(const Duration(seconds: 2));
      for (var t = 0; t < 900; t++) {
        final st = await LinLearnBridge.packStatus(kind, pid);
        if (st == null || st['downloading'] != true) break;
        await Future<void>.delayed(const Duration(seconds: 2));
      }
    }
    unawaited(push());
  }

  // ───────────────────────── ارسال ─────────────────────────
  /// فقط وقتی داده تغییر کرده باشد آپلود می‌شود. [periodic] = نوبتِ خودکار:
  /// تغییرهای خودبه‌خودی را نادیده می‌گیرد. [urgent] = بدونِ انتظارِ فاصله‌ی کمینه.
  Future<void> push(
      {bool force = false, bool periodic = false, bool urgent = false}) async {
    if (_pushing) return;
    final c = _client;
    final user = c?.auth.currentUser;
    if (c == null || user == null) return;
    if (_reconciledFor != user.id) return; // هنوز تطبیقِ موفق انجام نشده
    _pushing = true;
    try {
      final uid = user.id;
      final meta = _readMeta();
      final deviceId = _deviceId(meta);
      final now = DateTime.now().toUtc().toIso8601String();

      var data = _collectData();
      var h = _fnv1a(jsonEncode(data)).toString();
      final due = periodic
          ? meta['lastMainHash'] != _mainHash(data)
          : meta['lastHash'] != h;
      // ⏳ زمانِ آخرین آپلود روی گوشی ذخیره می‌شود تا با بستن/بازکردنِ اپ دور زده نشود
      final last = meta['lastUploadUid'] == uid
          ? DateTime.tryParse('${meta['lastUploadAt']}')
          : null;
      final since =
          last == null ? null : DateTime.now().toUtc().difference(last);
      final tooSoon =
          since != null && !since.isNegative && since < _kMinUploadGap;
      if (data.isNotEmpty && (force || (due && (urgent || !tooSoon)))) {
        // ۱) اگر بعد از آخرین همگام‌سازیِ ما چیزی در ابر عوض شده (دستگاهِ دیگر یا
        //    بکاپِ قدیمیِ همین دستگاه)، اول ادغام کن؛ بازنویسی نکن.
        final heads = await c
            .from(_kTable)
            .select('updated_at')
            .eq('user_id', uid)
            .eq('key', 'data');
        if ((heads as List).isNotEmpty) {
          final cloudAt =
              DateTime.tryParse('${(heads.first as Map)['updated_at']}');
          final lastSync = DateTime.tryParse('${meta['lastSyncAt']}');
          if (_cloudIsNewer(cloudAt, lastSync)) {
            final full = await c
                .from(_kTable)
                .select('value')
                .eq('user_id', uid)
                .eq('key', 'data');
            if ((full as List).isNotEmpty) {
              final changed = await _applyData((full.first as Map)['value']);
              meta['lastSyncAt'] = cloudAt?.toUtc().toIso8601String();
              meta['lastHash'] = '';
              await _writeMeta(meta);
              if (changed) {
                AppRestarter.restart(); // نمونه‌ی تازه، داده‌ی ادغام‌شده را می‌فرستد
                return;
              }
              data = _collectData();
              h = _fnv1a(jsonEncode(data)).toString();
            }
          }
        }

        // ۲) نسخه‌ی پشتیبانِ ابر (حداکثر هر ۶ ساعت) تا هیچ اتفاقی کل داده را نابود نکند
        await _backupCloud(c, uid, deviceId, now, meta);

        await c.from(_kTable).upsert(<String, dynamic>{
          'user_id': uid,
          'key': 'data',
          'value': await packSyncData(data),
          'device_id': deviceId,
          'updated_at': now,
        }, onConflict: 'user_id,key');
        meta['lastHash'] = h;
        meta['lastMainHash'] = _mainHash(data);
        meta['lastSyncAt'] = now;
        meta['lastUploadAt'] = now;
        meta['lastUploadUid'] = uid;
      }
      meta['userId'] = uid;
      await _writeMeta(meta);

      await _pushPacks(c, uid, deviceId, now, meta);
    } catch (e) {
      debugPrint('CloudSync push failed: $e');
    } finally {
      _pushing = false;
    }
  }

  /// نسخه‌ی قبلیِ ردیفِ «data» را در ردیفِ «data_prev» نگه می‌دارد.
  Future<void> _backupCloud(SupabaseClient c, String uid, String deviceId,
      String now, Map<String, dynamic> meta) async {
    try {
      final last = DateTime.tryParse('${meta['lastBackupAt']}');
      if (last != null &&
          DateTime.now().toUtc().difference(last) < const Duration(hours: 6)) {
        return;
      }
      // کپی داخلِ دیتابیس (supabase/backup_user_sync.sql)؛ بدونِ دانلود
      try {
        final done = await c.rpc('backup_user_sync', params: {'p_device': deviceId});
        if (done == true) meta['lastBackupAt'] = now;
        return;
      } catch (_) {
        // تابع هنوز ساخته نشده → روشِ قبلی
      }
      final rows = await c
          .from(_kTable)
          .select('value')
          .eq('user_id', uid)
          .eq('key', 'data');
      if ((rows as List).isEmpty) return;
      final v = (rows.first as Map)['value'];
      if (v is! Map || jsonEncode(v).length < 500) return;
      await c.from(_kTable).upsert(<String, dynamic>{
        'user_id': uid,
        'key': 'data_prev',
        'value': v,
        'device_id': deviceId,
        'updated_at': now,
      }, onConflict: 'user_id,key');
      meta['lastBackupAt'] = now;
    } catch (_) {}
  }

  Future<void> _pushPacks(SupabaseClient c, String uid, String deviceId,
      String now, Map<String, dynamic> meta) async {
    if (!NativeBridge.instance.isSupported) return;
    final local = await _localPacks();
    final deleted = _readSet(_kDeleted)..removeWhere(local.contains);
    // فهرستِ مدل‌ها روی گوشی عوض نشده ← هیچ درخواستی به سرور نرود
    final sig = _fnv1a('$uid|${(local.toList()..sort()).join(',')}'
            '|${(deleted.toList()..sort()).join(',')}')
        .toString();
    if (meta['packsHash'] == sig) return;
    Future<void> remember() async {
      meta['packsHash'] = sig;
      await _writeMeta(meta);
    }


    final rows = await c
        .from(_kTable)
        .select('value')
        .eq('user_id', uid)
        .eq('key', 'packs');
    var cloud = <String>{};
    if ((rows as List).isNotEmpty) {
      final v = (rows.first as Map)['value'];
      if (v is Map && v['items'] is List) {
        cloud = (v['items'] as List).map((e) => e.toString()).toSet();
      }
    }
    final next = <String>{...cloud, ...local}..removeAll(deleted);
    if (next.length == cloud.length && next.containsAll(cloud)) {
      if (deleted.isNotEmpty) await _writeSet(_kDeleted, <String>{});
      await remember();
      return;
    }
    final sorted = next.toList()..sort();
    await c.from(_kTable).upsert(<String, dynamic>{
      'user_id': uid,
      'key': 'packs',
      'value': <String, dynamic>{'items': sorted},
      'device_id': deviceId,
      'updated_at': now,
    }, onConflict: 'user_id,key');
    await _writeSet(_kDeleted, <String>{});
    await remember();
  }
}

final cloudSyncProvider = Provider<CloudSync>((ref) {
  final s = CloudSync(ref);
  ref.onDispose(s.dispose);
  // فقط «افزوده‌شدنِ» مورد؛ ویرایش، ستاره و حذف تغییرِ جزئی‌اند
  bool added(Iterable<String>? before, Iterable<String> after) =>
      before != null && !before.toSet().containsAll(after);
  ref.listen(storyLibraryProvider, (prev, next) {
    if (added(prev?.map((e) => e.id), next.map((e) => e.id))) s.noteNewItem();
  });
  ref.listen(grammarNotesProvider, (prev, next) {
    if (added(prev?.map((e) => e.id), next.map((e) => e.id))) s.noteNewItem();
  });
  return s;
});
