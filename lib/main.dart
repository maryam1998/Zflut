import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/auth/worker_auth.dart';
import 'core/backend/backend_auth.dart' show BackendAuth;
import 'core/bridge/linlearn_bridge.dart';
import 'core/config/app_config.dart';
import 'core/data/paid_content.dart' show PaidContent;
import 'core/debug/crash_report.dart';
import 'core/debug/hang_log.dart';
import 'core/net/backend_failover_stub.dart'
    if (dart.library.io) 'core/net/backend_failover_io.dart';
import 'core/utils/low_ram_stub.dart'
    if (dart.library.io) 'core/utils/low_ram_io.dart';
import 'core/storage/durable_store.dart';
import 'core/storage/local_storage.dart' show sharedPrefsProvider;
import 'core/sync/app_restarter.dart';
import 'features/auth/providers/auth_provider.dart' show kGuestPrefKey;
import 'core/usage/market_billing.dart';
import 'core/storage/translation_cache_db.dart';
import 'core/web/reading_io_stub.dart'
    if (dart.library.html) 'core/web/reading_io_web.dart'
    show prefetchOcrData, cleanOcrTemp;

// مقادیر واقعی از --dart-define (در GitHub Actions از Secrets) می‌آیند.
const String _supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const String _supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

Future<void> main() async {
  // همه‌چیز (binding + runApp) در یک zone اجرا می‌شود تا هر خطای راه‌اندازی
  // به‌جای صفحه‌ی خالی، روی صفحه نمایش داده شود.
  await runZonedGuarded<Future<void>>(() async {
    WidgetsFlutterBinding.ensureInitialized();
    await HangLog.init(); // 🩺
    // 📱 فقط گوشی‌های کم‌رم: سقفِ کشِ تصویر (پیش‌فرض ۱۰۰ مگ) کمتر می‌شود
    if (!kIsWeb && isLowRamPhone()) {
      PaintingBinding.instance.imageCache
        ..maximumSizeBytes = 48 << 20
        ..maximumSize = 200;
    }

    FlutterError.onError = (details) {
      FlutterError.presentError(details);
      debugPrint('FlutterError: ${details.exceptionAsString()}');
      HangLog.mark('FlutterError: ${details.exceptionAsString()}');
      CrashReport.record(details.exception, details.stack);
    };
    // در حالت release خطای ساخت ویجت به‌جای کادر خاکستری/خالی، متن خطا را نشان بده.
    ErrorWidget.builder = (details) => Material(
          color: const Color(0xFFFFF3F3),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: SingleChildScrollView(
                child: Text(
                  details.exceptionAsString(),
                  style: const TextStyle(color: Color(0xFF9E3B3B), fontSize: 12),
                ),
              ),
            ),
          ),
        );

    // portrait فقط روی موبایل معنی دارد.
    if (!kIsWeb) {
      await SystemChrome.setPreferredOrientations(const [
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
      ]);
    }

    // Supabase: در حالت kSkipLogin شکست آن مانع اجرای اپ نمی‌شود.
    String? supabaseError;
    if (_supabaseUrl.isEmpty || _supabaseAnonKey.isEmpty) {
      supabaseError =
          'SUPABASE_URL و SUPABASE_ANON_KEY هنگام build تنظیم نشده‌اند.\n'
          'در GitHub: Settings ← Secrets and variables ← Actions ← New repository secret\n'
          'دو secret با همین نام‌ها بساز و workflow را دوباره اجرا کن.';
    } else {
      try {
        await Supabase.initialize(url: _supabaseUrl, anonKey: _supabaseAnonKey);
      } catch (e) {
        supabaseError = '$e';
      }
    }
    if (supabaseError != null && !kSkipLogin) {
      runApp(StartupErrorApp(
        title: 'تنظیمات/اتصال Supabase مشکل دارد',
        details: supabaseError,
      ));
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    installBackendFailover(prefs); // 🔁 قبل از ساخته شدنِ کلاینت‌های شبکه
    // 🔑 ورودِ ذخیره‌شده از گوشی خوانده می‌شود و ورودهای بعدی هم ذخیره می‌شوند.
    // بدونِ این خط نشست فقط در حافظه می‌ماند و با بسته‌شدنِ اپ/آپدیت می‌پرید.
    await BackendAuth.instance.init(prefs, legacyUrl: _supabaseUrl);
    CrashReport.start(prefs); // 💥

    // 🔐 توکنِ نشست برای Worker (حتی برای بخشِ بومیِ حباب از همین prefs خوانده می‌شود)
    WorkerAuth.init(prefs);
    if (supabaseError == null) {
      WorkerAuth.listen();
      unawaited(WorkerAuth.ensureFresh());
      PaidContent.startEarlyPrefetch(); // 🚀 پیش‌دانلودِ محتوای پولی از همان لحظه‌ی Pro بودن
      unawaited(MarketBilling.start()); // 🛒 پرداختِ بازار/مایکت
    }

    // نسخه‌ی دائمیِ داده‌های کاربر (IndexedDB روی وب / فایل روی موبایل):
    // اگر prefs خالی/پاک شده باشد، لغات و داستان‌ها و ... از این‌جا برمی‌گردند.
    await DurableStore.instance.init(prefs);

    // 🎨 یک‌بار: رنگِ کادرِ ذره‌بین/ترجمه به پیش‌فرضِ سورمه‌ای برمی‌گردد (بعد از آن انتخابِ کاربر می‌ماند)
    if (prefs.getBool('zflut-panel-navy-v1') != true) {
      await prefs.remove('phrasebook-bubble-panel-color');
      await prefs.setBool('zflut-panel-navy-v1', true);
      unawaited(LinLearnBridge.setBubbleOptions(panelColor: '#1C2541'));
    }

    // کشِ دائمیِ ترجمه‌ها (IndexedDB / فایل) — قبل از ساخته شدنِ کارت‌ها لود می‌شود
    // تا ترجمه‌های رفرش‌شده (🔒 قفل‌شده) بعد از باز کردنِ دوباره‌ی اپ هم فوراً نشان داده شوند.
    // سقفِ انتظار ۴ ثانیه است تا اپ هیچ‌وقت گیر نکند.
    try {
      await TranslationCacheDb.instance
          .init(prefs)
          .timeout(const Duration(seconds: 4));
    } catch (_) {}

    // فایل‌های OCRِ فارسی/عربی/روسی بی‌صدا در پس‌زمینه دانلود می‌شن (بدونِ تنظیمات)
    if (!kIsWeb) {
      // فایل‌های موقتِ OCR که از اجرای قبلی (کرش/ANR) مانده‌اند پاک می‌شوند
      unawaited(cleanOcrTemp());
      unawaited(_prefetchOcrAfterLogin(prefs));
    }

    // AppRestarter: بعد از بازیابیِ داده‌ی ابری درخت providerها دوباره ساخته می‌شود.
    runApp(
      AppRestarter(
        builder: () => ProviderScope(
          overrides: [
            // SharedPreferences را از قبل می‌سازیم تا خواندن prefs سنکرون باشد.
            sharedPrefsProvider.overrideWithValue(prefs),
          ],
          child: const LingoLearnApp(),
        ),
      ),
    );
  }, (error, stack) {
    debugPrint('Uncaught: $error\n$stack');
    HangLog.mark('Uncaught: $error\n$stack');
    CrashReport.record(error, stack);
  });
}

/// ⚡ دانلودِ فایل‌های OCR فقط بعد از ورود (یا ورودِ مهمان)، تا ورودِ اولِ گوگل کند نشود.
Future<void> _prefetchOcrAfterLogin(SharedPreferences prefs) async {
  while (!kSkipLogin &&
      BackendAuth.instance.currentSession == null &&
      !(prefs.getBool(kGuestPrefKey) ?? false)) {
    await Future<void>.delayed(const Duration(seconds: 3));
  }
  await Future<void>.delayed(const Duration(seconds: 20));
  prefetchOcrData();
}

/// صفحه‌ی خطای راه‌اندازی — مستقل از تم/ترجمه/Supabase تا همیشه نمایش داده شود.
class StartupErrorApp extends StatelessWidget {
  final String title;
  final String details;
  const StartupErrorApp({super.key, required this.title, required this.details});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: const Color(0xFFEFE6C9),
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(Icons.error_outline,
                        size: 48, color: Color(0xFF9E3B3B)),
                    const SizedBox(height: 12),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E2A26),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      details,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.6,
                        color: Color(0xFF4B5551),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
