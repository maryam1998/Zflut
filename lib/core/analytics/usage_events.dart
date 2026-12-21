// 📈 ثبتِ رویدادهای استفاده از امکانات اپ (برای پنلِ All Ling One Admin).
//
//  • فقط «ثبت»؛ هیچ‌جای اپ منتظرش نمی‌ماند و هرگز خطا پرتاب نمی‌کند.
//  • رویدادها در صفِ حافظه جمع می‌شوند و دسته‌ای (حداکثر ۵۰تایی) هر ۴۵ ثانیه، هنگامِ پرشدنِ صف یا وقتی اپ به
//    پس‌زمینه می‌رود به Worker (`/api/events`) فرستاده می‌شوند. اگر شبکه/ورود نبود، صف می‌ماند (حداکثر ۳۰۰ تا،
//    در SharedPreferences هم ذخیره می‌شود تا با بسته‌شدنِ اپ از بین نرود).
//  • هر رویداد شناسه‌ی یکتا دارد؛ ارسالِ دوباره (retry) در سرور تکراری شمرده نمی‌شود. همچنین یک بخشِ یکسان
//    در کمتر از ۳ ثانیه دوباره ثبت نمی‌شود (پرشِ پشتِ‌هم‌ِ تب‌ها).
//  • بخش‌هایی که خودِ Worker می‌بیند (AI، ترجمه، ترجمه‌ی زنده، ذره‌بین، زیرنویس یوتیوب، تماس…) اینجا ثبت نمی‌شوند
//    تا دوبار شمرده نشوند؛ فقط بخش‌های سمتِ گوشی (باز شدنِ تب‌ها و …).
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../auth/worker_auth.dart';
import '../tts/tts_config.dart';
import 'conv_turns.dart';

class UsageEvents with WidgetsBindingObserver {
  UsageEvents._();
  static final UsageEvents instance = UsageEvents._();

  static const String _kQueue = 'zflut-usage-events-v1';
  static const int _maxQueue = 300;
  static const int _batch = 50;

  final List<Map<String, dynamic>> _q = [];
  final Map<String, int> _lastAt = {};
  final math.Random _rnd = math.Random.secure();
  Timer? _timer;
  bool _inited = false;
  bool _sending = false;
  SharedPreferences? _prefs;

  final Dio _dio = Dio(BaseOptions(
    baseUrl: TtsConfig.backendUrl,
    connectTimeout: const Duration(seconds: 8),
    receiveTimeout: const Duration(seconds: 10),
    sendTimeout: const Duration(seconds: 10),
    validateStatus: (_) => true,
  ));

  String _newId() {
    const a = 'abcdefghijklmnopqrstuvwxyz0123456789';
    final t = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    return t + List.generate(8, (_) => a[_rnd.nextInt(a.length)]).join();
  }

  Future<void> _init() async {
    if (_inited) return;
    _inited = true;
    try {
      _prefs = await SharedPreferences.getInstance();
      final raw = _prefs!.getString(_kQueue);
      if (raw != null && raw.isNotEmpty) {
        final l = jsonDecode(raw);
        if (l is List) {
          // رویدادهای ذخیره‌شده قدیمی‌ترند → ابتدای صف (تا سرریز، قدیمی‌ترها را حذف کند)
          _q.insertAll(0, [
            for (final e in l)
              if (e is Map) Map<String, dynamic>.from(e),
          ]);
          if (_q.length > _maxQueue) _q.removeRange(0, _q.length - _maxQueue);
        }
      }
      WidgetsBinding.instance.addObserver(this);
      _timer = Timer.periodic(const Duration(seconds: 45), (_) => flush());
    } catch (_) {}
  }

  /// ثبتِ یک استفاده. [feature]: نامِ بخش (حروفِ کوچکِ انگلیسی/عدد/_)، [op]: نوعِ عملیات.
  static void record(String feature, {String op = 'open', bool ok = true}) {
    try {
      instance._record(feature, op, ok);
    } catch (_) {}
  }

  static String newId() => instance._newId();

  /// 💬 یک پاسخِ موفقِ AI که به کاربر رسید (بدونِ هیچ متنی). بدونِ فاصله‌گذاریِ ۳ ثانیه‌ای؛
  /// سرور با replyId و turnId تکراری‌ها را نادیده می‌گیرد. [mode]: chat | videocall
  static void recordConv({
    required String mode,
    required String sessionId,
    required String turnId,
    required String replyId,
    required bool isNewTurn,
  }) {
    try {
      final uid = _userId();
      instance._add({
        if (uid != null) 'a': uid,
        'id': replyId, 'f': mode, 'op': 'conv', 's': sessionId, 'u': turnId,
        'n': isNewTurn ? 1 : 0, 't': DateTime.now().millisecondsSinceEpoch,
      });
    } catch (_) {}
  }

  static String? _userId() {
    try {
      return Supabase.instance.client.auth.currentUser?.id;
    } catch (_) {
      return null;
    }
  }

  void _record(String feature, String op, bool ok) {
    final f = feature.toLowerCase().replaceAll(RegExp(r'[^a-z0-9_]'), '_');
    if (f.isEmpty || f.length > 32) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    final k = '$f|$op';
    final last = _lastAt[k];
    if (last != null && now - last < 3000) return; // پرشِ پشتِ‌هم
    _lastAt[k] = now;
    _add({'id': _newId(), 'f': f, 'op': op, 'ok': ok, 't': now});
  }

  void _add(Map<String, dynamic> event) {
    _q.add(event);
    if (_q.length > _maxQueue) _q.removeRange(0, _q.length - _maxQueue);
    unawaited(_init().then((_) {
      _save();
      if (_q.length >= 20) flush();
    }));
  }

  void _save() {
    try {
      _prefs?.setString(_kQueue, jsonEncode(_q));
    } catch (_) {}
  }

  Future<void> flush() async {
    if (_sending || _q.isEmpty) return;
    if (WorkerAuth.headers.isEmpty) return; // هنوز وارد نشده؛ صف می‌ماند
    _sending = true;
    try {
      while (_q.isNotEmpty) {
        final part = nextEventBatch(_q, _userId(), _batch);
        if (part.isEmpty) break;
        final r = await _dio.post<dynamic>(
          '/api/events',
          data: {'events': part},
          options: Options(contentType: 'application/json', headers: WorkerAuth.headers),
        );
        final code = r.statusCode ?? 0;
        // موفق، یا خطای دائمی (۴۰۰) → از صف حذف؛ ۴۰۱/۵۰۰/شبکه → برای بعد می‌ماند
        if (code == 200 || code == 400) {
          removeSentEvents(_q, part);
          _save();
        } else {
          break;
        }
        if (part.length < _batch) break;
      }
    } catch (_) {
      // شبکه نیست؛ صف می‌ماند
    } finally {
      _sending = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      _save();
      unawaited(flush());
    }
  }
}
