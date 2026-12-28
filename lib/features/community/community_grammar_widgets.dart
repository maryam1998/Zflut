// 🌍 ویجت‌های «گرامرهای جامعه» که در چند صفحه استفاده می‌شوند:
//   • CommunityGrammarCard      — کارتِ فشرده‌ی گرامر (سطح، دسته، عنوان، پیش‌نمایش، ذخیره/بازدید)
//   • CommunityGrammarSection   — «از بقیه کاربران» زیرِ لیستِ هر زبانِ تبِ گرامر (۵ مورد + نمایش بیشتر)
//   • SavedCommunityGrammarList — چیپِ «گرامر» در کتابخانه (فقط گرامرهای ذخیره‌شده از جامعه؛ بدونِ Share)
//   • HomeSuggestions           — «پیشنهاد برای شما» (ردیف‌های افقیِ خودکار: ویدیو، داستان، گرامر، متن)
//
// 💰 همه‌ی این‌ها فقط D1 را می‌خوانند؛ هیچ AI/اعتباری مصرف نمی‌شود.
import '../../core/widgets/ai_answer_tools.dart';
import '../../core/text/bidi.dart';
import '../../core/text/grammar_card.dart';
import '../shell/widgets/spotlight_tour.dart' show TourTarget;
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sembast/blob.dart';
import 'package:shared_preferences/shared_preferences.dart' show SharedPreferences;

import '../../core/community/community_api.dart';
import '../../core/community/content_version.dart';
import '../../core/constants/level_colors.dart';
import '../../core/constants/topic_images.dart' show storyTopicImageFor;
import '../../core/constants/supported_languages.dart' show langDisplayName;
import '../../core/models/grammar_note.dart';
import '../../core/providers/language_selection_provider.dart';
import '../../core/providers/reader_providers.dart';
import '../../core/providers/story_library_provider.dart' show SavedStory;
import '../../core/storage/local_storage.dart' show sharedPrefsProvider;
import '../../core/theme/app_theme_colors.dart';
import '../../core/topic_art/story_cover.dart' show storyArtKey;
import '../../core/topic_art/topic_art.dart' show TopicArtStore;
import '../story/story_topic.dart' show storyCardKey;
import '../tabs/_hope_panel.dart' show autoDir, HopeCard, MiniMarkdown;
import '../tabs/grammar_topic.dart' show grammarCardInfo;
import 'yt_card_bits.dart';
import 'community_share.dart' show ct, CommunityShare, adminOnlyBadge;
import 'community_tab.dart' show showCommunityDetail, communityRequestProvider, CommunityRequest;

String _ui(BuildContext c) => Localizations.localeOf(c).languageCode;

/// **کلمه** → پررنگ (مانند تلگرام)
TextSpan _boldSpan(String s) {
  final parts = s.split('**');
  if (parts.length.isEven) return TextSpan(text: s); // ستاره‌ی بی‌جفت: همان متن
  return TextSpan(children: [
    for (var i = 0; i < parts.length; i++)
      TextSpan(text: parts[i], style: i.isOdd ? const TextStyle(fontWeight: FontWeight.w900) : null),
  ]);
}

Widget _pill(String t, Color bg, Color fg) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(t, style: TextStyle(color: fg, fontSize: 10.5, fontWeight: FontWeight.w800)),
    );

/// چیپِ سطحِ CEFR با رنگِ همان سطح در برنامه.
Widget communityLevelPill(String level) {
  final col = levelColor(level);
  return _pill(level, col.withOpacity(0.16), col);
}

// ───────────────────────── کارتِ فشرده ─────────────────────────
class CommunityGrammarCard extends StatelessWidget {
  final CommunityCard card;
  final VoidCallback onTap;
  final int? rank; // شماره‌ی گرد (صفحه‌ی اصلی)
  const CommunityGrammarCard({super.key, required this.card, required this.onTap, this.rank});

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final ui = _ui(context);
    final cat = card.category.isEmpty ? '' : grammarCardInfo(card.category).label(ui);
    return HopeCard(
      padding: const EdgeInsets.all(12),
      radius: 14,
      child: InkWell(
        onTap: onTap,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (rank != null)
              Container(
                width: 28,
                height: 28,
                margin: const EdgeInsetsDirectional.only(end: 10),
                alignment: Alignment.center,
                decoration: BoxDecoration(color: c.goldSoft, shape: BoxShape.circle),
                child: Text('$rank', style: TextStyle(color: c.gold, fontWeight: FontWeight.w900, fontSize: 13)),
              ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(spacing: 6, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                    if (card.audience == 'admin') adminOnlyBadge(context),
                    if (card.level.isNotEmpty) communityLevelPill(card.level),
                    if (cat.isNotEmpty) _pill(cat, c.goldSoft, c.ink),
                    if (card.lang.isNotEmpty) _pill(langDisplayName(context, card.lang), c.surfaceRead, c.inkSoft),
                  ]),
                  const SizedBox(height: 6),
                  Text(bidiIsolate(card.title),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textDirection: autoDir(card.title),
                      style: TextStyle(color: c.ink, fontSize: 14.5, fontWeight: FontWeight.w800)),
                  if (isGrammarSentenceNote(card.preview))
                    Consumer(builder: (_, ref, __) {
                      final tr = grammarPreviewTranslation(
                          card.preview, ref.watch(languageSelectionProvider).native);
                      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        for (final line in [tr, if (card.question.isNotEmpty) '💬 ${card.question}'])
                          if (line.isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(bidiIsolate(line, textDir(line)),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                textDirection: textDir(line),
                                style: TextStyle(color: c.inkSoft, fontSize: 12.5, height: 1.6)),
                          ],
                      ]);
                    })
                  else if (card.preview.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(bidiIsolate(grammarOrder(card.preview), autoDir(card.preview)),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textDirection: autoDir(card.preview),
                        style: TextStyle(color: c.inkSoft, fontSize: 12.5, height: 1.6)),
                  ],
                  if (kShowCommunityCounters) ...[
                  const SizedBox(height: 6),
                  Row(children: [
                    Icon(Icons.bookmark_border, size: 14, color: c.inkSoft),
                    const SizedBox(width: 2),
                    Text(ct(context, 'ذخیره ${card.saves}', 'Saved ${card.saves}'),
                        style: TextStyle(color: c.inkSoft, fontSize: 11)),
                    const SizedBox(width: 12),
                    Icon(Icons.remove_red_eye_outlined, size: 14, color: c.inkSoft),
                    const SizedBox(width: 2),
                    Text(ct(context, 'بازدید ${card.views}', 'Views ${card.views}'),
                        style: TextStyle(color: c.inkSoft, fontSize: 11)),
                  ]),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────── «از بقیه کاربران» (تبِ گرامر) ─────────────────────────
class CommunityGrammarSection extends ConsumerStatefulWidget {
  final String lang;
  final String category; // خالی = همه‌ی دسته‌ها
  const CommunityGrammarSection({super.key, required this.lang, this.category = ''});

  @override
  ConsumerState<CommunityGrammarSection> createState() => _CommunityGrammarSectionState();
}

class _CommunityGrammarSectionState extends ConsumerState<CommunityGrammarSection> {
  static const int _step = 5;
  final List<CommunityCard> _items = [];
  int _next = 0;
  bool _loading = true;
  bool _more = false;
  int _gen = 0;

  @override
  void initState() {
    super.initState();
    _load(reset: true);
  }

  @override
  void didUpdateWidget(covariant CommunityGrammarSection old) {
    super.didUpdateWidget(old);
    if (old.lang != widget.lang || old.category != widget.category) _load(reset: true);
  }

  Future<void> _load({required bool reset}) async {
    final gen = ++_gen;
    if (reset) {
      setState(() {
        _loading = true;
        _items.clear();
        _next = 0;
      });
    } else {
      setState(() => _more = true);
    }
    final r = await CommunityApi.list(
      kind: 'grammar',
      lang: widget.lang,
      category: widget.category,
      sort: 'popular',
      limit: _step,
      offset: reset ? 0 : _next,
      excludeMine: true,
    );
    if (!mounted || gen != _gen) return;
    setState(() {
      _loading = false;
      _more = false;
      if (r.ok) {
        final seen = _items.map((e) => e.id).toSet();
        _items.addAll(r.data!.items.where((e) => !seen.contains(e.id)));
        _next = r.data!.next;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))),
      );
    }
    if (_items.isEmpty) return const SizedBox.shrink(); // آفلاین/خالی: جای خالیِ اضافه نشان نده
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Icon(Icons.groups_outlined, size: 18, color: c.gold),
            const SizedBox(width: 6),
            Expanded(
              child: Text(ct(context, 'از بقیه کاربران', 'From other users'),
                  style: TextStyle(color: c.ink, fontSize: 14, fontWeight: FontWeight.w800)),
            ),
            TextButton(
              onPressed: () {
                ref.read(communityRequestProvider.notifier).state =
                    CommunityRequest(kind: 'grammar', lang: widget.lang);
                // تبِ جامعه با go_router باز می‌شود
                _goCommunity(context);
              },
              child: Text(ct(context, 'همه', 'All'), style: TextStyle(color: c.gold, fontWeight: FontWeight.w800)),
            ),
          ]),
          const SizedBox(height: 6),
          for (final it in _items)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: CommunityGrammarCard(card: it, onTap: () => showCommunityDetail(context, it)),
            ),
          if (_next > 0)
            _more
                ? const Center(child: Padding(padding: EdgeInsets.all(8), child: CircularProgressIndicator(strokeWidth: 2)))
                : OutlinedButton(
                    onPressed: () => _load(reset: false),
                    child: Text(ct(context, 'نمایش بیشتر', 'Show more')),
                  ),
        ],
      ),
    );
  }
}

