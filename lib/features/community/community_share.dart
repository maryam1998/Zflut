// 📤 اشتراک‌گذاری برای بقیه‌ی کاربران (انتشار در «محتوای اشتراکیِ کاربران»).
//
// • داستان (ساخته‌شده با AI یا متنِ ذخیره‌شده/ذره‌بینِ شناور)، آموزشِ گرامر و لینکِ یوتیوب.
// • صاحبِ محتوا هر وقت خواست آن را عمومی ⇄ خصوصی می‌کند یا کلاً لغو (حذف) می‌کند.
// • قبل از انتشار، همان بازبینیِ آفلاینِ ShareGuard (جنسی/سیاسی/توهین/کپی‌رایت) اجرا می‌شود.
// • هیچ AI صدا زده نمی‌شود.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/community/community_api.dart';
import '../../core/models/grammar_note.dart';
import '../../core/providers/story_library_provider.dart';
import '../../core/storage/local_storage.dart' show sharedPrefsProvider;
import '../../core/theme/app_theme_colors.dart';
import '../story/share_guard.dart';

const String _kPubKey = 'zflut-community-pub-v1';

/// متنِ دوزبانه‌ی سبک (فارسی/عربی → فارسی؛ بقیه → انگلیسی).
String ct(BuildContext context, String fa, String en) {
  final ui = Localizations.localeOf(context).languageCode;
  return (ui == 'fa' || ui == 'ar') ? fa : en;
}

/// پیش‌نویسِ یک انتشار.
class _Draft {
  final String clientId;
  final String kind;
  final String title;
  final String lang;
  final String level;
  final Map<String, dynamic> body;
  final ShareBlock block;
  final String? copyText; // برای «کپی متن» (فقط داستان/متن)
  const _Draft({
    required this.clientId,
    required this.kind,
    required this.title,
    required this.lang,
    required this.level,
    required this.body,
    required this.block,
    this.copyText,
  });
}

class _Pub {
  final String id;
  final bool public;
  const _Pub(this.id, this.public);
}

class CommunityShare {
  CommunityShare._();

  // ───────────── وضعیتِ محلیِ انتشار ─────────────
  static Map<String, _Pub> _readPub(WidgetRef ref) {
    try {
      final raw = ref.read(sharedPrefsProvider).getString(_kPubKey);
      if (raw == null || raw.isEmpty) return {};
      final m = jsonDecode(raw) as Map<String, dynamic>;
      return {
        for (final e in m.entries)
          if (e.value is Map)
            e.key: _Pub((e.value['id'] ?? '').toString(), e.value['pub'] != false),
      };
    } catch (_) {
      return {};
    }
  }

  static Future<void> _writePub(WidgetRef ref, Map<String, _Pub> m) async {
    await ref.read(sharedPrefsProvider).setString(
          _kPubKey,
          jsonEncode({for (final e in m.entries) e.key: {'id': e.value.id, 'pub': e.value.public}}),
        );
  }

  /// بعد از لغوِ انتشار از صفحه‌ی «محتوای اشتراکی»، وضعیتِ محلیِ دکمه‌ی اشتراک هم پاک می‌شود.
  static Future<void> forgetServerId(WidgetRef ref, String serverId) async {
    final m = _readPub(ref)..removeWhere((_, v) => v.id == serverId);
    await _writePub(ref, m);
  }

  /// آیا این مورد (قبلاً) منتشر شده؟ برای نمایشِ رنگِ آیکون.
  static bool isPublished(WidgetRef ref, String clientId) => _readPub(ref).containsKey(clientId);

  // ───────────── ساختِ پیش‌نویس ─────────────
  static bool canShareStory(SavedStory s) => ShareGuard.communityKind(s) != null;

  static _Draft? _storyDraft(WidgetRef ref, SavedStory s) {
    final kind = ShareGuard.communityKind(s);
    if (kind == null) return null;
    if (kind == 'youtube') {
      String url = '';
      for (final line in s.text.split('\n')) {
        final t = line.trim();
        if (RegExp(r'^https?://', caseSensitive: false).hasMatch(t)) {
          url = t;
          break;
        }
      }
      return _Draft(
        clientId: 'story:${s.id}',
        kind: 'youtube',
        title: s.title,
        lang: s.langCode,
        level: s.level,
        body: {'url': url},
        block: ShareGuard.scanText(s.title),
      );
    }
    final v = ShareGuard.check(ref.read(sharedPrefsProvider), s);
    return _Draft(
      clientId: 'story:${s.id}',
      kind: kind,
      title: s.title,
      lang: s.langCode,
      level: s.level,
      body: {
        'text': s.text,
        if (s.translations.isNotEmpty) 'translations': s.translations,
        if (s.words.isNotEmpty) 'words': s.words,
      },
      block: v.block,
      copyText: '${s.title}\n\n${s.text}'.trim(),
    );
  }

