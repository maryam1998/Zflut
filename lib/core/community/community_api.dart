// 🌍 کلاینتِ «محتوای اشتراکیِ کاربران» — فقط با Worker (D1) حرف می‌زند؛
// هیچ AI صدا زده نمی‌شود و هیچ اعتباری مصرف نمی‌شود.
import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../debug/hang_log.dart';
import '../backend/backend_auth.dart';

import '../auth/worker_auth.dart';
import '../tts/tts_config.dart';
import '../usage/pro_status.dart';
import '../utils/link_preview.dart' show prefetchThumbs, seedThumbUrl;
import '../utils/youtube_stats.dart' show seedYoutubeStats;
import 'content_version.dart';
import 'shared_cache.dart';

/// کارتِ فهرست (بدونِ متنِ کامل).
@immutable
class CommunityCard {
  final String id;
  final String kind; // story | grammar | youtube | text
  final String title;
  final String lang;
  final String level;
  final String category; // دسته‌ی گرامری (کلیدِ grammarCardKey؛ فقط برای گرامر)
  final String author;
  final String preview;
  final String question; // اولین پرسشِ گرامر (فقط گرامر)
  final int saves;
  final int views;
  final int created;
  final bool mine;
  final String visibility; // فقط برای مواردِ خودم: public | private
  final String status; // ok | hidden
  final String clientId;
  final String url; // فقط ویدیوی یوتیوب
  final int pinned; // 👑 فقط برای مدیر: زمانِ سنجاق (۰ = بدونِ سنجاق)
  final bool adminHidden; // 👑 فقط برای مدیر: از صفحه‌ی اشتراک مخفی شده
  final int homeRank; // 👑 فقط برای مدیر: جایگاه در «پیشنهاد برای شما» (۰ = انتخاب نشده)
  final String audience; // 👑 فقط برای مدیر: all | free | pro | admin
  final String thumb; // 🖼 لینکِ تصویرِ ویدیو از Worker (فقط لینک؛ دانلود و کش روی گوشی)
  final int? ytViews; // 📺 آمارِ یوتیوب که Worker برای همه کش کرده (فوری؛ بدونِ درخواستِ جدا)
  final int? ytLikes;
  final int updated; // نسخه‌ی محتوا (زمانِ آخرین ویرایش) برای کشِ گوشی

  const CommunityCard({
    required this.id,
    required this.kind,
    required this.title,
    required this.lang,
    required this.level,
    this.category = '',
    required this.author,
    required this.preview,
    this.question = '',
    required this.saves,
    required this.views,
    required this.created,
    required this.mine,
    required this.visibility,
    required this.status,
    required this.clientId,
    this.url = '',
    this.pinned = 0,
    this.adminHidden = false,
    this.homeRank = 0,
    this.audience = 'all',
    this.thumb = '',
    this.ytViews,
    this.ytLikes,
    this.updated = 0,
  });

  bool get isPublic => visibility == 'public';
  bool get hidden => status == 'hidden';

  factory CommunityCard.fromJson(Map<String, dynamic> j) => CommunityCard(
        id: (j['id'] ?? '').toString(),
        kind: (j['kind'] ?? 'story').toString(),
        title: (j['title'] ?? '').toString(),
        lang: (j['lang'] ?? '').toString(),
        level: (j['level'] ?? '').toString(),
        category: (j['category'] ?? '').toString(),
        author: (j['author'] ?? '').toString(),
        preview: (j['preview'] ?? '').toString(),
        question: (j['question'] ?? '').toString(),
        saves: (j['saves'] as num?)?.toInt() ?? 0,
        views: (j['views'] as num?)?.toInt() ?? 0,
        created: (j['created'] as num?)?.toInt() ?? 0,
        mine: j['mine'] == true,
        visibility: (j['visibility'] ?? 'public').toString(),
        status: (j['status'] ?? 'ok').toString(),
        clientId: (j['client_id'] ?? '').toString(),
        url: (j['url'] ?? '').toString(),
        pinned: (j['pinned'] as num?)?.toInt() ?? 0,
        adminHidden: j['admin_hidden'] == true,
        homeRank: (j['home_rank'] as num?)?.toInt() ?? 0,
        audience: (j['audience'] ?? 'all').toString(),
        thumb: (j['thumb'] ?? '').toString(),
        ytViews: (j['yt_views'] as num?)?.toInt(),
        ytLikes: (j['yt_likes'] as num?)?.toInt(),
        updated: (j['updated'] as num?)?.toInt() ?? 0,
      );