// ───────────────────────── گرامرهای ذخیره‌شده از جامعه (کتابخانه) ─────────────────────────
class SavedCommunityGrammarList extends ConsumerStatefulWidget {
  const SavedCommunityGrammarList({super.key});

  @override
  ConsumerState<SavedCommunityGrammarList> createState() => _SavedCommunityGrammarListState();
}

class _SavedCommunityGrammarListState extends ConsumerState<SavedCommunityGrammarList> {
  final _search = TextEditingController();
  String? _open;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final ui = _ui(context);
    final all = [
      for (final n in ref.watch(grammarNotesProvider))
        if (n.id.startsWith('cm:')) n,
    ]..sort((a, b) => b.savedAt.compareTo(a.savedAt));
    final q = _search.text.trim().toLowerCase();
    final list = q.isEmpty
        ? all
        : [
            for (final n in all)
              if (n.word.toLowerCase().contains(q) ||
                  n.sentence.toLowerCase().contains(q) ||
                  n.markdown.toLowerCase().contains(q))
                n,
          ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: c.cardBorder),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(children: [
            Icon(Icons.search, size: 15, color: c.inkSoft),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                style: TextStyle(color: c.ink, fontSize: 13),
                decoration: InputDecoration(
                  hintText: ct(context, 'جستجو در گرامرهای ذخیره‌شده…', 'Search saved grammar…'),
                  hintStyle: TextStyle(color: c.inkSoft.withOpacity(0.6), fontSize: 13),
                  border: InputBorder.none,
                  isDense: true,
                ),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: c.gold.withOpacity(0.6)),
          ),
          child: Text(
            ct(
              context,
              'فقط گرامرهایی که از «محتوای پیشنهادی» ذخیره کرده‌ای اینجا می‌آید. نکته‌های خودت در تبِ گرامر هستند و از همان‌جا به اشتراک گذاشته می‌شوند.',
              'Only grammar notes you saved from Suggested content appear here. Your own notes live in the Grammar tab, where you can share them.',
            ),
            style: TextStyle(color: c.inkSoft, fontSize: 12, height: 1.7),
          ),
        ),
        const SizedBox(height: 10),
        if (list.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Text(
              all.isEmpty
                  ? ct(context, 'هنوز گرامری از جامعه ذخیره نکرده‌ای.', 'You have not saved any community grammar yet.')
                  : ct(context, 'چیزی پیدا نشد.', 'Nothing found.'),
              textAlign: TextAlign.center,
              style: TextStyle(color: c.inkSoft, fontSize: 13),
            ),
          )
        else
          for (final n in list)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _SavedCard(
                note: n,
                ui: ui,
                open: _open == n.id,
                onTap: () => setState(() => _open = _open == n.id ? null : n.id),
              ),
            ),
      ],
    );
  }
}

class _SavedCard extends StatelessWidget {
  final GrammarNote note;
  final String ui;
  final bool open;
  final VoidCallback onTap;
  const _SavedCard({required this.note, required this.ui, required this.open, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final title = note.word.trim().isNotEmpty ? note.word : note.sentence;
    final plain = note.markdown.replaceAll(RegExp(r'[#*_`>|~-]+'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
    return HopeCard(
      padding: const EdgeInsets.all(12),
      radius: 14,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(spacing: 6, runSpacing: 4, children: [
              if (note.level.isNotEmpty) communityLevelPill(note.level),
              _pill(langDisplayName(context, note.langCode), c.surfaceRead, c.inkSoft),
              _pill(ct(context, 'از جامعه', 'Community'), c.goldSoft, c.ink),
            ]),
            const SizedBox(height: 6),
            Text(title,
                maxLines: open ? 4 : 2,
                overflow: TextOverflow.ellipsis,
                textDirection: autoDir(title),
                style: TextStyle(color: c.ink, fontSize: 14.5, fontWeight: FontWeight.w800)),
            if (!open && plain.isNotEmpty) ...[
              const SizedBox(height: 3),
              Text(plain,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textDirection: autoDir(plain),
                  style: TextStyle(color: c.inkSoft, fontSize: 12.5, height: 1.6)),
            ],
            if (open) ...[
              const Divider(height: 18),
              Consumer(builder: (_, ref, __) {
                final native = ref.watch(languageSelectionProvider).native;
                final md = grammarSentenceBox(note.markdown, note.word, native);
                return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  if (isGrammarSentenceNote(note.markdown))
                    MiniMarkdown(text: md, code: note.langCode)
                  else
                    SelectableText(md,
                        textDirection: autoDir(md),
                        style: TextStyle(color: c.ink, fontSize: 13.5, height: 1.8)),
                  // 🌐 ترجمه به زبان‌های انتخابیِ کاربر (مثلِ تبِ گرامر)
                  AiAnswerTools(text: md, sourceLang: grammarAnswerLang(md, native)),
                  // ❓ پرسش‌وپاسخ‌ها زیرِ ترجمه
                  for (final t in note.thread) ...[
                    const SizedBox(height: 8),
                    Text.rich(_boldSpan('💬 ${t.question}'),
                        textDirection: autoDir(t.question),
                        style: TextStyle(color: c.ink, fontSize: 13.5, fontWeight: FontWeight.w600)),
                    if (t.answer.trim().isNotEmpty) MiniMarkdown(text: t.answer, code: note.langCode),
                  ],
                ]);
              }),
            ],
          ],
        ),
      ),
    );
  }
}

