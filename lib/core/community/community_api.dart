// 🌍 کلاینتِ «محتوای اشتراکیِ کاربران» — فقط با Worker (D1) حرف می‌زند؛
// هیچ AI صدا زده نمی‌شود و هیچ اعتباری مصرف نمی‌شود.
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../auth/worker_auth.dart';
import '../tts/tts_config.dart';

/// کارتِ فهرست (بدونِ متنِ کامل).
@immutable
class CommunityCard {
  final String id;
  final String kind; // story | grammar | youtube | text
  final String title;
  final String lang;
  final String level;
  final String author;
  final String preview;
  final int saves;
  final int views;
  final int created;
  final bool mine;
  final String visibility; // فقط برای مواردِ خودم: public | private
  final String status; // ok | hidden
  final String clientId;

  const CommunityCard({
    required this.id,
    required this.kind,
    required this.title,
    required this.lang,
    required this.level,
    required this.author,
    required this.preview,
    required this.saves,
    required this.views,
    required this.created,
    required this.mine,
    required this.visibility,
    required this.status,
    required this.clientId,
  });

  bool get isPublic => visibility == 'public';
  bool get hidden => status == 'hidden';

  factory CommunityCard.fromJson(Map<String, dynamic> j) => CommunityCard(
        id: (j['id'] ?? '').toString(),
        kind: (j['kind'] ?? 'story').toString(),
        title: (j['title'] ?? '').toString(),
        lang: (j['lang'] ?? '').toString(),
        level: (j['level'] ?? '').toString(),
        author: (j['author'] ?? '').toString(),
        preview: (j['preview'] ?? '').toString(),
        saves: (j['saves'] as num?)?.toInt() ?? 0,
        views: (j['views'] as num?)?.toInt() ?? 0,
        created: (j['created'] as num?)?.toInt() ?? 0,
        mine: j['mine'] == true,
        visibility: (j['visibility'] ?? 'public').toString(),
        status: (j['status'] ?? 'ok').toString(),
        clientId: (j['client_id'] ?? '').toString(),
      );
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
      final u = Supabase.instance.client.auth.currentUser;
      final m = u?.userMetadata;
      final n = (m?['full_name'] ?? m?['name'] ?? '').toString().trim();
      return n.contains('@') ? '' : n;
    } catch (_) {
      return '';
    }
  }

  static Future<CommunityResult<Map<String, dynamic>>> _call(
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
      if (res.statusCode == 200) return CommunityResult.ok(map);
      return CommunityResult.fail((map['code'] ?? 'http_${res.statusCode}').toString());
    } catch (e) {
      debugPrint('CommunityApi $path: $e');
      return const CommunityResult.fail('network');
    }
  }

  /// فهرستِ عمومی (صفحه‌بندی با [before] = created آخرین کارت).
  static Future<CommunityResult<({List<CommunityCard> items, int next})>> list({
    String kind = '',
    String q = '',
    String lang = '',
    int before = 0,
  }) async {
    final r = await _call('GET', '/list', query: {
      if (kind.isNotEmpty) 'kind': kind,
      if (q.isNotEmpty) 'q': q,
      if (lang.isNotEmpty) 'lang': lang,
      if (before > 0) 'before': before,
    });
    if (!r.ok) return CommunityResult.fail(r.error);
    final raw = r.data!['items'];
    final items = raw is List
        ? [for (final e in raw) if (e is Map) CommunityCard.fromJson(Map<String, dynamic>.from(e))]
        : <CommunityCard>[];
    return CommunityResult.ok((items: items, next: (r.data!['next'] as num?)?.toInt() ?? 0));
  }

  /// همه‌ی منتشرشده‌های خودم (عمومی و خصوصی).
  static Future<CommunityResult<List<CommunityCard>>> mine() async {
    final r = await _call('GET', '/mine');
    if (!r.ok) return CommunityResult.fail(r.error);
    final raw = r.data!['items'];
    return CommunityResult.ok(raw is List
        ? [for (final e in raw) if (e is Map) CommunityCard.fromJson(Map<String, dynamic>.from(e))]
        : <CommunityCard>[]);
  }

  static Future<CommunityResult<CommunityItem>> item(String id) async {
    final r = await _call('GET', '/item', query: {'id': id});
    if (!r.ok) return CommunityResult.fail(r.error);
    final it = r.data!['item'];
    if (it is! Map) return const CommunityResult.fail('bad_response');
    final m = Map<String, dynamic>.from(it);
    final body = m['body'] is Map ? Map<String, dynamic>.from(m['body'] as Map) : <String, dynamic>{};
    return CommunityResult.ok(CommunityItem(CommunityCard.fromJson(m), body));
  }

  /// انتشار (یا به‌روزرسانیِ) یک محتوا. نتیجه: {id, visibility, status}.
  static Future<CommunityResult<Map<String, dynamic>>> publish({
    required String clientId,
    required String kind,
    required String title,
    required Map<String, dynamic> body,
    String lang = '',
    String level = '',
    bool public = true,
  }) =>
      _call('POST', '/publish', body: {
        'client_id': clientId,
        'kind': kind,
        'title': title,
        'body': body,
        'lang': lang,
        'level': level,
        'author': authorName,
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
