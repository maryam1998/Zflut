import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';

import '../config/backend_config.dart';

/// 🔁 بازگشتِ خودکار از دامنه‌ی اصلی به workers.dev (فقط موبایل).
/// کدِ اپ همچنان [kBackendBaseUrl] را می‌سازد؛ فقط در لایه‌ی شبکه میزبان عوض می‌شود.
/// همتای جاوا: BackendFailover.java (هر دو کلیدِ backend_active را می‌خوانند).
/// ⚠️ هیچ POSTی اینجا دوباره فرستاده نمی‌شود.
const String _kFallbackUrl =
    'https://phrasebook-api.phrasebookapp.workers.dev';
const String _kActive = 'backend_active'; // 'fallback' | 'primary'
const String _kSince = 'backend_since';

/// فقط این GETهای بی‌اثر، آن هم وقتی اتصال برقرار نشده، یک بار دوباره امتحان می‌شوند.
const Set<String> _safeGets = {
  '/v1/config',
  '/api/plans',
  '/api/ads',
  '/api/promo',
  '/api/community/ver',
  '/api/usage',
};

void installBackendFailover(SharedPreferences prefs) {
  final primary = Uri.parse(kBackendBaseUrl);
  final fallback = Uri.parse(_kFallbackUrl);
  if (primary.host == fallback.host) return; // آدرسِ پیش‌فرضِ فعلی: غیرفعال
  final state = _State(prefs, primary, fallback);
  HttpOverrides.global = _FailoverOverrides(state);
}

class _FailoverOverrides extends HttpOverrides {
  _FailoverOverrides(this.state);
  final _State state;

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    // پروب با کلاینتِ خام (بدونِ همین لایه)
    state.probeClient ??= super.createHttpClient(null)
      ..connectionTimeout = const Duration(seconds: 5);
    state.recoverIfDue();
    return _FailoverClient(super.createHttpClient(context), state);
  }
}

class _State {
  _State(this.prefs, this.primary, this.fallback);
  final SharedPreferences prefs;
  final Uri primary;
  final Uri fallback;
  HttpClient? probeClient;
  Future<void>? _running;
  DateTime _lastCheck = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime lastOk = DateTime.fromMillisecondsSinceEpoch(0);
  bool _recovering = false;

  bool get onFallback => prefs.getString(_kActive) == 'fallback';

  Uri route(Uri url) => onFallback
      ? url.replace(host: fallback.host, port: fallback.port)
      : url;

  Future<void> _use(bool useFallback) async {
    await prefs.setString(_kActive, useFallback ? 'fallback' : 'primary');
    await prefs.setInt(_kSince, DateTime.now().millisecondsSinceEpoch);
  }

  Future<bool> _healthy(Uri base) async {
    Future<bool> probe() async {
      final req = await probeClient!.getUrl(base.replace(path: '/health'));
      final res = await req.close();
      final body = await res.transform(utf8.decoder).join();
      final json = jsonDecode(body);
      return res.statusCode == 200 && json is Map && json['ok'] == true;
    }

    try {
      return await probe().timeout(const Duration(seconds: 6));
    } catch (_) {
      return false;
    }
  }

  /// فقط وقتی آدرسِ فعال خراب و دیگری سالم است جابه‌جا می‌شود
  /// (قطع بودنِ اینترنتِ گوشی باعثِ جابه‌جایی نمی‌شود).
  Future<void> check() {
    final running = _running;
    if (running != null) return running;
    if (DateTime.now().difference(_lastCheck) < const Duration(seconds: 30)) {
      return Future<void>.value();
    }
    return _running = _check().whenComplete(() {
      _lastCheck = DateTime.now();
      _running = null;
    });
  }

  Future<void> _check() async {
    try {
      await prefs.reload(); // شاید بخشِ جاوا آدرس را عوض کرده باشد
      final ok = await Future.wait([_healthy(primary), _healthy(fallback)]);
      final useFallback = onFallback;
      if (!useFallback && !ok[0] && ok[1]) {
        await _use(true);
      } else if (useFallback && !ok[1] && ok[0]) {
        await _use(false);
      }
      if (ok[onFallback ? 1 : 0]) lastOk = DateTime.now();
    } catch (_) {}
  }

  /// بعد از ۶ ساعت روی پشتیبان، دامنه‌ی اصلی دوباره امتحان می‌شود.
  void recoverIfDue() {
    final since = prefs.getInt(_kSince) ?? 0;
    final age = DateTime.now().millisecondsSinceEpoch - since;
    if (_recovering || !onFallback || age < 6 * 3600 * 1000) return;
    _recovering = true;
    unawaited(() async {
      try {
        await _use(!await _healthy(primary));
      } finally {
        _recovering = false;
      }
    }());
  }
}

class _FailoverClient implements HttpClient {
  _FailoverClient(this._inner, this._state);
  final HttpClient _inner;
  final _State _state;