// ───────────────────────── صفحه‌ی اصلی: «پیشنهاد برای شما» ─────────────────────────
final RegExp _suggQLabel = RegExp(r'(?:💬\s*)?(?:پرسش|Question)\s*:');
final RegExp _suggTLabel = RegExp(r'(?:ترجمه|Translation)\s*:');

/// پیش‌نمایشِ گرامر را به «ترجمه» و «پرسش» جدا می‌کند تا هر کدام پاراگرافِ (و جهتِ) خودش را داشته باشد.
({String translation, String question}) _suggParts(String preview) {
  final q = _suggQLabel.firstMatch(preview);
  final t = _suggTLabel.firstMatch(preview);
  if (q == null && t == null) return (translation: '', question: preview.trim());
  String cut(RegExpMatch? m, RegExpMatch? other) {
    if (m == null) return '';
    final end = other != null && other.start > m.start ? other.start : preview.length;
    return preview.substring(m.start, end).trim();
  }

  // متنِ پیش از اولین برچسب دور ریخته نمی‌شود
  final first = [if (q != null) q.start, if (t != null) t.start].reduce((a, b) => a < b ? a : b);
  final head = preview.substring(0, first).trim();
  final question = cut(q, t);
  return (
    translation: cut(t, q),
    question: [if (head.isNotEmpty) head, if (question.isNotEmpty) question].join(' '),
  );
}

/// «جمله‌ای در کار نیست»: عنوانِ کارت همان متنِ پرسش است (سؤالِ مستقیم از AI).
bool _suggTitleIsQuestion(String title, String question) {
  String norm(String s) => s
      .replaceFirst(_suggQLabel, '')
      .replaceAll(RegExp(r'[#*_`>|~\-…؟?!.\s\u200C]+'), '')
      .toLowerCase();
  final a = norm(title), b = norm(question);
  if (a.isEmpty || a == b) return true;
  if (title == 'تصحیحِ مکالمه' || title == 'Conversation fix') return true;
  // عنوانِ بریده‌شده (…) یا پرسشِ فارسی/عربی/کوردی که در ادامه‌اش جواب آمده
  final asked = title.endsWith('…') || (title.contains('؟') && textDir(title) == TextDirection.rtl);
  return asked && a.length >= 8 && b.startsWith(a);
}

/// پرسشِ مستقیم از AI: پیش‌نمایش برچسبِ «پرسش» ندارد و متنش «جواب» است؛ خودِ پرسش همان عنوان است.
bool _suggTitleAsks(String title, String preview) {
  if (title.isEmpty || title == 'تصحیحِ مکالمه' || title == 'Conversation fix') return false;
  if (_suggQLabel.hasMatch(preview)) return false;
  if (title.contains('؟') || textDir(title) == TextDirection.rtl) return true;
  return !_suggTLabel.hasMatch(preview) && (title.contains('?') || title.endsWith('…'));
}

/// ویدیو، داستان و گرامر (برای زبان‌های یادگیریِ کاربر).
/// «همه» کاربر را به تبِ جامعه می‌برد. اگر هیچ محتوایی نبود (یا آفلاین)، چیزی نشان داده نمی‌شود.
class _SuggSnap {
  final int ts;
  final List<CommunityCard> videos;
  final List<CommunityCard> stories;
  final List<CommunityCard> grammar;
  final List<CommunityCard> texts;
  final String sig; // نسخه‌ی محتوایی که این فهرست‌ها از آن گرفته شده‌اند
  const _SuggSnap(this.ts, this.videos, this.stories, this.grammar, [this.texts = const [], this.sig = '']);

  _SuggSnap copyWith({int? ts, String? sig, List<CommunityCard>? videos, List<CommunityCard>? stories, List<CommunityCard>? grammar}) =>
      _SuggSnap(ts ?? this.ts, videos ?? this.videos, stories ?? this.stories, grammar ?? this.grammar, texts, sig ?? this.sig);
}

// ⚡ «پیشنهاد برای شما» — کشِ مشترکِ کلِ برنامه (نه وابسته به یک تب):
//  • هر تب یک نمونه‌ی تازه از HomeSuggestions می‌سازد، پس فهرست‌ها و درخواست‌ها باید بیرونِ State باشند؛
//    وگرنه هر جابه‌جایی بینِ تب‌ها دوباره از سرور می‌پرسید و صفحه را معطل می‌کرد.
//  • اول آخرین فهرستِ ذخیره‌شده (حافظه ← گوشی) فوراً نشان داده می‌شود؛ تازه‌سازی بی‌صدا در پس‌زمینه است.
//  • هر زبان‌کلید فقط یک درخواستِ هم‌زمان دارد؛ بعد از شکست ۳۰ ثانیه صبر می‌کند (شبکه‌ی ضعیف را نمی‌کوبد).
//  • هر ردیف (ویدیو/داستان/گرامر) به‌محضِ رسیدنِ پاسخِ خودش نشان داده می‌شود؛ منتظرِ کندترین نمی‌ماند.
//  • فقط روی گوشی ذخیره می‌شود (با پیشوندِ zflut-home-sugg- از همگام‌سازیِ ابری مستثناست).
final Map<String, _SuggSnap> _suggMem = {};
const String _kSuggPrefKeyOld = 'zflut-home-sugg-v1'; // قالبِ قدیمی (فقط یک کلید) — فقط خوانده می‌شود
const String _kSuggPrefKey = 'zflut-home-sugg-v2'; // {کلید: {t,v,s,g,x}} برای چند ترکیبِ زبان
const int _kSuggKeep = 4;
const int _kSuggFreshMs = 60 * 1000; // فقط وقتی نسخه‌ی محتوا نامعلوم است: تا ۱ دقیقه بدونِ درخواستِ جدید
const int _kSuggRetryMs = 30 * 1000; // بعد از شکست دوباره نپرس
final Map<String, int> _suggMutAt = {}; // شمارنده‌ی «نوشتن» هنگامِ آخرین تازه‌سازیِ کامل
final Map<String, int> _suggStartMut = {}; // شمارنده‌ی «نوشتن» هنگامِ شروعِ درخواستِ درحال‌اجرا
final Map<String, String> _suggStartSig = {}; // نسخه‌ی محتوا هنگامِ شروعِ درخواستِ درحال‌اجرا
final Map<String, int> _suggFailAt = {};
final Map<String, Future<void>> _suggInflight = {};
final Set<String> _suggDirty = {};
final ValueNotifier<int> _suggTick = ValueNotifier<int>(0);
SharedPreferences? _suggPrefs;
bool _suggPrefsRead = false;
int _suggAdminAskAt = 0;

_SuggSnap? _suggFromJson(Map<String, dynamic> j) {
  try {
    List<CommunityCard> l(dynamic v) => v is List
        ? [for (final e in v) if (e is Map) CommunityCard.fromJson(Map<String, dynamic>.from(e))]
        : <CommunityCard>[];
    final s = _SuggSnap((j['t'] as num?)?.toInt() ?? 0, l(j['v']), l(j['s']), l(j['g']), l(j['x']), (j['sig'] ?? '').toString());
    CommunityApi.seedStats(s.videos);
    return s;
  } catch (_) {
    return null;
  }
}

