// 🔄 همگام‌سازی از طریقِ /v1/sync بک‌اندِ خودمان (بدونِ وابستگی به ارائه‌دهنده).
import 'package:dio/dio.dart';

import '../config/backend_config.dart' show kBackendBaseUrl;
import 'backend_auth.dart';

class BackendSync {
  BackendSync._();
  static final BackendSync instance = BackendSync._();

  final Dio _dio = Dio(BaseOptions(
    baseUrl: '$kBackendBaseUrl/v1',
    connectTimeout: const Duration(seconds: 15),
    sendTimeout: const Duration(seconds: 60),
    receiveTimeout: const Duration(seconds: 60),
    validateStatus: (_) => true,
  ));

  BackendAuth get auth => BackendAuth.instance;

  Future<dynamic> _call(String method, String path,
      {Map<String, dynamic>? query, Object? data}) async {
    var session = await auth.freshSession();
    for (var attempt = 0;; attempt++) {
      if (session == null) throw AuthException('login required', status: 401);
      final res = await _dio.request<dynamic>(path,
          queryParameters: query,
          data: data,
          options: Options(method: method, headers: {
            'Authorization': 'Bearer ${session.accessToken}',
          }));
      if (res.statusCode == 200) return res.data;
      if (res.statusCode == 401 && attempt == 0) {
        session = await auth.freshSession(force: true);
        continue;
      }
      // خطا حتماً پرتاب می‌شود تا CloudSync چیزی را «ارسال‌شده» حساب نکند
      throw AuthException('sync HTTP ${res.statusCode}',
          status: res.statusCode ?? 0);
    }
  }

  List<dynamic> _rows(dynamic d) {
    if (d is List) return d;
    throw AuthException('sync: bad response');
  }

  /// سرتیترِ ردیف‌ها: key و updated_at
  Future<List<dynamic>> heads() async => _rows(await _call('GET', '/sync'));

  /// صفر یا یک ردیف
  Future<List<dynamic>> get(String key) async =>
      _rows(await _call('GET', '/sync/$key'));

  Future<void> put(String key, Object value, String deviceId, String updatedAt) =>
      _call('POST', '/sync/$key',
          query: {'device_id': deviceId, 'updated_at': updatedAt}, data: value);

  Future<bool> backup(String deviceId) async {
    final d = await _call('POST', '/sync/backup', data: {'device_id': deviceId});
    return d is Map && d['done'] == true;
  }
}
