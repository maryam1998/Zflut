import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show compute, debugPrint;

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/paid_content.dart';
import '../models/daily_word.dart';
import '../usage/pro_status.dart';

/// مرحله‌ی «Primary School» در تبِ «دیکشنری من».
/// null = حالتِ عادی (همه‌ی لغات)، [kStagePrimary] = لغاتِ مدرسه‌ایِ A1.
const String kStagePrimary = 'primary';

/// مقاطعِ تحصیلیِ بعدی (فعلاً خالی؛ لغاتِ جدید بعداً اضافه می‌شود).
/// این‌ها به CEFR وصل نیستند و لغاتِ B2/C1/C2 را نشان نمی‌دهند.
const String kStageUpper = 'upper'; // Upper Secondary / Pre-University
const String kStageUniversity = 'university'; // University & Adults

/// برچسبِ چیپ (برای تغییرِ اسم فقط همین‌جا را عوض کن)
const String kPrimaryChipLabel = 'Primary School'; // A2
const String kPreschoolChipLabel = 'Preschool'; // A1
const String kLowerSecondaryChipLabel = 'Lower Secondary'; // B1
const String kUpperSecondaryChipLabel = 'Upper Secondary'; // B2
const String kUniversityChipLabel = 'University'; // C1

/// پیش‌فرضِ تبِ لغات: نمای CEFR (null). لمسِ چیپ‌های مقطع تحصیلی آن را به [kStagePrimary] می‌برد.
final wordsStageProvider = StateProvider<String?>((ref) => null);

/// سطحِ انتخاب‌شده‌ی مرحله‌ی Primary در تبِ لغات: 'A1'، 'A2' یا 'B1'
final primaryLevelProvider = StateProvider<String>((ref) => 'A1');

/// 🎒 چند مقطع هم‌زمان: سطح‌های اضافه (بعد از [primaryLevelProvider]) که با آن ترکیب می‌شوند.
/// خالی = فقط یک مقطع (رفتارِ قبلی). مقاطعِ فعال = [primaryActiveLevelsProvider].
final primaryMoreLevelsProvider =
    StateProvider<Set<String>>((ref) => const <String>{});

const List<String> _kPrimaryLevelOrder = ['A1', 'A2', 'B1', 'B2', 'C1'];

/// همه‌ی مقاطعِ انتخاب‌شده در تبِ لغات (به ترتیبِ A1 → B2)
final primaryActiveLevelsProvider = Provider<List<String>>((ref) {
  final main = ref.watch(primaryLevelProvider);
  final more = ref.watch(primaryMoreLevelsProvider);
  final set = <String>{main, ...more};
  return [
    for (final l in _kPrimaryLevelOrder)
      if (set.contains(l)) l,
  ];
});

/// موضوعِ بازِ مرحله‌ی Primary (null = شبکه‌ی موضوع‌ها)
final primaryTopicProvider = StateProvider<String?>((ref) => null);

class PrimaryTopic {
  final String key;
  final String fa;
  final String en;
  final List<DailyWord> words;

  /// تعدادِ لغاتِ موضوع. برای کاربرِ رایگان [words] خالی است (محتوا پولی و فقط روی سرور)،
  /// ولی تعداد از ایندکسِ کوچکِ داخلِ اپ می‌آید تا کارتِ قفل‌شده نشان داده شود.
  final int count;

  /// گروهِ موضوع در شبکه (مثلاً 'school' یا 'life')؛ خالی = بدونِ گروه‌بندی
  final String group;
  const PrimaryTopic({
    required this.key,
    required this.fa,
    required this.en,
    required this.words,
    int? count,
    this.group = '',
  }) : count = count ?? words.length;

  String label(String ui) => ui == 'fa' ? fa : en;
}

/// 🎒 Education stage پولی است:
///   • Pro → کلِ لغات از Worker (کشِ گوشی؛ بعد از اولین دانلود آفلاین هم باز می‌شود)
///   • رایگان → فقط نام و تعدادِ موضوع‌ها از `assets/data/primary_index.json` (کارتِ قفل‌شده)
/// اگر Pro باشد و نه کش باشد نه دانلود شود، [PrimaryUnavailable] پرتاب می‌شود تا صفحه
/// به‌جای چرخشِ بی‌پایان دکمه‌ی «تلاش دوباره» نشان دهد.
class PrimaryUnavailable implements Exception {
  const PrimaryUnavailable();
  @override
  String toString() => 'PrimaryUnavailable';
}