/// یک‌بار از گوشی می‌خواند (همزمان). قالبِ قدیمی هم برای کاربرانِ فعلی خوانده می‌شود تا اولین بازشدن هم فوری باشد.
void _suggReadPrefsOnce() {
  if (_suggPrefsRead) return;
  final p = _suggPrefs;
  if (p == null) return;
  _suggPrefsRead = true;
  try {
    final raw = p.getString(_kSuggPrefKey);
    if (raw != null && raw.isNotEmpty) {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      for (final e in m.entries) {
        final v = e.value;
        if (v is! Map || _suggMem.containsKey(e.key)) continue;
        final s = _suggFromJson(Map<String, dynamic>.from(v));
        if (s != null) _suggMem[e.key] = s;
      }
    }
    final old = p.getString(_kSuggPrefKeyOld);
    if (old != null && old.isNotEmpty) {
      final j = jsonDecode(old) as Map<String, dynamic>;
      final k = j['k'];
      if (k is String && !_suggMem.containsKey(k)) {
        final s = _suggFromJson(j);
        if (s != null) _suggMem[k] = s;
      }
    }
  } catch (_) {}
}

void _suggSavePrefs() {
  final p = _suggPrefs;
  if (p == null) return;
  try {
    final keys = _suggMem.keys.toList()..sort((a, b) => _suggMem[b]!.ts.compareTo(_suggMem[a]!.ts));
    p.setString(
      _kSuggPrefKey,
      jsonEncode({
        for (final k in keys.take(_kSuggKeep))
          k: {
            't': _suggMem[k]!.ts,
            'sig': _suggMem[k]!.sig,
            'v': [for (final c in _suggMem[k]!.videos) c.toJson()],
            's': [for (final c in _suggMem[k]!.stories) c.toJson()],
            'g': [for (final c in _suggMem[k]!.grammar) c.toJson()],
            'x': [for (final c in _suggMem[k]!.texts) c.toJson()],
          },
      }),
    );
  } catch (_) {}
}

void _suggPut(String key, _SuggSnap s) {
  _suggMem[key] = s;
  _suggSavePrefs();
  _suggTick.value++;
}

bool _suggDue(String key) {
  final s = _suggMem[key];
  if (s == null) return true;
  if ((_suggMutAt[key] ?? 0) != CommunityApi.mutations) return true; // انتشار/حذف/سنجاق شده
  final sig = CommunityApi.cacheSig;
  if (sig.isNotEmpty) return s.sig != sig; // نسخه عوض نشده → هیچ دانلودی
  return DateTime.now().millisecondsSinceEpoch - s.ts > _kSuggFreshMs;
}

/// تازه‌سازیِ بی‌صدا. هرگز استثنا نمی‌دهد و صفحه را معطل نمی‌کند.
/// [force] = بعد از نوشتنِ موفق (فقط اگر درخواستِ درحال‌اجرا قبل از آن شروع شده باشد دوباره می‌پرسد).
Future<void> _suggRefresh(List<String> langs, String key, {bool force = false}) {
  final running = _suggInflight[key];
  if (running != null) {
    if ((force && _suggStartMut[key] != CommunityApi.mutations) || _suggStartSig[key] != CommunityApi.cacheSig) {
      _suggDirty.add(key);
    }
    return running;
  }
  if (!force) {
    if (!_suggDue(key)) return Future<void>.value();
    final fa = _suggFailAt[key];
    if (fa != null && DateTime.now().millisecondsSinceEpoch - fa < _kSuggRetryMs) return Future<void>.value();
  }
  final f = _suggFetch(langs, key).whenComplete(() {
    _suggInflight.remove(key);
    if (_suggDirty.remove(key)) unawaited(_suggRefresh(langs, key, force: true));
  });
  _suggInflight[key] = f;
  return f;
}

Future<void> _suggFetch(List<String> langs, String key) async {
  _suggStartMut[key] = CommunityApi.mutations;
  _suggStartSig[key] = CommunityApi.cacheSig;
  try {
    // 👑 مدیر: داستان/گرامری که خودش به اشتراک گذاشته هم در صفحه‌ی اول دیده شود.
    // وضعیتِ مدیر اگر قبلاً معلوم شده باشد از حافظه می‌آید (بدونِ انتظارِ شبکه) و بی‌صدا دوباره سنجیده می‌شود.
    final known = CommunityApi.adminPeek();
    final bool isAdm;
    if (known != null) {
      isAdm = known;
      CommunityApi.isAdmin().then((v) {
        if (v != known) {
          _suggTick.value++;
          unawaited(_suggRefresh(langs, key, force: true));
        }
      }, onError: (_) {});
    } else {
      isAdm = await CommunityApi.isAdmin();
      _suggTick.value++;
    }

    var anyOk = false;
    var allOk = true;
    Future<void> one(Future<CommunityResult<({List<CommunityCard> items, int next})>> req, String kind) async {
      final r = await req;
      if (!r.ok) {
        allOk = false; // شکستِ شبکه، لیستِ قبلی را پاک نکند
        return;
      }
      anyOk = true;
      final items = r.data?.items ?? const <CommunityCard>[];
      final cur = _suggMem[key] ?? const _SuggSnap(0, [], [], []);
      _suggMem[key] = kind == 'youtube'
          ? cur.copyWith(videos: items)
          : (kind == 'story' ? cur.copyWith(stories: items) : cur.copyWith(grammar: items));
      _suggTick.value++; // همین ردیف همین حالا نشان داده شود
    }

    await Future.wait([
      one(CommunityApi.list(kind: 'youtube', sort: 'popular', limit: 8, home: true), 'youtube'),
      one(CommunityApi.list(kind: 'story', langs: langs, sort: 'popular', limit: 20, excludeMine: !isAdm, home: true, withText: true), 'story'),
      one(CommunityApi.list(kind: 'grammar', langs: langs, sort: 'popular', limit: 20, excludeMine: !isAdm, home: true), 'grammar'),
    ]);

    if (anyOk) {
      final cur = _suggMem[key]!;
      _suggMem[key] = allOk
          ? cur.copyWith(ts: DateTime.now().millisecondsSinceEpoch, sig: _suggStartSig[key])
          : cur;
      _suggSavePrefs();
      _suggTick.value++;
      // 📥 متن و ترجمه‌ها و لینک‌ها از قبل روی گوشی کش شوند
      final s = _suggMem[key]!;
      unawaited(CommunityApi.prefetchItems([...s.videos, ...s.stories, ...s.grammar]));
    }
    if (allOk) {
      _suggMutAt[key] = _suggStartMut[key] ?? CommunityApi.mutations;
      _suggFailAt.remove(key);
    } else {
      _suggFailAt[key] = DateTime.now().millisecondsSinceEpoch;
    }
  } catch (_) {
    _suggFailAt[key] = DateTime.now().millisecondsSinceEpoch;
  }
}

class HomeSuggestions extends ConsumerStatefulWidget {
  const HomeSuggestions({super.key});

  @override
  ConsumerState<HomeSuggestions> createState() => _HomeSuggestionsState();
}