  static _Draft _grammarDraft(GrammarNote n) {
    final title = n.word.trim().isNotEmpty
        ? n.word.trim()
        : (n.sentence.trim().length > 60 ? '${n.sentence.trim().substring(0, 60)}…' : n.sentence.trim());
    final all = [
      title,
      n.sentence,
      n.markdown,
      for (final t in n.thread) ...[t.question, t.answer],
    ].join('\n');
    return _Draft(
      clientId: 'grammar:${n.id}',
      kind: 'grammar',
      title: title.isEmpty ? 'Grammar' : title,
      lang: n.langCode,
      level: '',
      body: {
        'word': n.word,
        'sentence': n.sentence,
        'markdown': n.markdown,
        'thread': [for (final t in n.thread) t.toJson()],
      },
      block: ShareGuard.scanText(all),
    );
  }

  // ───────────── نقطه‌های ورود ─────────────
  static Future<void> shareStory(BuildContext context, WidgetRef ref, SavedStory s) async {
    final d = _storyDraft(ref, s);
    if (d == null) return;
    await _openSheet(context, ref, d);
  }

  static Future<void> shareGrammar(BuildContext context, WidgetRef ref, GrammarNote n) =>
      _openSheet(context, ref, _grammarDraft(n));

  // ───────────── برگه‌ی اشتراک‌گذاری ─────────────
  static Future<void> _openSheet(BuildContext context, WidgetRef ref, _Draft d) {
    final c = context.appColors;
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: c.paper,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _ShareSheet(draft: d),
    );
  }

  static String errorText(BuildContext context, String? code) {
    switch (code) {
      case 'rate_limited':
        return ct(context, 'امروز به سقفِ انتشار رسیدی؛ فردا دوباره امتحان کن.',
            'Daily publishing limit reached — try again tomorrow.');
      case 'too_large':
        return ct(context, 'این متن برای انتشار خیلی بلند است.', 'This content is too large to share.');
      case 'too_short':
        return ct(context, 'داستان برای انتشار باید حداقل ۳۰۰ کلمه باشد.',
            'A story must be at least 300 words to be shared.');
      case 'not_shareable':
        return ct(context, 'این محتوا قابلِ اشتراک‌گذاری نیست.', 'This content cannot be shared.');
      case 'bad_url':
        return ct(context, 'فقط لینکِ یوتیوب قابلِ انتشار است.', 'Only YouTube links can be shared.');
      case 'not_found':
        return ct(context, 'این محتوا دیگر وجود ندارد.', 'This content no longer exists.');
      case 'network':
        return ct(context, 'اتصال برقرار نشد؛ اینترنت را چک کن.', 'Connection failed — check your internet.');
      default:
        return ct(context, 'مشکلی پیش آمد؛ کمی بعد دوباره امتحان کن.', 'Something went wrong — try again later.');
    }
  }
}

class _ShareSheet extends ConsumerStatefulWidget {
  final _Draft draft;
  const _ShareSheet({required this.draft});

  @override
  ConsumerState<_ShareSheet> createState() => _ShareSheetState();
}

class _ShareSheetState extends ConsumerState<_ShareSheet> {
  _Pub? _pub;
  bool _busy = false;
  String _msg = '';
  bool _msgErr = false;

  WidgetRef get _ref => ref;
  _Draft get _d => widget.draft;

  @override
  void initState() {
    super.initState();
    _pub = CommunityShare._readPub(_ref)[_d.clientId];
  }

  void _say(String m, {bool err = false}) {
    if (!mounted) return;
    setState(() {
      _msg = m;
      _msgErr = err;
    });
  }

  Future<void> _store(_Pub? p) async {
    final m = CommunityShare._readPub(_ref);
    if (p == null) {
      m.remove(_d.clientId);
    } else {
      m[_d.clientId] = p;
    }
    await CommunityShare._writePub(_ref, m);
    if (mounted) setState(() => _pub = p);
  }