  static bool _sensitive(String path) =>
      path.startsWith('/api/iap/') ||
      path.startsWith('/v1/auth/') ||
      path.startsWith('/api/account/');

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async {
    if (url.host != _state.primary.host) return _inner.openUrl(method, url);
    // قبل از عملیاتِ حساس، اگر اتصال اخیراً تأیید نشده، اول آدرس بررسی شود
    if (_sensitive(url.path) &&
        DateTime.now().difference(_state.lastOk) >
            const Duration(minutes: 10)) {
      await _state.check();
    }
    final target = _state.route(url);
    final slow = Timer(const Duration(seconds: 12), () {
      unawaited(_state.check());
    });
    try {
      return _observe(await _inner.openUrl(method, target));
    } catch (_) {
      if (method.toUpperCase() == 'GET' && _safeGets.contains(url.path)) {
        await _state.check();
        final other = _state.route(url);
        if (other.host != target.host) {
          return _observe(await _inner.openUrl(method, other));
        }
      } else {
        unawaited(_state.check());
      }
      rethrow;
    } finally {
      slow.cancel();
    }
  }

  HttpClientRequest _observe(HttpClientRequest request) {
    final slow = Timer(const Duration(seconds: 25), () {
      unawaited(_state.check());
    });
    request.done.then<void>((_) {
      slow.cancel();
      _state.lastOk = DateTime.now();
    }, onError: (Object _) {
      slow.cancel();
      unawaited(_state.check());
    });
    return request;
  }

  @override
  Future<HttpClientRequest> getUrl(Uri url) => openUrl('GET', url);
  @override
  Future<HttpClientRequest> postUrl(Uri url) => openUrl('POST', url);
  @override
  Future<HttpClientRequest> putUrl(Uri url) => openUrl('PUT', url);
  @override
  Future<HttpClientRequest> deleteUrl(Uri url) => openUrl('DELETE', url);
  @override
  Future<HttpClientRequest> patchUrl(Uri url) => openUrl('PATCH', url);
  @override
  Future<HttpClientRequest> headUrl(Uri url) => openUrl('HEAD', url);

  @override
  Future<HttpClientRequest> open(
          String method, String host, int port, String path) =>
      _inner.open(method, host, port, path);
  @override
  Future<HttpClientRequest> get(String host, int port, String path) =>
      _inner.get(host, port, path);
  @override
  Future<HttpClientRequest> post(String host, int port, String path) =>
      _inner.post(host, port, path);
  @override
  Future<HttpClientRequest> put(String host, int port, String path) =>
      _inner.put(host, port, path);
  @override
  Future<HttpClientRequest> delete(String host, int port, String path) =>
      _inner.delete(host, port, path);
  @override
  Future<HttpClientRequest> patch(String host, int port, String path) =>
      _inner.patch(host, port, path);
  @override
  Future<HttpClientRequest> head(String host, int port, String path) =>
      _inner.head(host, port, path);

  @override
  Duration get idleTimeout => _inner.idleTimeout;
  @override
  set idleTimeout(Duration value) => _inner.idleTimeout = value;
  @override
  Duration? get connectionTimeout => _inner.connectionTimeout;
  @override
  set connectionTimeout(Duration? value) => _inner.connectionTimeout = value;
  @override
  int? get maxConnectionsPerHost => _inner.maxConnectionsPerHost;
  @override
  set maxConnectionsPerHost(int? value) => _inner.maxConnectionsPerHost = value;
  @override
  bool get autoUncompress => _inner.autoUncompress;
  @override
  set autoUncompress(bool value) => _inner.autoUncompress = value;
  @override
  String? get userAgent => _inner.userAgent;
  @override
  set userAgent(String? value) => _inner.userAgent = value;

  @override
  set authenticate(
          Future<bool> Function(Uri url, String scheme, String? realm)? f) =>
      _inner.authenticate = f;
  @override
  set connectionFactory(
          Future<ConnectionTask<Socket>> Function(
                  Uri url, String? proxyHost, int? proxyPort)?
              f) =>
      _inner.connectionFactory = f;
  @override
  set findProxy(String Function(Uri url)? f) => _inner.findProxy = f;
  @override
  set authenticateProxy(
          Future<bool> Function(
                  String host, int port, String scheme, String? realm)?
              f) =>
      _inner.authenticateProxy = f;
  @override
  set badCertificateCallback(
          bool Function(X509Certificate cert, String host, int port)?
              callback) =>
      _inner.badCertificateCallback = callback;
  @override
  set keyLog(Function(String line)? callback) => _inner.keyLog = callback;

  @override
  void addCredentials(
          Uri url, String realm, HttpClientCredentials credentials) =>
      _inner.addCredentials(url, realm, credentials);
  @override
  void addProxyCredentials(String host, int port, String realm,
          HttpClientCredentials credentials) =>
      _inner.addProxyCredentials(host, port, realm, credentials);
  @override
  void close({bool force = false}) => _inner.close(force: force);
}