class _HomeSuggestionsState extends ConsumerState<HomeSuggestions> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true; // با اسکرول نابود نشود → دوباره بارگذاری/پرش نداشته باشد

  bool _admin = false; // 👑 فقط مدیرِ برنامه (تصمیم با سرور)
  bool _edit = false; // 👑 حالتِ ویرایشِ ترتیب/حذف
  bool _hidden = false; // ▲▼ ردیف‌های پیشنهادی جمع شده‌اند (روی گوشی ذخیره می‌شود)
  static const String _kHiddenKey = 'zflut-home-sugg-collapsed';

  @override
  void initState() {
    super.initState();
    _suggPrefs ??= ref.read(sharedPrefsProvider);
    _suggReadPrefsOnce();
    _hidden = _suggPrefs?.getBool(_kHiddenKey) ?? false;
    final known = CommunityApi.adminPeek();
    if (known != null) {
      _admin = known; // ⚡ بدونِ درخواست
    } else {
      final now = DateTime.now().millisecondsSinceEpoch;
      if (now - _suggAdminAskAt > 20000) {
        _suggAdminAskAt = now; // با شبکه‌ی ضعیف با هر جابه‌جاییِ تب دوباره نپرس
        CommunityApi.isAdmin().then((v) {
          if (mounted && v) setState(() => _admin = true);
        }, onError: (_) {});
      }
    }
    CommunityApi.changes.addListener(_onChanged);
    _suggTick.addListener(_onTick);
    ContentVersion.watch();
    ContentVersion.value.addListener(_onVersion);
  }

  @override
  void dispose() {
    CommunityApi.changes.removeListener(_onChanged);
    _suggTick.removeListener(_onTick);
    ContentVersion.value.removeListener(_onVersion);
    ContentVersion.unwatch();
    super.dispose();
  }

  // بعد از انتشار/حذف/سنجاق، همین صفحه بدونِ بستنِ برنامه تازه می‌شود (درخواستِ مشترک؛ نه یکی برای هر تب)
  void _onChanged() {
    if (mounted && _langKey.isNotEmpty) {
      unawaited(_suggRefresh(ref.read(languageSelectionProvider).targets, _langKey, force: true));
    }
  }

  // نسخه‌ی محتوا روی سرور عوض شد → فهرست‌های تازه
  void _onVersion() {
    if (mounted && _langKey.isNotEmpty) {
      unawaited(_suggRefresh(ref.read(languageSelectionProvider).targets, _langKey));
    }
  }

  // فهرستِ مشترک تغییر کرد (پاسخِ سرور / ویرایشِ مدیر در تبِ دیگر) → همین نمونه هم نشان بدهد
  void _onTick() {
    if (!mounted) return;
    final s = _suggMem[_langKey];
    final adm = CommunityApi.adminPeek() == true;
    final changed = (s != null && !identical(s, _applied)) || adm != _admin;
    if (!changed) return;
    setState(() {
      if (s != null) _apply(s);
      _admin = adm;
    });
  }

  List<CommunityCard> _videos = const [];
  List<CommunityCard> _stories = const [];
  List<CommunityCard> _grammar = const [];
  List<CommunityCard> _texts = const [];
  bool _loaded = false;
  String _langKey = '';
  _SuggSnap? _applied;

  void _apply(_SuggSnap s) {
    _applied = s;
    _videos = s.videos;
    _stories = s.stories;
    _grammar = s.grammar;
    _texts = s.texts;
    _loaded = true;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final langs = ref.read(languageSelectionProvider).targets;
    final key = langs.join(',');
    if (key != _langKey) {
      _langKey = key;
      // ⚡ اول کش (فوری، بدونِ پرش)؛ اگر لازم بود بی‌صدا و در پس‌زمینه تازه می‌شود
      final snap = _suggMem[key];
      if (snap != null) _apply(snap);
      // 🔢 باز شدنِ صفحه: اول بررسیِ نسخه، بعد فقط در صورتِ تغییر دانلود
      unawaited(ContentVersion.check().then((_) => _suggRefresh(langs, key)));
    }
  }


  void _go(String kind) {
    ref.read(communityRequestProvider.notifier).state = CommunityRequest(kind: kind);
    _goCommunity(context);
  }

  // ───────────── 👑 ابزارِ مدیر ─────────────
  void _persist() {
    final s = _SuggSnap(_suggMem[_langKey]?.ts ?? DateTime.now().millisecondsSinceEpoch, _videos, _stories, _grammar, _texts,
        _suggMem[_langKey]?.sig ?? '');
    _applied = s;
    _suggPut(_langKey, s);
  }

  List<CommunityCard> _listOf(String kind) => kind == 'youtube' ? _videos : (kind == 'story' ? _stories : (kind == 'text' ? _texts : _grammar));

  void _setList(String kind, List<CommunityCard> l) {
    if (kind == 'youtube') {
      _videos = l;
    } else if (kind == 'story') {
      _stories = l;
    } else if (kind == 'text') {
      _texts = l;
    } else {
      _grammar = l;
    }
  }

  void _snack(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(m)));
  }

  /// با انگشت جابه‌جا شد → ترتیبِ جدید (برای همه‌ی کاربران) ذخیره می‌شود.
  Future<void> _reorder(String kind, int o, int n) async {
    final list = [..._listOf(kind)];
    if (n > o) n -= 1;
    if (o == n || o < 0 || o >= list.length) return;
    final it = list.removeAt(o);
    list.insert(n, it);
    setState(() => _setList(kind, list));
    _persist();
    final r = await CommunityApi.adminOrder([for (final e in list) e.id]);
    if (!r.ok) _snack(CommunityShare.errorText(context, r.error));
  }

  /// حذف از صفحه‌ی اشتراکِ بقیه (برای صاحبِ محتوا حذف نمی‌شود).
  Future<void> _removeFromCommunity(String kind, CommunityCard it) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(ct(ctx, 'این محتوا از صفحه‌ی اشتراکِ همه مخفی شود؟ (برای صاحبِ آن حذف نمی‌شود.)',
            'Hide this from the community page? (It is NOT deleted for its owner.)')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ct(ctx, 'انصراف', 'Cancel'))),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ct(ctx, 'مخفی شود', 'Hide'))),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final r = await CommunityApi.adminHide(it.id, true);
    if (!mounted) return;
    if (!r.ok) return _snack(CommunityShare.errorText(context, r.error));
    setState(() => _setList(kind, [for (final e in _listOf(kind)) if (e.id != it.id) e]));
    _persist();
    // جایگزینِ مورد بعدی از سرور (بی‌صدا؛ با درخواستِ مشترک)
    unawaited(_suggRefresh(ref.read(languageSelectionProvider).targets, _langKey, force: true));
  }

  Widget _removeBadge(String kind, CommunityCard it) => Material(
        color: Colors.black54,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => _removeFromCommunity(kind, it),
          child: const Padding(
            padding: EdgeInsets.all(5),
            child: Icon(Icons.visibility_off_outlined, size: 15, color: Colors.white),
          ),
        ),
      );

  /// 👑 ویرایشِ عنوان و متنِ کارت؛ برای همه‌ی کاربران ذخیره می‌شود.
  Future<void> _editCard(String kind, CommunityCard it) async {
    final got = await CommunityApi.item(it.id, requireServer: true);
    if (!mounted) return;
    final item = got.data;
    if (!got.ok || item == null) return _snack(CommunityShare.errorText(context, got.error));
    final grammar = kind == 'grammar';
    final field = grammar ? 'markdown' : (kind == 'youtube' ? '' : 'text');
    final md = field.isEmpty ? '' : (item.body[field] ?? '').toString();
    final native = ref.read(languageSelectionProvider).native;
    final note = grammar && isGrammarSentenceNote(md);
    final parts = grammarNoteParts(md, (item.body['word'] ?? '').toString(), native);
    final oldText = note ? parts.sentence : md;
    final oldTr = note ? parts.translation : grammarPreviewTranslation(md.replaceAll('\n', ' '), native);
    final thread = item.body['thread'];
    // «🧩»: پرسش = اولین پرسشِ رشته؛ پرسشِ مستقیم از AI: خودِ جمله‌ی پرسیده‌شده
    final oldQ = !grammar
        ? ''
        : note
            ? (thread is List && thread.isNotEmpty && thread.first is Map
                ? ((thread.first as Map)['question'] ?? '').toString()
                : '')
            : (item.body['sentence'] ?? '').toString();
    final title = TextEditingController(text: item.card.title);
    final text = TextEditingController(text: oldText);
    final tr = TextEditingController(text: oldTr);
    final question = TextEditingController(text: oldQ);
    // صفحه‌ی کامل (نه دیالوگ): صفحه‌ی سنگینِ پشت با باز شدنِ کیبورد دوباره چیده نمی‌شود
    final ok = await Navigator.of(context, rootNavigator: true).push<bool>(MaterialPageRoute<bool>(
      fullscreenDialog: true,
      builder: (ctx) {
        Widget input(TextEditingController ctl, String label, {int min = 1, int max = 4}) => TextField(
              controller: ctl,
              minLines: min,
              maxLines: max,
              textDirection: autoDir(ctl.text),
              decoration: InputDecoration(labelText: label),
            );
        return Scaffold(
          appBar: AppBar(
            title: Text(ct(ctx, 'ویرایش', 'Edit')),
            leading: IconButton(
              icon: const Icon(Icons.close),
              tooltip: ct(ctx, 'انصراف', 'Cancel'),
              onPressed: () => Navigator.pop(ctx, false),
            ),
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                TextField(
                  controller: title,
                  maxLength: 200,
                  textDirection: autoDir(title.text),
                  decoration: InputDecoration(labelText: ct(ctx, 'عنوان', 'Title')),
                ),
                if (field.isNotEmpty)
                  input(text, ct(ctx, 'متن', 'Text'), min: note ? 2 : 6, max: note ? 6 : 12),
                if (grammar) ...[
                  input(tr, ct(ctx, 'ترجمه', 'Translation')),
                  input(question, ct(ctx, 'پرسش', 'Question')),
                  const SizedBox(height: 8),
                  Text(ct(ctx, 'برای پررنگ‌شدن: **کلمه**', 'For bold: **word**'),
                      style: const TextStyle(fontSize: 12)),
                ],
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: () => Navigator.pop(ctx, true),
                  icon: const Icon(Icons.check),
                  label: Text(ct(ctx, 'ذخیره', 'Save')),
                ),
              ]),
            ),
          ),
        );
      },
    ));
    if (ok != true || !mounted) return;
    var newText = text.text;
    if (grammar) {
      final newTr = tr.text.trim() == oldTr.trim() ? null : tr.text;
      if (note) {
        final changed = text.text.trim() != oldText.trim() && text.text.trim().isNotEmpty;
        newText = grammarEditedMarkdown(md,
            sentence: changed ? text.text : null, translation: newTr, native: native);
      } else if (newTr != null) {
        newText = grammarEditedMarkdown(text.text, translation: newTr, native: native);
      }
    }
    final newQ = question.text.trim();
    final r = await CommunityApi.adminEdit(it.id, title.text.trim(), field.isEmpty ? null : newText,
        question: grammar && newQ != oldQ.trim() ? newQ : null);
    if (!mounted) return;
    if (!r.ok) return _snack(CommunityShare.errorText(context, r.error));
    _snack(ct(context, 'ذخیره شد ✓', 'Saved ✓'));
    unawaited(_suggRefresh(ref.read(languageSelectionProvider).targets, _langKey, force: true));
  }

  Widget _editBadge(String kind, CommunityCard it) => Material(
        color: Colors.black54,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => _editCard(kind, it),
          child: const Padding(
            padding: EdgeInsets.all(5),
            child: Icon(Icons.edit_outlined, size: 15, color: Colors.white),
          ),
        ),
      );

  // 🎨 کاورِ اختصاصیِ هر داستان: رنگ از شناسه، تصویر از ژانر/موضوع (آفلاین و بدونِ AI)
  static const List<List<Color>> _coverColors = [
    [Color(0xFF1B8578), Color(0xFF0F4C45)],
    [Color(0xFF7A5FA8), Color(0xFF3D3B6E)],
    [Color(0xFFD9752E), Color(0xFF8B3E1E)],
    [Color(0xFF3A7CA5), Color(0xFF1F3F63)],
    [Color(0xFFB85A72), Color(0xFF6E2A42)],
    [Color(0xFFC99A2E), Color(0xFF7A5A12)],
    [Color(0xFF2E9E7B), Color(0xFF17543F)],
    [Color(0xFF4B6584), Color(0xFF26324A)],
  ];

  Widget _storyBody(CommunityCard it) {
    final c = context.appColors;
    var hash = 0;
    for (final u in it.id.codeUnits) {
      hash = (hash * 31 + u) & 0x3fffffff;
    }
    final colors = _coverColors[hash % _coverColors.length];
    final key = storyCardKey(SavedStory(
      id: 'sugg:${it.id}',
      title: it.title,
      text: it.preview,
      langCode: it.lang,
      level: it.level,
      contentType: it.category.isEmpty ? 'story' : it.category,
      words: const [],
      createdAt: DateTime.fromMillisecondsSinceEpoch(it.created * 1000),
      source: 'ai',
    ));
    final asset = storyTopicImageFor(key) ?? storyTopicImageFor('other')!;
    // 🖼 تصویرِ خودِ داستان/متن فقط اگر آماده باشد (کشِ گوشی یا سرور؛ ساختِ تازه درخواست نمی‌شود)
    final artKey = storyArtKey(it.title);
    if (artKey != null) TopicArtStore.instance.peek(artKey);
    final genreImage = SizedBox.expand(
      child: Image.asset(
        asset,
        fit: BoxFit.cover,
        cacheWidth: 450,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, __, ___) => const Icon(Icons.auto_stories, size: 40, color: Colors.white),
      ),
    );
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(
        height: 108,
        decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors),
        ),
        child: Stack(children: [
          Positioned(
            left: -20 + (hash % 50).toDouble(),
            top: -30,
            child: const CircleAvatar(radius: 46, backgroundColor: Color(0x1AFFFFFF)),
          ),
          Positioned(
            right: -24,
            bottom: -34 + (hash % 20).toDouble(),
            child: const CircleAvatar(radius: 40, backgroundColor: Color(0x14FFFFFF)),
          ),
          if (artKey == null)
            Positioned.fill(child: genreImage)
          else
            Positioned.fill(
              child: ValueListenableBuilder<Blob?>(
                valueListenable: TopicArtStore.instance.watch(artKey),
                builder: (context, blob, _) => blob == null
                    ? genreImage
                    : Image.memory(
                        blob.bytes,
                        fit: BoxFit.cover,
                        cacheWidth: 450,
                        gaplessPlayback: true,
                        errorBuilder: (_, __, ___) => genreImage,
                      ),
              ),
            ),
          if (it.level.isNotEmpty)
            PositionedDirectional(bottom: 6, start: 6, child: _pill(it.level, Colors.black45, Colors.white)),
        ]),
      ),
      Expanded(
        child: Padding(
          padding: const EdgeInsets.all(9),
          child: Text(it.title,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              textDirection: autoDir(it.title),
              style: TextStyle(color: c.ink, fontSize: 12.5, fontWeight: FontWeight.w700, height: 1.3)),
        ),
      ),
    ]);
  }

  // 📚 کارتِ گرامر: بدونِ کاور
  Widget _grammarBody(CommunityCard it) {
    final c = context.appColors;
    final cat = it.category.isEmpty ? '' : grammarCardInfo(it.category).label(_ui(context));
    final parts = _suggParts(it.preview);
    // یادداشتِ «🧩 جمله»: جمله ← ترجمه ← پرسش
    final sentenceNote = isGrammarSentenceNote(it.preview);
    final asks = !sentenceNote && _suggTitleAsks(it.title, it.preview);
    final matches = !sentenceNote && parts.question.isNotEmpty && _suggTitleIsQuestion(it.title, parts.question);
    final onlyQuestion = asks || matches;
    // فقط پرسش: جوابی که بعد از پرسش آمده نشان داده نمی‌شود
    final fromTitle = onlyQuestion &&
        it.title.isNotEmpty &&
        it.title != 'تصحیحِ مکالمه' &&
        it.title != 'Conversation fix';
    final translation = sentenceNote
        ? grammarPreviewTranslation(it.preview, ref.read(languageSelectionProvider).native)
        : parts.translation;
    final question = fromTitle ? it.title : (sentenceNote ? it.question : parts.question);
    final body = TextStyle(color: c.inkSoft, fontSize: 12, height: 1.6);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (cat.isNotEmpty)
        Align(alignment: AlignmentDirectional.centerStart, child: _pill(cat, c.goldSoft, c.ink)),
      const SizedBox(height: 4),
      // ترتیب: جمله ← ترجمه ← پرسش (زیرِ ترجمه)؛ اگر جمله‌ای نبود فقط پرسش
      Expanded(
        // فونتِ بزرگِ گوشی: متنِ اضافه بریده می‌شود، بدونِ خطای سرریز
        child: SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (!onlyQuestion) ...[
              _grammarLine(it.title,
                  maxLines: 2,
                  style: TextStyle(color: c.ink, fontSize: 14.5, fontWeight: FontWeight.w800, height: 1.35)),
              if (translation.isNotEmpty) ...[
                const SizedBox(height: 1),
                _grammarLine(translation, maxLines: question.isEmpty ? 2 : 1, style: body),
              ],
            ],
            if (question.isNotEmpty) ...[
              const SizedBox(height: 1),
              _grammarLine(question.startsWith('💬') ? question : '💬 $question',
                  maxLines: onlyQuestion ? 4 : 2, style: body),
            ],
          ]),
        ),
      ),
      const SizedBox(height: 2),
      Padding(
        // مدیر: جا برای دکمه‌ی ویرایشِ گوشه‌ی کارت
        padding: EdgeInsetsDirectional.only(end: _admin ? 30 : 0),
        child: Row(children: [
          if (it.level.isNotEmpty) communityLevelPill(it.level),
          const Spacer(),
          _SuggSaveButton(key: ValueKey('save-${it.id}'), card: it),
        ]),
      ),
    ]);
  }

  // هر بخش جهتِ خودش را دارد و تکه‌های زبانِ دیگر ایزوله می‌شوند تا ترتیبِ کلمه‌ها به هم نریزد
  Widget _grammarLine(String text, {required int maxLines, required TextStyle style}) {
    final dir = textDir(text);
    return Text(bidiIsolate(text, dir),
        maxLines: maxLines,
        overflow: TextOverflow.ellipsis,
        textDirection: dir,
        style: style);
  }

  Widget _cardBox(String kind, CommunityCard it) {
    final c = context.appColors;
    return GestureDetector(
      onTap: () => showCommunityDetail(context, it),
      onLongPress: () => showCommunityDetail(context, it, forceSheet: true),
      child: Stack(fit: StackFit.passthrough, children: [Container(
        width: kind == 'youtube' ? 154 : (kind == 'grammar' ? 230 : 150),
        padding: EdgeInsets.all(kind == 'story' ? 0 : 10),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: c.cardBorder),
        ),
        child: kind == 'story'
            ? _storyBody(it)
            : kind == 'grammar'
            ? _grammarBody(it)
            : kind == 'youtube' && isYtCardUrl(it.url)
            ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                ytThumb(c, it.url, width: 130, height: 73),
                const SizedBox(height: 6),
                Expanded(
                  child: Text(it.title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      textDirection: autoDir(it.title),
                      style: TextStyle(color: c.ink, fontSize: 12.5, fontWeight: FontWeight.w700, height: 1.3)),
                ),
                YtStatsLine(url: it.url, size: 11),
              ])
            : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(kind == 'youtube' ? '▶️' : (kind == 'text' ? '📝' : '📖'), style: const TextStyle(fontSize: 18)),
                const SizedBox(height: 4),
                Expanded(
                  child: Text(it.title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      textDirection: autoDir(it.title),
                      style: TextStyle(color: c.ink, fontSize: 12.5, fontWeight: FontWeight.w700, height: 1.3)),
                ),
              ]),
      ),
        if (it.audience == 'admin') PositionedDirectional(top: 4, start: 4, child: adminOnlyBadge(context)),
        if (_admin) PositionedDirectional(bottom: 4, end: 4, child: _editBadge(kind, it)),
      ]),
    );
  }

  Widget _row(String title, String kind, List<CommunityCard> items) {
    final c = context.appColors;
    if (items.isEmpty) return const SizedBox.shrink();
    final edit = _admin && _edit;
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Text(title, style: TextStyle(color: c.ink, fontSize: 14, fontWeight: FontWeight.w800))),
          TextButton(
            onPressed: () => _go(kind),
            child: Text(ct(context, 'همه', 'All'), style: TextStyle(color: c.gold, fontWeight: FontWeight.w800)),
          ),
        ]),
        SizedBox(
          height: kind == 'youtube' ? 196 : (kind == 'story' ? 180 : (kind == 'grammar' ? 154 : 92)),
          child: edit
              // 👑 نگه دار و بکش تا جابه‌جا شود
              ? ReorderableListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: items.length,
                  onReorder: (o, n) => _reorder(kind, o, n),
                  proxyDecorator: (child, _, __) => Material(color: Colors.transparent, elevation: 6, child: child),
                  itemBuilder: (_, i) {
                    final it = items[i];
                    return Padding(
                      key: ValueKey('hs-${it.id}'),
                      padding: const EdgeInsetsDirectional.only(end: 10),
                      child: Stack(children: [
                        AbsorbPointer(child: _cardBox(kind, it)),
                        PositionedDirectional(top: 4, end: 4, child: _removeBadge(kind, it)),
                        PositionedDirectional(bottom: 4, end: 4, child: _editBadge(kind, it)),
                      ]),
                    );
                  },
                )
              : _AutoScrollRow(
                  itemCount: items.length,
                  step: (kind == 'youtube' ? 154.0 : (kind == 'grammar' ? 230.0 : 150.0)) + 10,
                  itemBuilder: (_, i) => _cardBox(kind, items[i]),
                ),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    // تغییرِ زبان‌های مقصد → فهرست‌ها دوباره گرفته شوند
    ref.listen(languageSelectionProvider, (_, next) {
      final key = next.targets.join(',');
      if (key != _langKey) {
        _langKey = key;
        // ⚡ اگر برای این زبان‌ها کش داریم فوراً نشان بده؛ بعد در پس‌زمینه تازه شود
        final snap = _suggMem[key];
        if (snap != null) setState(() => _apply(snap));
        unawaited(_suggRefresh(next.targets, key));
      }
    });
    if (!_loaded || (_videos.isEmpty && _stories.isEmpty && _grammar.isEmpty && _texts.isEmpty)) {
      return const SizedBox.shrink();
    }
    final c = context.appColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TourTarget(
          id: 'cv_suggest',
          child: Row(children: [
          Flexible(
            child: Text(ct(context, 'پیشنهاد برای شما', 'Suggested for you'),
                style: TextStyle(color: c.ink, fontSize: 16, fontWeight: FontWeight.w900)),
          ),
          const SizedBox(width: 6),
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: _hidden ? ct(context, 'نمایش', 'Show') : ct(context, 'جمع کردن', 'Collapse'),
            onPressed: () {
              setState(() => _hidden = !_hidden);
              _suggPrefs?.setBool(_kHiddenKey, _hidden);
            },
            icon: Icon(_hidden ? Icons.keyboard_arrow_down_rounded : Icons.keyboard_arrow_up_rounded,
                size: 24, color: c.gold),
          ),
          const Spacer(),
          // 👑 فقط مدیر: ویرایشِ ترتیب (کشیدن با انگشت) و حذف از صفحه‌ی اشتراک
          if (_admin && !_hidden)
            TextButton.icon(
              onPressed: () => setState(() => _edit = !_edit),
              icon: Icon(_edit ? Icons.check_circle_outline : Icons.edit_outlined, size: 16, color: c.gold),
              label: Text(_edit ? ct(context, 'پایان', 'Done') : ct(context, 'ویرایش', 'Edit'),
                  style: TextStyle(color: c.gold, fontWeight: FontWeight.w800)),
            ),
        ])
        ),
        if (_admin && _edit && !_hidden)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              ct(context, 'کارت را نگه دار و بکش تا جابه‌جا شود · 👁‍🗨 = حذف از صفحه‌ی اشتراک',
                  'Press and hold a card, then drag to reorder · eye icon = remove from community'),
              style: TextStyle(color: c.inkSoft, fontSize: 11.5),
            ),
          ),
        if (!_hidden) ...[
          _row(ct(context, 'ویدیوها', 'Videos'), 'youtube', _videos),
          _row(ct(context, 'داستان', 'Stories'), 'story', _stories),
          _row(ct(context, 'گرامر', 'Grammar'), 'grammar', _grammar),
        ],
      ],
    );
  }
}

