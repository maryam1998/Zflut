// 🔌 لایه‌ی ورودِ اپ. فقط با قراردادِ /v1/auth بک‌اندِ خودمان حرف می‌زند (docs/MIGRATION.md)،
// پس عوض‌کردنِ Supabase با سرورِ دیگر نیازی به تغییرِ اپ ندارد.
// تنها استثنا: OAuth گوگل با redirect (google_oauth_redirect.dart).
import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/backend_config.dart' show kBackendBaseUrl;
import 'legacy_session_stub.dart'
    if (dart.library.html) 'legacy_session_web.dart';

class AuthException implements Exception {
  final String message;
  final String code;
  final int status;
  AuthException(this.message, {this.code = '', this.status = 0});
  @override
  String toString() => message;
}

/// خطای گذرا (شبکه / سرور). نشستِ کاربر در این حالت هرگز پاک نمی‌شود.
class AuthRetryableException extends AuthException {
  AuthRetryableException(super.message, {super.code, super.status});
}

class User {
  final String id;
  final String? email;
  final Map<String, dynamic>? userMetadata;
  User({required this.id, this.email, this.userMetadata});

  static User? fromJson(dynamic j) {
    if (j is! Map || j['id'] is! String) return null;
    final m = j['user_metadata'];
    return User(
      id: j['id'] as String,
      email: j['email'] as String?,
      userMetadata: m is Map ? Map<String, dynamic>.from(m) : null,
    );
  }

  Map<String, dynamic> toJson() =>
      {'id': id, 'email': email, 'user_metadata': userMetadata};
}

class Session {
  final String accessToken;
  final String refreshToken;
  final int expiresAt; // ثانیه
  final User user;
  Session(this.accessToken, this.refreshToken, this.expiresAt, this.user);

  static Session? fromJson(dynamic j, [dynamic userJson]) {
    if (j is! Map) return null;
    final access = j['access_token'];
    final refresh = j['refresh_token'];
    final user = User.fromJson(userJson ?? j['user']);
    if (access is! String || refresh is! String || user == null) return null;
    final exp = (j['expires_at'] as num?)?.toInt() ?? _jwtExp(access);
    return Session(access, refresh, exp, user);
  }

  static int _jwtExp(String jwt) {
    try {
      final p = jsonDecode(utf8.decode(
          base64Url.decode(base64Url.normalize(jwt.split('.')[1]))));
      return (p['exp'] as num).toInt();
    } catch (_) {
      return 0;
    }
  }

  Map<String, dynamic> toJson() => {
        'access_token': accessToken,
        'refresh_token': refreshToken,
        'expires_at': expiresAt,
        'user': user.toJson(),
      };
}

enum AuthChangeEvent { initialSession, signedIn, signedOut, tokenRefreshed }

enum SignOutScope { local, global }

class AuthState {
  final AuthChangeEvent event;
  final Session? session;
  AuthState(this.event, this.session);
}

class AuthResponse {
  final Session? session;
  final User? user;
  AuthResponse(this.session, this.user);
}

class BackendAuth {
  BackendAuth._();
  static final BackendAuth instance = BackendAuth._();

  // پیشوندِ zflut-auth- از همگام‌سازیِ ابری و DurableStore مستثناست
  static const String _kSession = 'zflut-auth-session-v2';
  static const String _kMigrated = 'zflut-auth-migrated-v2';
  // فقط وقتی سرور صریحاً بگوید توکن باطل است کاربر خارج می‌شود
  static const Set<String> _deadCodes = {
    'refresh_token_not_found',
    'refresh_token_already_used',
    'session_not_found',
    'session_expired',
    'user_banned',
    'user_not_found',
    'invalid_grant',
  };

  final Dio _dio = Dio(BaseOptions(
    baseUrl: '$kBackendBaseUrl/v1/auth',
    connectTimeout: const Duration(seconds: 15),
    sendTimeout: const Duration(seconds: 20),
    receiveTimeout: const Duration(seconds: 20),
    validateStatus: (_) => true,
  ));

  SharedPreferences? _prefs;
  Session? _session;
  Timer? _timer;
  Future<void>? _refreshing;
  int _generation = 0;
  final StreamController<AuthState> _events =
      StreamController<AuthState>.broadcast();

  Session? get currentSession => _session;
  User? get currentUser => _session?.user;

  Stream<AuthState> get onAuthStateChange => Stream<AuthState>.multi((c) {
        c.add(AuthState(AuthChangeEvent.initialSession, _session));
        final sub = _events.stream.listen(c.add);
        c.onCancel = sub.cancel;
      });

  /// بدونِ هیچ درخواستِ شبکه: اپ آفلاین هم با همان حساب باز می‌شود.
  Future<void> init(SharedPreferences prefs, {String legacyUrl = ''}) async {
    _prefs = prefs;
    _session = _decode(prefs.getString(_kSession));
    if (prefs.getBool(_kMigrated) != true) await _migrate(prefs, legacyUrl);
    _timer ??= Timer.periodic(const Duration(seconds: 30), (_) {
      unawaited(freshSession());
    });
    unawaited(freshSession());
  }