  /// انتشار یا به‌روزرسانی (با محتوای فعلی).
  Future<void> _publish({required bool public}) async {
    if (_busy) return;
    if (_d.block != ShareBlock.none) {
      _say(ShareVerdict(_d.block).label(Localizations.localeOf(context).languageCode), err: true);
      return;
    }
    setState(() => _busy = true);
    final r = await CommunityApi.publish(
      clientId: _d.clientId,
      kind: _d.kind,
      title: _d.title,
      body: _d.body,
      lang: _d.lang,
      level: _d.level,
      public: public,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (!r.ok) {
      _say(CommunityShare.errorText(context, r.error), err: true);
      return;
    }
    final id = (r.data!['id'] ?? '').toString();
    final vis = (r.data!['visibility'] ?? (public ? 'public' : 'private')).toString();
    await _store(_Pub(id, vis == 'public'));
    if (!mounted) return;
    if ((r.data!['status'] ?? 'ok') == 'hidden') {
      _say(ct(context, 'این محتوا به‌خاطر گزارشِ کاربران مخفی شده است.',
          'This content was hidden after user reports.'), err: true);
    } else {
      _say(vis == 'public'
          ? ct(context, 'برای همه‌ی کاربران منتشر شد ✓', 'Shared with all users ✓')
          : ct(context, 'خصوصی شد؛ فقط خودت می‌بینی.', 'Now private — only you can see it.'));
    }
  }

  Future<void> _setVisibility(bool public) async {
    final p = _pub;
    if (p == null || _busy) return;
    if (public) return _publish(public: true); // انتشارِ مجدد با آخرین نسخه
    setState(() => _busy = true);
    final r = await CommunityApi.setVisibility(id: p.id, clientId: _d.clientId, public: false);
    if (!mounted) return;
    setState(() => _busy = false);
    if (!r.ok) {
      if (r.error == 'not_found') await _store(null);
      _say(CommunityShare.errorText(context, r.error), err: true);
      return;
    }
    await _store(_Pub(p.id, false));
    _say(ct(context, 'خصوصی شد؛ فقط خودت می‌بینی.', 'Now private — only you can see it.'));
  }

  Future<void> _unshare() async {
    final p = _pub;
    if (p == null || _busy) return;
    setState(() => _busy = true);
    final r = await CommunityApi.delete(id: p.id, clientId: _d.clientId);
    if (!mounted) return;
    setState(() => _busy = false);
    if (!r.ok && r.error != 'not_found') {
      _say(CommunityShare.errorText(context, r.error), err: true);
      return;
    }
    await _store(null);
    _say(ct(context, 'انتشار لغو شد و از بخشِ اشتراکی حذف شد.', 'Unshared — removed from the community.'));
  }

  Future<void> _copy() async {
    final t = _d.copyText;
    if (t == null) return;
    await Clipboard.setData(ClipboardData(text: t));
    _say(ct(context, 'متن کپی شد؛ هر جا خواستی بچسبان.', 'Copied — paste it anywhere.'));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final blocked = _d.block != ShareBlock.none;
    final ui = Localizations.localeOf(context).languageCode;
    final p = _pub;

    Widget btn(IconData icon, String label, VoidCallback? onTap, {bool primary = false, bool danger = false}) {
      final fg = primary ? Colors.white : (danger ? c.rose : c.ink);
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Material(
          color: primary ? c.gold : c.surface,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: _busy ? null : onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: primary ? c.gold : c.cardBorder),
              ),
              child: Row(children: [
                Icon(icon, size: 20, color: onTap == null ? fg.withOpacity(0.4) : fg),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(label,
                      style: TextStyle(color: fg, fontSize: 14, fontWeight: FontWeight.w700)),
                ),
              ]),
            ),
          ),
        ),
      );
    }

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 14, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                Icon(Icons.public, color: c.gold),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(ct(context, 'اشتراک‌گذاری این محتوا', 'Share this content'),
                      style: TextStyle(color: c.ink, fontSize: 16, fontWeight: FontWeight.w800)),
                ),
                if (_busy)
                  const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
              ]),
              const SizedBox(height: 4),
              Text(_d.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: c.inkSoft, fontSize: 12)),
              const SizedBox(height: 6),
              if (p != null)
                Container(
                  margin: const EdgeInsets.only(top: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(color: c.goldSoft, borderRadius: BorderRadius.circular(10)),
                  child: Text(
                    p.public
                        ? ct(context, 'وضعیت: عمومی — همه‌ی کاربران می‌بینند', 'Status: public — everyone can see it')
                        : ct(context, 'وضعیت: خصوصی — فقط خودت', 'Status: private — only you'),
                    style: TextStyle(color: c.ink, fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
              if (blocked)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(ShareVerdict(_d.block).label(ui),
                      style: TextStyle(color: c.rose, fontSize: 12.5, fontWeight: FontWeight.w700)),
                ),
              if (p == null)
                btn(Icons.ios_share, ct(context, 'انتشار برای همه‌ی کاربران', 'Publish for all users'),
                    blocked ? null : () => _publish(public: true),
                    primary: true),
              if (p != null) ...[
                if (p.public)
                  btn(Icons.lock_outline, ct(context, 'خصوصی کردن (مخفی از دیگران)', 'Make private'),
                      () => _setVisibility(false))
                else
                  btn(Icons.public, ct(context, 'عمومی کردن', 'Make public'),
                      blocked ? null : () => _setVisibility(true),
                      primary: true),
                btn(Icons.sync, ct(context, 'به‌روزرسانیِ نسخه‌ی منتشرشده', 'Update the published version'),
                    blocked ? null : () => _publish(public: p.public)),
                btn(Icons.link_off, ct(context, 'لغوِ انتشار (حذف از بخشِ اشتراکی)', 'Unshare (remove)'),
                    _unshare,
                    danger: true),
              ],
              if (_msg.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(_msg,
                      style: TextStyle(
                          color: _msgErr ? c.rose : c.teal, fontSize: 12.5, fontWeight: FontWeight.w700)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
