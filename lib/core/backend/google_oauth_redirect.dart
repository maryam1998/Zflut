// ⚠️ تنها استثنای «همه‌چیز از API خودمان»: OAuth گوگل با redirect (وب، یا بیلدِ بدونِ
// GOOGLE_WEB_CLIENT_ID) مستقیم با Supabase انجام می‌شود، چون مرورگر باید به آدرسِ خودِ آن برود.
// ورودِ بومیِ گوگل در اندروید (idToken) از Worker رد می‌شود و به این فایل نیاز ندارد.
// بعد از مهاجرت به سرورِ دیگر، این فایل باید با OAuth سرورِ جدید جایگزین شود.
import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import 'backend_auth.dart';

class GoogleOAuthRedirect {
  GoogleOAuthRedirect._();

  static const String url = String.fromEnvironment('SUPABASE_URL');
  static const String _anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  static const String _clientId =
      String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');

  static Future<void>? _started;
  static bool _adopting = false;

  /// هنگامِ باز شدنِ اپ: فقط اگر ممکن است در حالِ برگشت از گوگل باشیم.
  static Future<void> resumeIfNeeded() async {
    final needed =
        kIsWeb ? Uri.base.queryParameters.containsKey('code') : _clientId.isEmpty;
    if (!needed) return;
    try {
      await _start();
    } catch (e) {
      debugPrint('GoogleOAuthRedirect: $e');
    }
  }

  static Future<bool> signIn(String redirectTo) async {
    await _start();
    return sb.Supabase.instance.client.auth
        .signInWithOAuth(sb.OAuthProvider.google, redirectTo: redirectTo);
  }

  static Future<void> _start() => _started ??= _init();

  static Future<void> _init() async {
    if (url.isEmpty || _anonKey.isEmpty) {
      throw AuthException('Google redirect sign-in is not configured');
    }
    // SDK چیزی ذخیره و تمدید نمی‌کند؛ نشست فقط در BackendAuth است
    await sb.Supabase.initialize(
      url: url,
      anonKey: _anonKey,
      authOptions: const sb.FlutterAuthClientOptions(
        localStorage: sb.EmptyLocalStorage(),
        autoRefreshToken: false,
      ),
    );
    sb.Supabase.instance.client.auth.onAuthStateChange.listen((s) async {
      final token = s.session?.refreshToken;
      if (token == null || _adopting) return;
      if (s.event != sb.AuthChangeEvent.signedIn &&
          s.event != sb.AuthChangeEvent.initialSession) {
        return;
      }
      _adopting = true;
      try {
        await BackendAuth.instance.adoptRefreshToken(token);
      } catch (e) {
        debugPrint('GoogleOAuthRedirect adopt: $e');
      } finally {
        _adopting = false;
      }
    }, onError: (Object _) {});
  }
}
