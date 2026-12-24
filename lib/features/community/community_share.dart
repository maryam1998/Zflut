// 🌍 انتشارِ «خودکار» داستان‌های AI در بخشِ اشتراکیِ کاربران.
//
// • داستان و گرامر: دکمه‌ی اشتراک‌گذاری فقط برای کاربرِ Pro/VIP و مدیر (سرور هم بررسی می‌کند).
//   ویدیو و متن: دکمه‌ی اشتراک فقط برای مدیرِ برنامه (سرور تصمیم می‌گیرد؛ نامِ او نمایش داده نمی‌شود).
// • انتشارِ خودکارِ داستان حذف شده؛ فقط داستانِ ساخته‌شده با AI قابلِ اشتراک است (نمره شرط نیست).
// • سقفِ روزانه (۳ داستانِ عمومی)، تشخیصِ تکراری و فیلترِ کلماتِ رکیک سمتِ سرور (src/community.js) اعمال می‌شود.
// • قبل از ارسال، بازبینیِ آفلاینِ ShareGuard (جنسی/سیاسی/توهین/کپی‌رایت/طول) هم اجرا می‌شود.
// • هیچ AI اضافه‌ای صدا زده نمی‌شود.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/community/community_api.dart';
import '../../core/community/grammar_locks.dart';
import '../../core/topic_art/story_cover.dart';
import '../../core/topic_art/topic_art.dart';
import '../../core/models/grammar_note.dart';
import '../../core/providers/reader_providers.dart' show grammarNotesProvider;
import '../../core/providers/story_library_provider.dart';
import '../../core/storage/local_storage.dart' show sharedPrefsProvider;
import '../../core/usage/pro_status.dart';
import '../story/share_guard.dart';
import '../tabs/grammar_topic.dart' show grammarCardInfo, grammarCardKey;
import 'community_share_sheet.dart';

const String _kPubKey = 'zflut-community-pub-v1';

/// متنِ دوزبانه‌ی سبک (فارسی/عربی → فارسی؛ بقیه → انگلیسی).
String ct(BuildContext context, String fa, String en) {
  final ui = Localizations.localeOf(context).languageCode;
  return (ui == 'fa' || ui == 'ar') ? fa : en;
}

class _Pub {
  final String id;
  final bool public;
  const _Pub(this.id, this.public);
}

class CommunityShare {
  CommunityShare._();