// ───────────── 💎 بسته‌ی آفلاینِ لغاتِ مقاطع تحصیلی ─────────────
// assets/data/pro_edu_bundle.bin (ساخته‌شده با scripts/build-pro-edu-bundle.mjs).
const String _eduBundleKey = 'lingova-pro-edu-v1';
Future<Map<String, dynamic>?>? _eduBundleLoad;

Map<String, dynamic>? _decodeEduBundle(Uint8List b) {
  final k = utf8.encode(_eduBundleKey);
  for (var i = 0; i < b.length; i++) {
    b[i] ^= k[i % k.length];
  }
  final m = jsonDecode(utf8.decode(b));
  return m is Map<String, dynamic> ? m : null;
}

Future<Map<String, dynamic>?> _bundledEdu(String key) async {
  try {
    _eduBundleLoad ??= () async {
      final data = await rootBundle.load('assets/data/pro_edu_bundle.bin');
      final b = Uint8List.fromList(
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
      return compute(_decodeEduBundle, b);
    }();
    final all = await _eduBundleLoad;
    final d = all?[key];
    return d is Map<String, dynamic> ? d : null;
  } catch (e) {
    debugPrint('primary edu bundle $key: $e');
    _eduBundleLoad = null; // دفعه‌ی بعد دوباره تلاش شود
    return null;
  }
}

Future<List<PrimaryTopic>> _loadPrimaryTopics(String level) async {
  if (ProStatus.isPro) {
    final key = 'primary-${level.toLowerCase()}';
    Map<String, dynamic>? j;
    // ⚡ مثلِ تبِ Talk: اگر نسخه‌ی کاملِ دانلودشده روی گوشی هست همان؛ وگرنه فوراً نسخه‌ی
    // داخلِ اپ (آفلاین) و دانلودِ نسخه‌ی کامل در پس‌زمینه (بعد از تمام‌شدن لیست خودکار تازه می‌شود).
    if (await PaidContent.hasBlobCache(key)) j = await PaidContent.blob(key);
    if (j == null) {
      j = await _bundledEdu(key);
      if (j != null) unawaited(PaidContent.prefetchEducation());
    }
    // آخرین راه: دانلودِ مستقیم (اگر نسخه‌ی داخلِ اپ هم نبود)
    j ??= await PaidContent.blob(key);
    final list = j?['topics'];
    if (list is! List) throw const PrimaryUnavailable();
    final out = <PrimaryTopic>[];
    for (final t in list) {
      final m = t as Map<String, dynamic>;
      out.add(PrimaryTopic(
        key: m['key']?.toString() ?? '',
        fa: m['fa']?.toString() ?? '',
        en: m['en']?.toString() ?? '',
        group: m['group']?.toString() ?? '',
        words: [
          for (final w in (m['words'] as List<dynamic>))
            DailyWord.fromJson(w as Map<String, dynamic>),
        ],
      ));
    }
    return out;
  }
  try {
    final raw = await rootBundle.loadString('assets/data/primary_index.json');
    final j = jsonDecode(raw) as Map<String, dynamic>;
    final list = (j['levels'] as Map<String, dynamic>)[level.toUpperCase()];
    return [
      for (final t in (list as List<dynamic>))
        PrimaryTopic(
          key: (t as Map)['key']?.toString() ?? '',
          fa: t['fa']?.toString() ?? '',
          en: t['en']?.toString() ?? '',
          group: t['group']?.toString() ?? '',
          words: const <DailyWord>[],
          count: (t['n'] as num?)?.toInt() ?? 0,
        ),
    ];
  } catch (_) {
    return const <PrimaryTopic>[];
  }
}

/// موضوع‌های Preschool (A1) — منبع: paid-content/education/primary-a1.json (روی سرور).
/// شناسه‌ی لغاتِ موجود همان شناسه‌ی اصلی است (علاقه‌مندی/خوانده‌شده یکی می‌ماند)،
/// لغاتِ جدید شناسه‌ی ۹۰۰۰۰۱ به بالا دارند.
/// با عوض‌شدنِ وضعیتِ Pro یا به‌روزشدنِ محتوای پولی دوباره بارگذاری می‌شود.
FutureProvider<List<PrimaryTopic>> _levelProvider(String level) =>
    FutureProvider<List<PrimaryTopic>>((ref) {
      ref.watch(isProProvider);
      ref.watch(paidRevisionProvider);
      return _loadPrimaryTopics(level);
    });

final primaryA1TopicsProvider = _levelProvider('A1');

/// موضوع‌های Primary A2 (لغاتِ جدید: ۹۱۰۰۰۱ به بالا).
final primaryA2TopicsProvider = _levelProvider('A2');

/// موضوع‌های Lower Secondary ▸ B1 (لغاتِ جدید: ۹۳۰۰۰۱ به بالا).
final primaryB1TopicsProvider = _levelProvider('B1');

/// موضوع‌های Upper Secondary ▸ B2 (لغاتِ جدید: ۹۴۰۰۰۱ به بالا).
final primaryB2TopicsProvider = _levelProvider('B2');

/// موضوع‌های University ▸ C1 (لغاتِ جدید: ۹۶۰۰۰۱ به بالا؛ منبع: primary-c1.json).
final primaryC1TopicsProvider = _levelProvider('C1');

/// موضوع‌های مقطعِ (یا مقاطعِ) انتخاب‌شده. با چند مقطع، موضوع‌های هم‌کلید (مثلاً home در A1 و A2)
/// یکی می‌شوند و لغاتشان بدونِ تکرار ترکیب می‌شود.
final primaryTopicsProvider = Provider<AsyncValue<List<PrimaryTopic>>>((ref) {
  AsyncValue<List<PrimaryTopic>> one(String lv) {
    switch (lv) {
      case 'C1':
        return ref.watch(primaryC1TopicsProvider);
      case 'B2':
        return ref.watch(primaryB2TopicsProvider);
      case 'B1':
        return ref.watch(primaryB1TopicsProvider);
      case 'A2':
        return ref.watch(primaryA2TopicsProvider);
      default:
        return ref.watch(primaryA1TopicsProvider);
    }
  }

  final lvls = ref.watch(primaryActiveLevelsProvider);
  if (lvls.length <= 1) return one(lvls.isEmpty ? 'A1' : lvls.first);

  final parts = [for (final l in lvls) one(l)];
  final withData = <List<PrimaryTopic>>[
    for (final p in parts)
      if (p.valueOrNull != null) p.valueOrNull!,
  ];
  if (withData.length < parts.length && parts.any((p) => p.isLoading)) {
    return const AsyncValue<List<PrimaryTopic>>.loading();
  }
  if (withData.isEmpty) {
    for (final p in parts) {
      if (p.hasError) return p;
    }
    return const AsyncValue<List<PrimaryTopic>>.loading();
  }
  final byKey = <String, PrimaryTopic>{};
  for (final list in withData) {
    for (final t in list) {
      final old = byKey[t.key];
      if (old == null) {
        byKey[t.key] = t;
        continue;
      }
      final seen = <String>{for (final w in old.words) w.sid};
      byKey[t.key] = PrimaryTopic(
        key: old.key,
        fa: old.fa,
        en: old.en,
        group: old.group,
        words: [
          ...old.words,
          for (final w in t.words)
            if (seen.add(w.sid)) w,
        ],
        // کاربرِ رایگان لغتی ندارد: تعداد از ایندکس جمع می‌شود
        count: (old.words.isEmpty && t.words.isEmpty)
            ? old.count + t.count
            : null,
      );
    }
  }
  return AsyncValue<List<PrimaryTopic>>.data(byKey.values.toList());
});

/// همه‌ی لغاتِ Primary (سطحِ انتخاب‌شده) بدونِ تکرار (لغتی که در دو موضوع هست یک‌بار می‌آید).
final primaryA1AllWordsProvider = Provider<List<DailyWord>>((ref) {
  final topics =
      ref.watch(primaryTopicsProvider).valueOrNull ?? const <PrimaryTopic>[];
  final seen = <String>{};
  final out = <DailyWord>[];
  for (final t in topics) {
    for (final w in t.words) {
      if (seen.add(w.sid)) out.add(w);
    }
  }
  return out;
});

/// شناسه‌ی لیستِ ذخیره‌ی «خوانده‌شده»‌ها در Education stage (همان listIdِ WordListView).
String primaryReadListId(List<String> levels) =>
    'words_primary_${levels.join('_').toLowerCase()}';

/// کلیدِ موضوعِ یک لغت در Education stage (null = پیدا نشد).
String? primaryTopicKeyOfSid(List<PrimaryTopic> topics, String sid) {
  for (final t in topics) {
    for (final w in t.words) {
      if (w.sid == sid) return t.key;
    }
  }
  return null;
}
