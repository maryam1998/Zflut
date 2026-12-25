// ⚙️ تنظیماتِ قابل‌تغییر از بک‌اند (فعلاً آینه‌ی دانلودِ مدل‌ها). آخرین مقدار روی گوشی می‌ماند،
// پس آفلاین هم کار می‌کند. بخشِ جاوا همین کلید را می‌خواند (Mirrors.java).
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/backend_config.dart' show kBackendBaseUrl;

class RemoteConfig {
  RemoteConfig._();

  // پیشوندِ zflut-auth- از همگام‌سازیِ ابری مستثناست
  static const String _kMirrors = 'zflut-auth-mirrors-v1';

  static Future<void> refresh(SharedPreferences prefs) async {
    try {
      final res = await Dio().get<dynamic>(
        '$kBackendBaseUrl/v1/config',
        options: Options(
          sendTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
          validateStatus: (_) => true,
        ),
      );
      final d = res.data;
      if (res.statusCode == 200 && d is Map && d['model_mirrors'] is Map) {
        await prefs.setString(_kMirrors, jsonEncode(d['model_mirrors']));
      }
    } catch (e) {
      debugPrint('RemoteConfig: $e');
    }
  }
}
