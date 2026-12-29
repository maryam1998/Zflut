// 🏷️ برچسبِ «نوعِ درخواستِ AI» (هدرِ X-Ai-Kind) برای ترجمه‌هایی که از دلِ مترجمِ مشترک می‌گذرند.
// فقط برای آمار است؛ سهمیه، کش و زنجیره‌ی مدل‌ها را تغییر نمی‌دهد.
import 'dart:async';

import 'package:dio/dio.dart';

import 'ai_section.dart';

const Symbol _kAiKindZone = #zflutAiKind;

/// همه‌ی درخواست‌هایی که داخلِ [run] ساخته می‌شوند برچسبِ [kind] می‌گیرند.
Future<T> withAiKind<T>(String kind, Future<T> Function() run) =>
    runZoned(run, zoneValues: {_kAiKindZone: kind});

class AiKindInterceptor extends Interceptor {
  /// فقط آدرس‌هایی که [accept] قبول کند (Workerِ خودمان) هدر می‌گیرند.
  final bool Function(String url) accept;
  AiKindInterceptor(this.accept);

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final k = Zone.current[_kAiKindZone];
    if (k is String && accept(options.uri.toString())) {
      options.headers.putIfAbsent('X-Ai-Kind', () => k);
    }
    // 🗂️ قسمتِ اپ (اگر خودِ درخواست از قبل section نداشته باشد)
    final part = aiSection;
    final data = options.data;
    if (part.isNotEmpty &&
        data is Map &&
        !data.containsKey('section') &&
        accept(options.uri.toString())) {
      options.data = <String, dynamic>{
        ...Map<String, dynamic>.from(data),
        'section': part,
      };
    }
    handler.next(options);
  }
}