  // ───────────── وضعیتِ محلیِ انتشار ─────────────
  static Map<String, _Pub> _readPubP(SharedPreferences p) {
    try {
      final raw = p.getString(_kPubKey);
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

  static Future<void> _writePubP(SharedPreferences p, Map<String, _Pub> m) async {
    await p.setString(
      _kPubKey,
      jsonEncode({for (final e in m.entries) e.key: {'id': e.value.id, 'pub': e.value.public}}),
    );
  }

  /// بعد از لغوِ انتشار از صفحه‌ی «محتوای اشتراکی»، وضعیتِ محلی هم پاک می‌شود.
  static Future<void> forgetServerId(WidgetRef ref, String serverId) async {
    final p = ref.read(sharedPrefsProvider);
    final m = _readPubP(p)..removeWhere((_, v) => v.id == serverId);
    await _writePubP(p, m);
  }

  /// آیا این مورد (قبلاً) منتشر شده؟
  static bool isPublished(WidgetRef ref, String clientId) =>
      _readPubP(ref.read(sharedPrefsProvider)).containsKey(clientId);

  /// فقط برای سازگاری با فایل‌های دیگر؛ دکمه‌ی اشتراک دیگر وجود ندارد.
  static bool canShareStory(SavedStory s) => ShareGuard.communityKind(s) != null;

  /// 🌍 آیا کاربر اجازه‌ی اشتراکِ داستان/گرامر دارد؟ (Pro/VIP یا مدیر؛ سرور هم دوباره بررسی می‌کند.)
  static Future<bool> canShareContent() async {
    if (ProStatus.isPro) return true;
    return CommunityApi.canShareVideo();
  }

  /// 📖 اشتراکِ داستانِ AI (فقط Pro/VIP و مدیر) — با تأییدِ خودِ کاربر.
  static Future<void> shareStory(BuildContext context, WidgetRef ref, SavedStory s) async {
    if (ShareGuard.communityKind(s) != 'story') return;
    if (!await CommunityApi.isAdmin()) return; // داستان: فقط مدیر
    if (!context.mounted) return;
    final clientId = 'story:${s.id}';
    if (isPublished(ref, clientId)) {
      _snack(context, ct(context, 'این داستان قبلاً به اشتراک گذاشته شده است.', 'This story is already shared.'));
      return;
    }
    final prefs = ref.read(sharedPrefsProvider);
    final verdict = ShareGuard.check(prefs, s);
    if (!verdict.ok) {
      final ui = Localizations.localeOf(context).languageCode;
      _snack(context, verdict.label(ui));
      return;
    }
    final score = ShareGuard.aiScoreOf(prefs, s.id);
    _warmArt(s.title); // تصویر پیش از انتشار ساخته/کش شود
    final spec = ShareSpec(
      kind: 'story',
      clientId: clientId,
      title: s.title,
      lang: s.langCode,
      initialLevel: s.level,
      category: s.contentType == 'reading' ? '' : s.contentType, // 🎭 ژانر
      body: {
        'text': s.text,
        if (s.words.isNotEmpty) 'words': s.words,
        if (score != null) 'score': score,
      },
    );
    await showCommunityShareSheet(context, ref, spec);
  }

  /// ثبتِ محلیِ «منتشر شد» (برای نمایشِ «به اشتراک گذاشته شد» روی کارت).
  static Future<void> rememberPublished(WidgetRef ref, String clientId, String serverId) async {
    final p = ref.read(sharedPrefsProvider);
    final m = _readPubP(p);
    m[clientId] = _Pub(serverId, true);
    await _writePubP(p, m);
  }

  static void _warmArt(String title) {
    final key = storyArtKey(title);
    if (key != null) TopicArtStore.instance.request(key);
  }

  static void _snack(BuildContext context, String text) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  /// لغوِ اشتراکِ موردی که خودم منتشر کرده‌ام (از سرور حذف می‌شود؛ نسخه‌ی خودم می‌ماند).
  static Future<void> _unshareOwn(BuildContext context, WidgetRef ref, String clientId) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(ct(ctx, 'اشتراک لغو شود؟ (نسخه‌ی خودت در کتابخانه می‌ماند.)',
            'Unshare this? (Your own copy stays in your library.)')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ct(ctx, 'انصراف', 'Cancel'))),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ct(ctx, 'لغوِ اشتراک', 'Unshare'))),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final prefs = ref.read(sharedPrefsProvider);
    final r = await CommunityApi.delete(clientId: clientId);
    // not_found = قبلاً از جای دیگری حذف شده؛ فقط وضعیتِ محلی پاک می‌شود
    if (!r.ok && r.error != 'not_found') {
      if (context.mounted) _snack(context, errorText(context, r.error));
      return;
    }
    await _writePubP(prefs, _readPubP(prefs)..remove(clientId));
    if (context.mounted) _snack(context, ct(context, 'اشتراک لغو شد.', 'Unshared.'));
  }

  // ───────────── 📚 اشتراکِ گرامر ─────────────
  /// 👑 اشتراکِ گرامر فقط برای مدیر است؛ بازبینیِ خودکار (سیاسی/اسپم/تکراری) دکمه‌ی او را غیرفعال نمی‌کند.
  /// فقط نکته‌ی تقریباً خالی رد می‌شود (سرور هم حداقل ۲۰ نویسه توضیح می‌خواهد).
  static bool grammarShareable(WidgetRef ref, GrammarNote n) => n.markdown.trim().length >= 20;

  static Future<void> shareGrammar(BuildContext context, WidgetRef ref, GrammarNote n) async {
    if (n.id.startsWith('cm:')) return; // خودش از جامعه ذخیره شده
    if (!await CommunityApi.isAdmin()) return; // گرامر: فقط مدیر
    if (!context.mounted) return;
    final clientId = 'grammar:${n.id}';
    if (isPublished(ref, clientId)) {
      await _unshareOwn(context, ref, clientId); // دوباره زدن = لغوِ اشتراک
      return;
    }
    if (!grammarShareable(ref, n)) return;
    final ui = Localizations.localeOf(context).languageCode;
    var key = grammarCardKey(n);
    if (key.startsWith('c:')) key = 'other'; // موضوعِ دستیِ کاربر برای دیگران معنا ندارد
    final thread = GrammarLocks.visible(
        ref.read(sharedPrefsProvider), clientId, [for (final t in n.thread) t.toJson()]); // 🔒 بدونِ قفل‌شده‌ها
    final w = n.word.trim();
    final sent = n.sentence.trim();
    final title = w.isNotEmpty
        ? w
        : (sent.isNotEmpty
            ? (sent.length > 80 ? '${sent.substring(0, 80)}…' : sent)
            : ct(context, 'تصحیحِ مکالمه', 'Conversation fix'));
    final spec = ShareSpec(
      kind: 'grammar',
      clientId: clientId,
      title: title,
      lang: n.langCode,
      category: key,
      categoryLabel: grammarCardInfo(key).label(ui),
      body: {
        'word': n.word,
        'sentence': n.sentence,
        'markdown': n.markdown,
        if (thread.isNotEmpty) 'thread': thread,
      },
    );
    await showCommunityShareSheet(context, ref, spec);
  }

  /// 👑 اشتراکِ «فقط یک» پرسش‌وپاسخ (همراهِ توضیحِ اصلیِ یادداشت). دوباره زدن = لغوِ اشتراک.
  static Future<void> shareGrammarQa(
    BuildContext context,
    WidgetRef ref, {
    required String qaId,
    required String lang,
    required String question,
    required String answer,
    required String word,
    required String sentence,
    required String markdown,
    String category = '',
    String categoryLabel = '',
  }) async {
    if (!await CommunityApi.isAdmin()) return;
    if (!context.mounted) return;
    if (isPublished(ref, qaId)) {
      await _unshareOwn(context, ref, qaId);
      return;
    }
    final q = question.trim();
    final spec = ShareSpec(
      kind: 'grammar',
      clientId: qaId,
      title: q.length > 80 ? '${q.substring(0, 80)}…' : q,
      lang: lang,
      category: category,
      categoryLabel: categoryLabel,
      body: {
        'word': word,
        'sentence': sentence,
        'markdown': markdown,
        'thread': [
          {'question': question, 'answer': answer}
        ],
      },
    );
    await showCommunityShareSheet(context, ref, spec);
  }

  /// لغوِ اشتراکِ تکی بدونِ پرسش (هنگامِ قفل کردن). false = ناموفق.
  static Future<bool> dropPublished(BuildContext context, WidgetRef ref, String clientId) async {
    if (!isPublished(ref, clientId)) return true;
    final prefs = ref.read(sharedPrefsProvider);
    final r = await CommunityApi.delete(clientId: clientId);
    if (!r.ok && r.error != 'not_found') {
      if (context.mounted) _snack(context, errorText(context, r.error));
      return false;
    }
    await _writePubP(prefs, _readPubP(prefs)..remove(clientId));
    return true;
  }

  // ───────────── 🎬 اشتراکِ ویدیو (فقط مدیر) ─────────────
  static Future<void> shareVideo(BuildContext context, WidgetRef ref, SavedStory s) async {
    if (s.contentType != 'youtube' || s.id.startsWith('cm:')) return;
    if (!await CommunityApi.canShareVideo()) return; // برای بقیه هیچ اتفاقی نمی‌افتد
    if (!context.mounted) return;
    final clientId = 'video:${s.id}';
    if (isPublished(ref, clientId)) {
      _snack(context, ct(context, 'این ویدیو قبلاً به اشتراک گذاشته شده است.', 'This video is already shared.'));
      return;
    }
    final url = s.text.trim();
    if (!ShareGuard.youtubeUrlOk(url)) {
      _snack(context, ct(context, 'فقط لینکِ یوتیوب قابلِ اشتراک است.', 'Only YouTube links can be shared.'));
      return;
    }
    final spec = ShareSpec(
      kind: 'youtube',
      clientId: clientId,
      title: s.title,
      lang: s.langCode,
      initialLevel: s.level,
      body: {'url': url},
    );
    await showCommunityShareSheet(context, ref, spec);
  }

  // ───────────── 📝 اشتراکِ متن (فقط مدیر؛ همان مجوزِ ویدیو) ─────────────
  static Future<void> shareText(BuildContext context, WidgetRef ref, SavedStory s) async {
    if (s.id.startsWith('cm:') || s.contentType == 'youtube') return;
    if (!await CommunityApi.isAdmin()) return; // متن: فقط مدیر
    if (!context.mounted) return;
    final clientId = 'text:${s.id}';
    if (isPublished(ref, clientId)) {
      await _unshareOwn(context, ref, clientId);
      return;
    }
    if (s.text.trim().isEmpty) return;
    _warmArt(s.title); // تصویر پیش از انتشار ساخته/کش شود
    final spec = ShareSpec(
      kind: 'text',
      clientId: clientId,
      title: s.title,
      lang: s.langCode,
      initialLevel: s.level,
      body: {'text': s.text},
    );
    await showCommunityShareSheet(context, ref, spec);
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
        return ct(context, 'این محتوا (به‌خاطرِ کلمه‌ی نامناسب یا محتوای حساس) قابلِ اشتراک‌گذاری نیست.',
            'This content cannot be shared (inappropriate words or sensitive content).');
      case 'not_allowed':
        return ct(context, 'اشتراکِ این نوع محتوا برای حسابِ تو فعال نیست.', 'Sharing this type of content is not enabled for your account.');
      case 'low_score':
        return ct(context, 'نمره‌ی کیفیتِ داستان برای انتشار کافی نیست.',
            'The story quality score is too low to be published.');
      case 'duplicate':
        return ct(context, 'این محتوا قبلاً منتشر شده است.', 'This content has already been published.');
      case 'not_found':
        return ct(context, 'این محتوا دیگر وجود ندارد.', 'This content no longer exists.');
      case 'network':
        return ct(context, 'اتصال برقرار نشد؛ اینترنت را چک کن.', 'Connection failed — check your internet.');
      default:
        return ct(context, 'مشکلی پیش آمد؛ کمی بعد دوباره امتحان کن.', 'Something went wrong — try again later.');
    }
  }
}

/// 👑 برچسبِ خاکستریِ «مدیر» روی محتوایی که فعلاً فقط مدیر می‌بیند.
Widget adminOnlyBadge(BuildContext context) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: Colors.grey.shade600, borderRadius: BorderRadius.circular(20)),
      child: Text(ct(context, 'مدیر', 'Admin'),
          style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w700)),
    );