// ↔️ ردیفِ افقی با حرکتِ خودکار؛ با لمسِ کاربر متوقف می‌شود و بعد ادامه می‌دهد
class _AutoScrollRow extends StatefulWidget {
  final int itemCount;
  final double step; // عرضِ کارت + فاصله
  final IndexedWidgetBuilder itemBuilder;
  const _AutoScrollRow({required this.itemCount, required this.step, required this.itemBuilder});

  @override
  State<_AutoScrollRow> createState() => _AutoScrollRowState();
}

class _AutoScrollRowState extends State<_AutoScrollRow> {
  final ScrollController _ctrl = ScrollController();
  Timer? _timer;
  bool _touching = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  void _start() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 3), (_) => _next());
  }

  void _next() {
    // تبِ پنهان، صفحه‌ی زیرِ صفحه‌ی دیگر، یا «حذفِ انیمیشن» در گوشی → حرکت نکن
    if (!mounted || _touching || !_ctrl.hasClients) return;
    if (!TickerMode.of(context) || MediaQuery.of(context).disableAnimations) return;
    if (ModalRoute.of(context)?.isCurrent == false) return;
    final p = _ctrl.position;
    if (p.maxScrollExtent <= 0 || p.isScrollingNotifier.value) return;
    final atEnd = p.pixels >= p.maxScrollExtent - 1;
    final target = atEnd ? 0.0 : (p.pixels + widget.step).clamp(0.0, p.maxScrollExtent).toDouble();
    _ctrl.animateTo(target, duration: const Duration(milliseconds: 700), curve: Curves.easeInOut);
  }

  void _release() {
    _touching = false;
    _start(); // بعد از برداشتنِ انگشت، دوباره ۳ ثانیه صبر
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
        onPointerDown: (_) => _touching = true,
        onPointerUp: (_) => _release(),
        onPointerCancel: (_) => _release(),
        child: ListView.separated(
          controller: _ctrl,
          scrollDirection: Axis.horizontal,
          itemCount: widget.itemCount,
          separatorBuilder: (_, __) => const SizedBox(width: 10),
          itemBuilder: widget.itemBuilder,
        ),
      );
}