  Session? _decode(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      var j = jsonDecode(raw);
      if (j is Map && j['currentSession'] is Map) j = j['currentSession'];
      return Session.fromJson(j);
    } catch (_) {
      return null;
    }
  }

  /// انتقالِ نشستِ نسخه‌ی قبلیِ اپ (SDK سوپابیس) تا کاربر از حساب خارج نشود. فقط یک بار.
  Future<void> _migrate(SharedPreferences prefs, String legacyUrl) async {
    try {
      final old = readLegacySessions(prefs); // کلید → مقدار
      final host = Uri.tryParse(legacyUrl)?.host ?? '';
      final preferred = 'sb-${host.split('.').first}-auth-token';
      final raw = old[preferred] ??
          (old.values.isEmpty ? null : old.values.first);
      final s = _decode(raw);
      if (_session == null && s != null) {
        _session = s;
        await prefs.setString(_kSession, jsonEncode(s.toJson()));
      }
      await prefs.setBool(_kMigrated, true);
      for (final k in old.keys) {
        await removeLegacySession(prefs, k);
      }
    } catch (_) {
      // دفعه‌ی بعد دوباره تلاش می‌شود
    }
  }

  Future<void> _store(Session s, AuthChangeEvent event) async {
    _session = s;
    await _prefs?.setString(_kSession, jsonEncode(s.toJson()));
    _events.add(AuthState(event, s));
  }

  Future<void> _drop() async {
    _generation++;
    if (_session == null) return;
    _session = null;
    await _prefs?.remove(_kSession);
    _events.add(AuthState(AuthChangeEvent.signedOut, null));
  }

  Future<Map<String, dynamic>> _call(String path,
      {Object? data, String? token, String method = 'POST'}) async {
    final Response<dynamic> res;
    try {
      res = await _dio.request<dynamic>(path,
          data: data,
          options: Options(method: method, headers: {
            if (token != null) 'Authorization': 'Bearer $token',
          }));
    } on DioException catch (e) {
      throw AuthRetryableException('network: ${e.message}');
    }
    final d = res.data;
    final status = res.statusCode ?? 0;
    if (status == 200 && d is Map) return Map<String, dynamic>.from(d);
    final err = d is Map && d['error'] is Map ? d['error'] as Map : const {};
    final message = '${err['message'] ?? 'HTTP $status'}';
    final code = '${err['code'] ?? ''}';
    if (status >= 500 || status == 429) {
      throw AuthRetryableException(message, code: code, status: status);
    }
    throw AuthException(message, code: code, status: status);
  }

  Future<AuthResponse> _sessionCall(String path, Object data) async {
    final j = await _call(path, data: data);
    final s = Session.fromJson(j['session'], j['user']);
    if (s != null) {
      _generation++;
      await _store(s, AuthChangeEvent.signedIn);
    }
    return AuthResponse(s, User.fromJson(j['user']));
  }

  Future<AuthResponse> signInWithPassword(
          {required String email, required String password}) =>
      _sessionCall('/password', {'email': email, 'password': password});

  Future<AuthResponse> signUp(
          {required String email,
          required String password,
          Map<String, dynamic>? data}) =>
      _sessionCall('/signup', {
        'email': email,
        'password': password,
        if (data?['name'] != null) 'name': data!['name'],
      });

  Future<AuthResponse> signInWithIdToken(
          {required String idToken, String? accessToken}) =>
      _sessionCall('/google', {
        'id_token': idToken,
        if (accessToken != null) 'access_token': accessToken,
      });

  Future<void> signInWithOtp({required String email}) async {
    await _call('/otp', data: {'email': email});
  }

  Future<AuthResponse> verifyOTP(
          {required String email, required String token}) =>
      _sessionCall('/otp/verify', {'email': email, 'code': token});

  Future<void> resetPasswordForEmail(String email) async {
    await _call('/recover', data: {'email': email});
  }

  /// برای OAuth redirect: توکنِ گرفته‌شده را به نشستِ خودِ اپ تبدیل می‌کند.
  Future<void> adoptRefreshToken(String refreshToken) async {
    await _sessionCall('/refresh', {'refresh_token': refreshToken});
  }

  /// نشستِ معتبر؛ اگر رو به انقضاست تمدید می‌شود. در خطای شبکه همان قبلی برمی‌گردد.
  Future<Session?> freshSession({bool force = false}) async {
    final s = _session;
    if (s == null) return null;
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    if (!force && s.expiresAt - now > 90) return s;
    await (_refreshing ??= _refresh(s).whenComplete(() => _refreshing = null));
    return _session;
  }

  Future<void> _refresh(Session old) async {
    final generation = _generation;
    try {
      final j = await _call('/refresh',
          data: {'refresh_token': old.refreshToken});
      final s = Session.fromJson(j['session'], j['user']);
      // اگر در این فاصله خارج شده یا حسابِ دیگری وارد شده، نتیجه دور ریخته می‌شود
      if (s != null && generation == _generation) {
        await _store(s, AuthChangeEvent.tokenRefreshed);
      }
    } on AuthException catch (e) {
      final dead = _deadCodes.contains(e.code) ||
          e.message.toLowerCase().contains('invalid refresh token');
      if (dead && generation == _generation) await _drop();
    } catch (_) {}
  }

  /// اول محلی خارج می‌شود (آفلاین هم کار می‌کند)، بعد به سرور خبر می‌دهد.
  Future<void> signOut({SignOutScope scope = SignOutScope.local}) async {
    final token = _session?.accessToken;
    await _drop();
    if (token == null) return;
    try {
      await _call('/logout', token: token, data: {'scope': scope.name});
    } catch (_) {}
  }
}
