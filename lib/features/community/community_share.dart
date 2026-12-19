// 🌍 انتشارِ «خودکار» داستان‌های AI در بخشِ اشتراکیِ کاربران.
//
// • هیچ دکمه‌ی Share برای هیچ محتوایی وجود ندارد.
// • داستانِ ساخته‌شده با AI: نمره ≥ ۷ → خودکار عمومی؛ نمره < ۷ یا بدونِ نمره → فقط در کتابخانه‌ی خودِ کاربر.
// • سقفِ روزانه (۳ داستانِ عمومی)، تشخیصِ تکراری و فیلترِ کلماتِ رکیک سمتِ سرور (src/community.js) اعمال می‌شود.
// • قبل از ارسال، بازبینیِ آفلاینِ ShareGuard (جنسی/سیاسی/توهین/کپی‌رایت/طول) هم اجرا می‌شود.
// • هیچ AI اضافه‌ای صدا زده نمی‌شود.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/community/community_api.dart';
import '../../core/models/grammar_note.dart';
import '../../core/providers/story_library_provider.dart';
import '../../core/storage/local_storage.dart' show sharedPrefsProvider;
import '../story/share_guard.dart';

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

  // ───────────── دکمه‌ی اشتراک حذف شده (بدونِ عمل) ─────────────
  static Future<void> shareStory(BuildContext context, WidgetRef ref, SavedStory s) async {}

  static Future<void> shareGrammar(BuildContext context, WidgetRef ref, GrammarNote n) async {}

  // ───────────── انتشارِ خودکار ─────────────
  /// بعد از ساختِ داستانِ AI صدا زده می‌شود. هر شکستی بی‌صدا نادیده گرفته می‌شود
  /// (داستان در هر حال در کتابخانه‌ی کاربر است).
  static Future<void> autoPublishStory(
      SharedPreferences prefs, SavedStory s, int score) async {
    try {
      if (score < kMinShareScore) return;
      if (ShareGuard.communityKind(s) != 'story') return;
      await ShareGuard.markAiScore(prefs, s.id, score);
      if (!ShareGuard.check(prefs, s).ok) return;
      final clientId = 'story:${s.id}';
      final r = await CommunityApi.publish(
        clientId: clientId,
        kind: 'story',
        title: s.title,
        body: {
          'text': s.text,
          if (s.words.isNotEmpty) 'words': s.words,
          'score': score,
        },
        lang: s.langCode,
        level: s.level,
        public: true,
      );
      if (!r.ok) return;
      final id = (r.data?['id'] ?? '').toString();
      final vis = (r.data?['visibility'] ?? '').toString();
      // سقفِ روزانه پر بوده → سرور چیزی منتشر نکرده؛ داستان فقط محلی می‌ماند
      if (vis != 'public' || id.isEmpty) return;
      final m = _readPubP(prefs);
      m[clientId] = _Pub(id, true);
      await _writePubP(prefs, m);
    } catch (_) {/* ignore */}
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
      case 'low_score':
        return ct(context, 'نمره‌ی کیفیتِ داستان برای انتشار کافی نیست.',
            'The story quality score is too low to be published.');
      case 'duplicate':
        return ct(context, 'این داستان قبلاً منتشر شده است.', 'This story has already been published.');
      case 'not_found':
        return ct(context, 'این محتوا دیگر وجود ندارد.', 'This content no longer exists.');
      case 'network':
        return ct(context, 'اتصال برقرار نشد؛ اینترنت را چک کن.', 'Connection failed — check your internet.');
      default:
        return ct(context, 'مشکلی پیش آمد؛ کمی بعد دوباره امتحان کن.', 'Something went wrong — try again later.');
    }
  }
}