void _goCommunity(BuildContext context) => GoRouter.of(context).go('/community');

/// 🚩 «ذخیره» روی خودِ کارتِ گرامرِ صفحه‌ی اول (همان ذخیره‌ی محلیِ صفحه‌ی جزئیات، بدونِ AI).
class _SuggSaveButton extends ConsumerStatefulWidget {
  final CommunityCard card;
  const _SuggSaveButton({super.key, required this.card});

  @override
  ConsumerState<_SuggSaveButton> createState() => _SuggSaveButtonState();
}

class _SuggSaveButtonState extends ConsumerState<_SuggSaveButton> {
  bool _busy = false;

  Future<void> _save() async {
    if (_busy) return;
    final card = widget.card;
    final id = 'cm:${card.id}';
    // پیش از await گرفته می‌شوند: کارت ممکن است با اسکرولِ خودکار از صفحه برود
    final box = ProviderScope.containerOf(context, listen: false);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final saved = ct(context, 'در کتابخانه‌ی تو ذخیره شد ✓', 'Saved to your library ✓');
    final exists = ct(context, 'این لغت/عبارت از قبل در یادداشت‌های گرامرت هست.',
        'This word is already in your grammar notes.');
    final failed = ct(context, 'ذخیره نشد؛ اینترنت را بررسی کن.', 'Could not save. Check your connection.');
    void say(String m) => messenger?.showSnackBar(SnackBar(content: Text(m)));
    setState(() => _busy = true);
    final r = await CommunityApi.item(card.id, known: card);
    if (mounted) setState(() => _busy = false);
    final item = r.data;
    if (item == null) {
      say(failed);
      return;
    }
    final b = item.body;
    box.read(grammarNotesProvider.notifier).addNote(GrammarNote(
          id: id,
          word: (b['word'] ?? '').toString(),
          sentence: (b['sentence'] ?? '').toString(),
          markdown: (b['markdown'] ?? '').toString(),
          langCode: card.lang.isEmpty ? 'en' : card.lang,
          savedAt: DateTime.now(),
          thread: <GrammarThreadItem>[
            if (b['thread'] is List)
              for (final t in b['thread'] as List)
                if (t is Map) GrammarThreadItem.fromJson(Map<String, dynamic>.from(t)),
          ],
          level: card.level,
        ));
    if (!box.read(grammarNotesProvider).any((n) => n.id == id)) {
      say(exists);
      return;
    }
    unawaited(CommunityApi.markSaved(card.id)); // فقط شمارنده
    say(saved);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final done = ref.watch(grammarNotesProvider).any((n) => n.id == 'cm:${widget.card.id}');
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: done ? () {} : _save,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (_busy)
            SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: c.gold))
          else
            Icon(done ? Icons.bookmark : Icons.bookmark_border, size: 18, color: done ? c.gold : c.inkSoft),
          const SizedBox(width: 4),
          Text(done ? ct(context, 'ذخیره شد', 'Saved') : ct(context, 'ذخیره', 'Save'),
              style: TextStyle(color: c.inkSoft, fontSize: 12, fontWeight: FontWeight.w700)),
        ]),
      ),
    );
  }
}

