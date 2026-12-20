// 👁 بازدید و 👍 لایکِ ویدیوی یوتیوب برای کارت‌های «ذخیره‌شده‌ها».
//
//  • هنگامِ ذخیره (اولین باری که کارتِ ویدیو ساخته می‌شود) یک‌بار گرفته و در
//    SharedPreferences ذخیره می‌شود؛ یعنی عددِ «همان لحظه».
//  • اگر از آخرین گرفتن بیش از [_staleAfter] گذشته باشد، بی‌صدا به‌روز می‌شود؛
//    اگر شبکه نبود، عددِ قبلی می‌ماند.
//  • منبع‌ها به‌ترتیب: ۱) returnyoutubedislikeapi (JSON، بدونِ کلید)
//    ۲) خواندنِ مستقیمِ صفحه‌ی یوتیوب ۳) پراکسیِ بک‌اند /api/fetch-url
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/worker_auth.dart';
import '../providers/ai_settings_provider.dart';
import '../storage/local_storage.dart' show sharedPrefsProvider;
import 'link_preview.dart' show youtubeIdOf;

class YoutubeStats {
  final int? views;
  final int? likes;
  final int fetchedAtMs;
  const YoutubeStats({this.views, this.likes, required this.fetchedAtMs});

  bool get isEmpty => views == null && likes == null;

  Map<String, dynamic> toJson() => {'v': views, 'l': likes, 't': fetchedAtMs};
  factory YoutubeStats.fromJson(Map<String, dynamic> j) => YoutubeStats(
        views: (j['v'] as num?)?.toInt(),
        likes: (j['l'] as num?)?.toInt(),
        fetchedAtMs: (j['t'] as num?)?.toInt() ?? 0,
      );
}

const Duration _staleAfter = Duration(days: 3);

String _key(String id) => 'yts1-$id';

/// 1234 → 1.2K ، 3400000 → 3.4M
String compactCount(int n) {
  String f(double v, String s) {
    final t = v >= 100 ? v.round().toString() : v.toStringAsFixed(1);
    return '${t.endsWith('.0') ? t.substring(0, t.length - 2) : t}$s';
  }

  if (n >= 1000000000) return f(n / 1000000000, 'B');
  if (n >= 1000000) return f(n / 1000000, 'M');
  if (n >= 1000) return f(n / 1000, 'K');
  return '$n';
}

final Map<String, Future<YoutubeStats?>> _inflight = {};

// 📺 آمارِ آماده از سمتِ Worker (همراهِ فهرستِ کارت‌ها) — بدونِ هیچ درخواستِ جدا
final Map<String, YoutubeStats> _memo = {};

void seedYoutubeStats(String url, int? views, int? likes) {
  final id = youtubeIdOf(url);
  if (id == null || (views == null && likes == null)) return;
  _memo[id] = YoutubeStats(
      views: views, likes: likes, fetchedAtMs: DateTime.now().millisecondsSinceEpoch);
}

/// آمارِ فوری (همزمان) اگر Worker قبلاً فرستاده باشد؛ وگرنه null.
YoutubeStats? peekYoutubeStats(String url) {
  final id = youtubeIdOf(url);
  return id == null ? null : _memo[id];
}

/// آمارِ یک لینکِ یوتیوب (null برای لینک‌های غیر یوتیوب).
final youtubeStatsProvider =
    FutureProvider.family<YoutubeStats?, String>((ref, url) {
  final id = youtubeIdOf(url);
  if (id == null) return Future.value(null);
  final seeded = _memo[id];
  if (seeded != null) return Future.value(seeded);
  return _inflight.putIfAbsent(id, () => _load(ref, id, url));
});

Future<YoutubeStats?> _load(Ref ref, String id, String url) async {
  final prefs = ref.read(sharedPrefsProvider);
  YoutubeStats? cached;
  final raw = prefs.getString(_key(id));
  if (raw != null) {
    try {
      cached = YoutubeStats.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {}
  }
  final fresh = cached != null &&
      !cached.isEmpty &&
      DateTime.now().millisecondsSinceEpoch - cached.fetchedAtMs <
          _staleAfter.inMilliseconds;
  if (fresh) return cached;

  final got = await _fetch(ref, id, url);
  if (got != null && !got.isEmpty) {
    await prefs.setString(_key(id), jsonEncode(got.toJson()));
    return got;
  }
  // شکستِ شبکه: عددِ قبلی بماند؛ و کش نکن تا دفعه‌ی بعد دوباره امتحان شود
  _inflight.remove(id);
  return cached;
}

int? _int(dynamic v) {
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v.replaceAll(RegExp(r'[^0-9]'), ''));
  return null;
}

Future<YoutubeStats?> _fetch(Ref ref, String id, String url) async {
  final now = DateTime.now().millisecondsSinceEpoch;
  final dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 8),
    receiveTimeout: const Duration(seconds: 10),
  ));

  int? views;
  int? likes;

  // ۱) returnyoutubedislikeapi
  try {
    final r = await dio.get<dynamic>(
      'https://returnyoutubedislikeapi.com/votes?videoId=$id',
    );
    var d = r.data;
    if (d is String) d = jsonDecode(d);
    if (d is Map) {
      views = _int(d['viewCount']);
      likes = _int(d['likes']);
    }
  } catch (_) {}
  if (views != null && likes != null) {
    return YoutubeStats(views: views, likes: likes, fetchedAtMs: now);
  }

  // ۲) صفحه‌ی خودِ یوتیوب (مستقیم) ۳) پراکسیِ بک‌اند
  Future<String?> page(Future<Response<String>> Function() go) async {
    try {
      return (await go()).data;
    } catch (_) {
      return null;
    }
  }

  final watch = 'https://www.youtube.com/watch?v=$id';
  final html = await page(() => dio.get<String>(
        watch,
        options: Options(responseType: ResponseType.plain, headers: const {
          'User-Agent':
              'Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36 '
                  '(KHTML, like Gecko) Chrome/120.0 Mobile Safari/537.36',
          'Accept-Language': 'en-US,en;q=0.9',
          'Cookie': 'CONSENT=YES+1; SOCS=CAI',
        }),
      ));
  var parsed = html == null ? null : _parsePage(html);
  if (parsed == null) {
    try {
      final base = ref.read(aiSettingsProvider).baseUrl;
      await WorkerAuth.ensureFresh();
      final h2 = await page(() => dio.get<String>(
            '$base/api/fetch-url?url=${Uri.encodeComponent(watch)}',
            options: Options(
                responseType: ResponseType.plain, headers: WorkerAuth.headers),
          ));
      if (h2 != null) parsed = _parsePage(h2);
    } catch (_) {}
  }

  views ??= parsed?.$1;
  likes ??= parsed?.$2;
  if (views == null && likes == null) return null;
  return YoutubeStats(views: views, likes: likes, fetchedAtMs: now);
}

/// (بازدید، لایک) از HTMLِ صفحه‌ی یوتیوب — هرکدام که پیدا نشد null.
(int?, int?)? _parsePage(String html) {
  int? views;
  int? likes;
  final v = RegExp(r'"viewCount"\s*:\s*"(\d+)"').firstMatch(html);
  if (v != null) views = int.tryParse(v.group(1)!);
  final l = RegExp(r'"likeCount"\s*:\s*"?(\d+)"?').firstMatch(html);
  if (l != null) likes = int.tryParse(l.group(1)!);
  if (views == null && likes == null) return null;
  return (views, likes);
}