  /// برای کشِ محلی (کلیدها همان کلیدهای [fromJson] هستند).
  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind,
        'title': title,
        'lang': lang,
        'level': level,
        'category': category,
        'author': author,
        'preview': preview,
        if (question.isNotEmpty) 'question': question,
        'saves': saves,
        'views': views,
        'created': created,
        'mine': mine,
        'visibility': visibility,
        'status': status,
        'client_id': clientId,
        'url': url,
        'pinned': pinned,
        'admin_hidden': adminHidden,
        'home_rank': homeRank,
        'audience': audience,
        if (thumb.isNotEmpty) 'thumb': thumb,
        if (ytViews != null) 'yt_views': ytViews,
        if (ytLikes != null) 'yt_likes': ytLikes,
        if (updated > 0) 'updated': updated,
      };
}

/// محتوای کامل (برای نمایش و ذخیره در کتابخانه).
@immutable
class CommunityItem {
  final CommunityCard card;
  final Map<String, dynamic> body;
  const CommunityItem(this.card, this.body);
}

class CommunityResult<T> {
  final T? data;
  final String? error; // کدِ خطا (rate_limited, too_large, not_found, network …)
  const CommunityResult.ok(this.data) : error = null;
  const CommunityResult.fail(this.error) : data = null;
  bool get ok => error == null;
}

class CommunityApi {
  CommunityApi._();

  /// آمارِ یوتیوبِ همراهِ کارت‌ها را در حافظه می‌گذارد تا کارت بدونِ درخواستِ جدا و بدونِ پرش آمار را نشان دهد.
  static void seedStats(Iterable<CommunityCard> cards) {
    for (final c in cards) {
      if (c.kind == 'youtube' && c.thumb.isNotEmpty) seedThumbUrl(c.url, c.thumb);
      if (c.kind == 'youtube' && c.url.isNotEmpty && (c.ytViews != null || c.ytLikes != null)) {
        seedYoutubeStats(c.url, c.ytViews, c.ytLikes);
      }
    }
  }

  // ───────────── ⚡ کشِ فهرست‌ها (حافظه + گوشی) ─────────────
  // «اول کش، بعد تازه‌سازیِ بی‌صدا»: صفحه فوراً آخرین فهرستِ ذخیره‌شده را نشان می‌دهد و همزمان از سرور
  // تازه می‌شود. با هر نوشتنِ موفق [mutations] زیاد می‌شود تا بخش‌های دیگر هم کشِ خودشان را کهنه بدانند.
  static int mutations = 0;
  static final ValueNotifier<int> changes = ValueNotifier<int>(0);
  static const String _kListPref = 'zflut-comm-list-v2';
  static const int _kListKeep = 6;
  static final Map<String, ({int t, String sig, List<CommunityCard> items, int next})> _listMem = {};

  /// امضای کش: نسخه‌ی محتوا + حساب + پلن. خالی = نسخه نامعلوم.
  static String get cacheSig => ContentVersion.current > 0
      ? '${ContentVersion.current}|$_uid|${ProStatus.pro.value ? 1 : 0}'
      : '';
  static bool _prefsLoaded = false;
  static Timer? _saveTimer;

  static String _listKey(String kind, String lang, List<String> langs, List<String> levels,
          String category, String sort, int limit, bool excludeMine) =>
      [kind, lang, langs.join(','), levels.join(','), category, sort, limit, excludeMine ? 1 : 0, _uid].join('|');

