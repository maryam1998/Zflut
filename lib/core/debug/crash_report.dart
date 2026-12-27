// 💥 جمع‌آوری خطاهای برنامه و ارسال به Worker (/api/crash). بدونِ شناسه‌ی کاربر.
// هیچ‌جای اپ منتظرش نمی‌ماند و خودش هرگز خطا پرتاب نمی‌کند.
import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../auth/worker_auth.dart';
import '../tts/tts_config.dart';

class CrashReport {
  CrashReport._();

  // پیشوندِ zflut-auth- از همگام‌سازیِ ابری مستثناست
  static const String _kQueue = 'zflut-auth-crash-queue';
  static const int _max = 20;

  static final List<Map<String, dynamic>> _q = [];
  static final Set<String> _seen = {};
  static SharedPreferences? _prefs;
  static bool _sending = false;

  static void start(SharedPreferences prefs) {
    if (_prefs != null) return;
    _prefs = prefs;
    try {
      final old = jsonDecode(prefs.getString(_kQueue) ?? '[]') as List;
      for (final e in old) {
        if (_q.length < _max) _q.add(Map<String, dynamic>.from(e as Map));
      }
    } catch (_) {}
    _save();
    Timer.periodic(const Duration(seconds: 60), (_) => unawaited(_flush()));
  }

  static void record(Object error, StackTrace? stack) {
    try {
      final message = _clean('$error', 300);
      final trace = _clean('${stack ?? ''}', 2000);
      // هر خطا در هر اجرا فقط یک بار
      if (_q.length >= _max || _seen.length >= 50 || !_seen.add(message)) return;
      _q.add({
        'm': message,
        's': trace,
        'p': kIsWeb ? 'web' : defaultTargetPlatform.name,
      });
      _save();
    } catch (_) {}
  }

  static String _clean(String s, int max) {
    final t = s
        .replaceAll(RegExp(r'[\w.+-]+@[\w-]+\.[\w.]+'), '[email]')
        .replaceAll(RegExp(r'eyJ[\w-]+\.[\w-]+\.[\w-]+'), '[token]')
        .replaceAll(RegExp(r'\?[^\s)]+'), '?[query]');
    return t.length > max ? t.substring(0, max) : t;
  }

  static void _save() {
    try {
      unawaited(_prefs?.setString(_kQueue, jsonEncode(_q)));
    } catch (_) {}
  }

  static Future<void> _flush() async {
    if (_sending || _q.isEmpty || WorkerAuth.headers.isEmpty) return;
    _sending = true;
    try {
      final part = _q.take(10).toList();
      final r = await Dio().post<dynamic>(
        '${TtsConfig.backendUrl}/api/crash',
        data: {'errors': part},
        options: Options(
          contentType: 'application/json',
          headers: WorkerAuth.headers,
          sendTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
          validateStatus: (_) => true,
        ),
      );
      if (r.statusCode == 200 || r.statusCode == 400) {
        _q.removeRange(0, part.length);
        _save();
      }
    } catch (_) {
    } finally {
      _sending = false;
    }
  }
}