  static Future<void> _loadPrefs() async {
    if (_prefsLoaded) return;
    _prefsLoaded = true;
    try {
      final p = await SharedPreferences.getInstance();
      final raw = p.getString(_kListPref);
      if (raw == null || raw.isEmpty) return;
      final m = jsonDecode(raw) as Map<String, dynamic>;
      for (final e in m.entries) {
        final v = e.value;
        if (v is! Map || _listMem.containsKey(e.key)) continue;
        final raw2 = v['i'];
        if (raw2 is! List) continue;
        _listMem[e.key] = (
          t: (v['t'] as num?)?.toInt() ?? 0,
          sig: (v['s'] ?? '').toString(),
          items: [for (final x in raw2) if (x is Map) CommunityCard.fromJson(Map<String, dynamic>.from(x))],
          next: (v['n'] as num?)?.toInt() ?? 0,
        );
      }
    } catch (_) {}
  }

  static void _persistSoon() {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(seconds: 1), _persistNow);
  }

  static void _persistNow() {
    _saveTimer?.cancel();
    () async {
      try {
        final p = await SharedPreferences.getInstance();
        final keys = _listMem.keys.toList();
        keys.sort((a, b) => _listMem[b]!.t.compareTo(_listMem[a]!.t));
        await p.setString(
          _kListPref,
          jsonEncode({
            for (final k in keys.take(_kListKeep))
              k: {
                't': _listMem[k]!.t,
                's': _listMem[k]!.sig,
                'n': _listMem[k]!.next,
                'i': [for (final c in _listMem[k]!.items) c.toJson()],
              },
          }),
        );
      } catch (_) {}
    }();
  }

  /// ⚡ آخرین فهرستِ ذخیره‌شده (حافظه یا گوشی) برای نمایشِ فوری؛ null اگر نبود.
  /// فقط برای فهرستِ اولِ بدونِ جست‌وجو. بعد از آن حتماً [list] را برای تازه‌سازی صدا بزن.
  static Future<({List<CommunityCard> items, int next, String sig})?> peekList({
    String kind = '',
    String lang = '',
    List<String> langs = const [],
    List<String> levels = const [],
    String category = '',
    String sort = '',
    int limit = 0,
    bool excludeMine = false,
  }) async {
    await _loadPrefs();
    final k = _listKey(kind, lang, langs, levels, category, sort, limit, excludeMine);
    final m = _listMem[k];
    // فهرستِ خالی فقط وقتی معتبر است که نسخه‌اش هنوز همان باشد
    if (m == null || (m.items.isEmpty && (m.sig.isEmpty || m.sig != cacheSig))) return null;
    seedStats(m.items);
    prefetchThumbs([for (final c in m.items) if (c.kind == 'youtube') c.url]);
    return (items: m.items, next: m.next, sig: m.sig);
  }

  static final Dio _dio = Dio(BaseOptions(
    baseUrl: '${TtsConfig.backendUrl}/api/community',
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 25),
    sendTimeout: const Duration(seconds: 25),
    validateStatus: (_) => true,
  ));

  /// نام نمایشیِ نویسنده (نامِ حساب؛ وگرنه سمتِ سرور بخشِ اولِ ایمیل با ماسک).
  static String get authorName {
    try {
      final u = BackendAuth.instance.currentUser;
      final m = u?.userMetadata;
      final n = (m?['full_name'] ?? m?['name'] ?? '').toString().trim();
      return n.contains('@') ? '' : n;
    } catch (_) {
      return '';
    }
  }

  // 🔁 درخواست‌های GETِ یکسانِ هم‌زمان (مثلاً هر دو نمونه‌ی «پیشنهاد برای شما» هنگامِ جابه‌جاییِ تب‌ها)
  // فقط یک‌بار به سرور می‌روند و همه از همان پاسخ استفاده می‌کنند. با هر نوشتنِ موفق خالی می‌شود.
  static final Map<String, Future<CommunityResult<Map<String, dynamic>>>> _gets = {};

  static Future<CommunityResult<Map<String, dynamic>>> _call(
    String method,
    String path, {
    Map<String, dynamic>? query,
    Map<String, dynamic>? body,
  }) {
    if (method != 'GET') return _callRaw(method, path, query: query, body: body);
    final q = query == null ? '' : (query.entries.map((e) => '${e.key}=${e.value}').toList()..sort()).join('&');
    final k = '$_uid|$path|$q';
    final running = _gets[k];
    if (running != null) return running;
    final f = _callRaw(method, path, query: query, body: body);
    _gets[k] = f;
    f.whenComplete(() {
      if (identical(_gets[k], f)) _gets.remove(k);
    });
    return f;
  }

  static Future<CommunityResult<Map<String, dynamic>>> _callRaw(
    String method,
    String path, {
    Map<String, dynamic>? query,
    Map<String, dynamic>? body,
  }) async {
    try {
      await WorkerAuth.ensureFresh();
      final res = await _dio.request<dynamic>(
        path,
        queryParameters: query,
        data: body,
        options: Options(method: method, headers: WorkerAuth.headers),
      );
      final d = res.data;
      final map = d is Map ? Map<String, dynamic>.from(d) : <String, dynamic>{};
      if (res.statusCode == 200) {
        // ✍️ هر نوشتنِ موفق (انتشار/حذف/سنجاق/…): کش‌های فهرست کهنه حساب می‌شوند
        if (method != 'GET' && path != '/save') {
          // تغییرِ محتوا → کشِ همان مورد (اگر id معلوم نباشد همه) باطل شود
          if (path != '/report' && path != '/admin_order') {
            final changed = (body?['id'] ?? map['id'] ?? '').toString();
            await SharedContentCache.drop(changed);
          }
          mutations++;
          _gets.clear(); // پاسخ‌های درحالِ‌راهِ قبل از نوشتن دیگر مبنا نیستند
          _listMem.clear();
          _persistNow();
          changes.value = mutations; // صفحه‌ی اول فوراً تازه شود
        }
        return CommunityResult.ok(map);
      }
      return CommunityResult.fail((map['code'] ?? 'http_${res.statusCode}').toString());
    } catch (e) {
      debugPrint('CommunityApi $path: $e');
      return const CommunityResult.fail('network');
    }
  }

  /// فهرستِ عمومی. صفحه‌بندی با [offset] (یا همان [before] قدیمی)؛ `next` = offsetِ صفحه‌ی بعد (۰ = تمام).
  /// [sort]: popular | new | saved — [levels] مثل ['A1','A2'] — [langs] چند زبان با هم.
  static Future<CommunityResult<({List<CommunityCard> items, int next})>> list({
    String kind = '',
    String q = '',
    String lang = '',
    List<String> langs = const [],
    List<String> levels = const [],
    String category = '',
    String sort = '',
    int before = 0,
    int offset = 0,
    int limit = 0,
    bool excludeMine = false,
    bool home = false, // ⭐ ترتیبِ «پیشنهاد برای شما» (انتخاب‌های مدیر اول)
    bool withText = false, // داستان + متن‌ها در یک فهرست (صفحه‌ی اول)
  }) async {
    final off = offset > 0 ? offset : before;
    final sig = cacheSig; // نسخه‌ی پیش از درخواست
    final cv = ContentVersion.current;
    final r = await _call('GET', '/list', query: {
      if (kind.isNotEmpty) 'kind': kind,
      if (q.isNotEmpty) 'q': q,
      if (lang.isNotEmpty) 'lang': lang,
      if (lang.isEmpty && langs.isNotEmpty) 'langs': langs.join(','),
      if (levels.isNotEmpty) 'level': levels.join(','),
      if (category.isNotEmpty) 'category': category,
      if (sort.isNotEmpty) 'sort': sort,
      if (off > 0) 'offset': off,
      if (limit > 0) 'limit': limit,
      if (excludeMine) 'exclude_mine': 1,
      if (home) 'home': 1,
      if (withText) 'with_text': 1,
      if (cv > 0) 'cv': cv,
    });
    if (!r.ok) return CommunityResult.fail(r.error);
    final raw = r.data!['items'];
    final items = raw is List
        ? [for (final e in raw) if (e is Map) CommunityCard.fromJson(Map<String, dynamic>.from(e))]
        : <CommunityCard>[];
    seedStats(items);
    // 🖼 تصویرِ ویدیوها همین حالا در پس‌زمینه گرفته می‌شود تا کارت‌ها آماده باشند
    prefetchThumbs([for (final c in items) if (c.kind == 'youtube') c.url]);
    final next = (r.data!['next'] as num?)?.toInt() ?? 0;
    if (off == 0 && q.isEmpty && !home) {
      _listMem[_listKey(kind, lang, langs, levels, category, sort, limit, excludeMine)] =
          (t: DateTime.now().millisecondsSinceEpoch, sig: sig, items: items, next: next);
      _persistSoon();
    }
    return CommunityResult.ok((items: items, next: next));
  }

  static bool? _videoCap;
  static String _capUser = '';

  static String get _uid {
    try {
      return BackendAuth.instance.currentUser?.id ?? '';
    } catch (_) {
      return '';
    }
  }

  static int _capAt = 0; // زمانِ آخرین پاسخِ «مجاز نیست» (برای پرسیدنِ دوباره)
  static bool _capRefreshed = false; // توکنِ نشست برای این حساب یک‌بار تازه شده؟

  /// آیا این کاربر اجازه‌ی اشتراکِ ویدیو دارد؟ (فقط مدیرِ برنامه؛ تصمیم با سرور است.)
  /// «مجاز است» برای هر حساب کش می‌شود؛ «مجاز نیست» فقط ۲ دقیقه (تا توکنِ کهنه/خطای موقت
  /// دکمه را برای همیشه پنهان نکند). اگر توکنِ نشست ایمیل نداشته باشد، یک‌بار تازه می‌شود.
  static Future<bool> canShareVideo() async {
    final uid = _uid;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (_videoCap != null && _capUser == uid) {
      if (_videoCap == true || nowMs - _capAt < 120000) return _videoCap!;
    }
    var r = await _call('GET', '/caps');
    if (!r.ok) return false; // خطا کش نمی‌شود
    if (r.data!['video'] != true && !_capRefreshed) {
      _capRefreshed = true;
      await WorkerAuth.refresh(); // توکنِ تازه با ایمیلِ تأییدشده
      final r2 = await _call('GET', '/caps');
      if (r2.ok) r = r2;
    }
    _videoCap = r.data!['video'] == true;
    _capUser = uid;
    _capAt = nowMs;
    // همان پاسخ، وضعیتِ مدیر را هم دارد؛ دیگر درخواستِ جدا لازم نیست
    _adminCap = r.data!['admin'] == true;
    unawaited(HangLog.setAdmin(_adminCap!));
    _adminUser = uid;
    _adminAt = nowMs;
    return _videoCap!;
  }

  static bool? _adminCap;
  static String _adminUser = '';
  static int _adminAt = 0;

  /// ⚡ آخرین وضعیتِ مدیر که در حافظه هست (همزمان، بدونِ شبکه و بدونِ توجه به تاریخِ انقضا)؛ null = هنوز معلوم نیست.
  static bool? adminPeek() => (_adminCap != null && _adminUser == _uid) ? _adminCap : null;

  static Future<bool>? _adminInflight;

  /// 👑 آیا این حساب مدیرِ برنامه است؟ (فقط سرور تصمیم می‌گیرد؛ «نیست» فقط ۲ دقیقه کش می‌شود.)
  static Future<bool> isAdmin() {
    // چند صدا زدنِ هم‌زمان (چند صفحه/تب) یک پرسشِ مشترک دارند
    return _adminInflight ??= _isAdminLoad().whenComplete(() => _adminInflight = null);
  }

  static Future<bool> _isAdminLoad() async {
    final uid = _uid;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (_adminCap != null && _adminUser == uid) {
      if (_adminCap == true || nowMs - _adminAt < 120000) return _adminCap!;
    }
    await canShareVideo(); // اگر توکنِ نشست ایمیل نداشت، همین‌جا تازه می‌شود
    if (_adminCap != null && _adminUser == uid) return _adminCap!; // ⚡ از همان پاسخ
    final r = await _call('GET', '/caps');
    if (!r.ok) return false; // خطا کش نمی‌شود
    _adminCap = r.data!['admin'] == true;
    unawaited(HangLog.setAdmin(_adminCap!)); // 🩺 گزارشِ هنگ فقط برای مدیر
    _adminUser = uid;
    _adminAt = nowMs;
    return _adminCap!;
  }

  /// 👑 سنجاق/برداشتنِ سنجاق در «جدیدترین» و «محبوب‌ترین» (فقط مدیر).
  static Future<CommunityResult<Map<String, dynamic>>> adminPin(String id, bool pin) =>
      _call('POST', '/admin_pin', body: {'id': id, 'pin': pin});

  /// 👑 ویرایشِ عنوان و متنِ یک مورد برای همه (فقط مدیر).
  static Future<CommunityResult<Map<String, dynamic>>> adminEdit(String id, String title, String? text,
          {String? question}) =>
      _call('POST', '/admin_edit', body: {
        'id': id,
        'title': title,
        if (text != null) 'text': text,
        if (question != null) 'question': question,
      });

  /// 👑 انتخاب/برداشتنِ یک مورد برای «پیشنهاد برای شما» (فقط مدیر).
  static Future<CommunityResult<Map<String, dynamic>>> adminHome(String id, bool on) =>
      _call('POST', '/admin_home', body: {'id': id, 'on': on});

  /// 👑 مخاطبِ یک مورد: 'all' (هر دو) | 'free' (فقط رایگان) | 'pro' (فقط Pro) — فقط مدیر.
  static Future<CommunityResult<Map<String, dynamic>>> adminAudience(String id, String audience) =>
      _call('POST', '/admin_audience', body: {'id': id, 'audience': audience});

  /// 👑 ترتیبِ جدیدِ موردهای «پیشنهاد برای شما» (فقط مدیر).
  static Future<CommunityResult<Map<String, dynamic>>> adminOrder(List<String> ids) =>
      _call('POST', '/admin_order', body: {'ids': ids});

  /// 👑 مخفی/آشکار کردن از صفحه‌ی اشتراک (فقط مدیر؛ برای صاحبِ محتوا حذف نمی‌شود).
  /// 👑 حذفِ همیشگیِ هر موردِ اشتراکی (فقط مدیر).
  static Future<CommunityResult<Map<String, dynamic>>> adminDelete(String id) =>
      _call('POST', '/admin_delete', body: {'id': id});

  static Future<CommunityResult<Map<String, dynamic>>> adminHide(String id, bool hide) =>
      _call('POST', '/admin_hide', body: {'id': id, 'hide': hide});

  /// بعد از خروج/ورودِ حساب دوباره از سرور پرسیده شود.
  static void resetCaps() {
    _videoCap = null;
    _capRefreshed = false;
    _adminCap = null;
  }

  /// 🏫 درس‌های منتشرشده‌ی مدیر در Education stage.
  static Future<CommunityResult<Map<String, dynamic>>> eduLessons() => _call('GET', '/edu_lessons');

  static Future<CommunityResult<Map<String, dynamic>>> eduPublish(Map<String, dynamic> lesson) =>
      _call('POST', '/edu_publish', body: lesson);

  static Future<CommunityResult<Map<String, dynamic>>> eduDelete(String id) =>
      _call('POST', '/edu_delete', body: {'id': id});

  /// همه‌ی منتشرشده‌های خودم (عمومی و خصوصی).
  static Future<CommunityResult<List<CommunityCard>>> mine() async {
    final r = await _call('GET', '/mine');
    if (!r.ok) return CommunityResult.fail(r.error);
    final raw = r.data!['items'];
    return CommunityResult.ok(raw is List
        ? [for (final e in raw) if (e is Map) CommunityCard.fromJson(Map<String, dynamic>.from(e))]
        : <CommunityCard>[]);
  }

  // ⚡ متنِ کاملِ هر مورد روی گوشی (gzip) کش می‌شود. اگر نسخه‌ی کش با [known.updated] یکی باشد
  // بدونِ هیچ درخواستی نشان داده می‌شود؛ ویرایشِ مدیر نسخه را عوض می‌کند و دوباره دریافت می‌شود.
  static Future<CommunityResult<CommunityItem>> item(String id,
      {bool requireServer = false, CommunityCard? known, bool prefetch = false}) async {
    final key = '$_uid:$id';
    final hit = await SharedContentCache.get(key);
    final cached = hit == null ? null : _parseItem(hit.item);
    if (!requireServer && hit != null && known != null && known.updated > 0 && hit.rev == known.updated) {
      return CommunityResult.ok(CommunityItem(known, cached!.body));
    }

    var req = _call('GET', '/item', query: {'id': id, if (prefetch) 'prefetch': '1'});
    if (cached != null && !requireServer) {
      req = req.timeout(const Duration(seconds: 6),
          onTimeout: () => const CommunityResult<Map<String, dynamic>>.fail('network'));
    }
    final r = await req;
    if (!r.ok) {
      if (r.error == 'not_found') {
        await SharedContentCache.drop(id); // حذف/مخفی شده → نسخه‌ی قدیمی نشان داده نشود
      } else if (cached != null && !requireServer) {
        return CommunityResult.ok(cached);
      }
      return CommunityResult.fail(r.error);
    }
    final it = r.data!['item'];
    if (it is! Map) return const CommunityResult.fail('bad_response');
    final m = Map<String, dynamic>.from(it);
    await SharedContentCache.put(key, (m['updated'] as num?)?.toInt() ?? 0, m);
    return CommunityResult.ok(_parseItem(m));
  }

  static bool _prefetching = false;

  /// دریافتِ بی‌صدای محتوای «پیشنهاد برای شما» (هر نسخه فقط یک‌بار؛ بازدید حساب نمی‌شود).
  static Future<void> prefetchItems(List<CommunityCard> cards) async {
    if (_prefetching) return;
    _prefetching = true;
    try {
      for (final c in cards) {
        if (c.updated <= 0) continue; // Workerِ قدیمی
        final r = await item(c.id, known: c, prefetch: true);
        if (r.error == 'network') break;
      }
    } finally {
      _prefetching = false;
    }
  }

  static CommunityItem _parseItem(Map<String, dynamic> m) {
    final body = m['body'] is Map ? Map<String, dynamic>.from(m['body'] as Map) : <String, dynamic>{};
    return CommunityItem(CommunityCard.fromJson(m), body);
  }

  /// انتشار (یا به‌روزرسانیِ) یک محتوا. نتیجه: {id, visibility, status}.
  static Future<CommunityResult<Map<String, dynamic>>> publish({
    required String clientId,
    required String kind,
    required String title,
    required Map<String, dynamic> body,
    String lang = '',
    String level = '',
    String category = '',
    bool public = true,
    String? author,
    String audience = '',
  }) =>
      _call('POST', '/publish', body: {
        if (audience.isNotEmpty) 'audience': audience,
        'client_id': clientId,
        'kind': kind,
        'title': title,
        'body': body,
        'lang': lang,
        'level': level,
        if (category.isNotEmpty) 'category': category,
        'author': author ?? authorName,
        'visibility': public ? 'public' : 'private',
      });

  static Future<CommunityResult<Map<String, dynamic>>> setVisibility({
    String id = '',
    String clientId = '',
    required bool public,
  }) =>
      _call('POST', '/visibility', body: {
        if (id.isNotEmpty) 'id': id,
        if (clientId.isNotEmpty) 'client_id': clientId,
        'visibility': public ? 'public' : 'private',
      });

  static Future<CommunityResult<Map<String, dynamic>>> delete({String id = '', String clientId = ''}) =>
      _call('POST', '/delete', body: {
        if (id.isNotEmpty) 'id': id,
        if (clientId.isNotEmpty) 'client_id': clientId,
      });

  static Future<CommunityResult<Map<String, dynamic>>> markSaved(String id) =>
      _call('POST', '/save', body: {'id': id});

  static Future<CommunityResult<Map<String, dynamic>>> report(String id, String reason, {String note = ''}) =>
      _call('POST', '/report', body: {'id': id, 'reason': reason, if (note.isNotEmpty) 'note': note});
}
