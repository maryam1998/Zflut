import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../community/admin_sync.dart';
import '../storage/big_story_store.dart';
import '../story/long_text_prep.dart';
import '../storage/local_storage.dart';
import '../storage/story_page_store.dart';

const String _kStoriesKey = 'zflut-saved-stories-v1';

/// نسخه‌ی پشتیبانِ سبک (هم در دستگاه و هم در حساب ابری می‌ماند) و فهرست شناسه‌ی
/// داستان‌هایی که کاربر عمداً حذف کرده — تا داستانی بی‌صدا گم نشود.
const String _kStoriesBackupKey = 'zflut-saved-stories-bak-v1';
const String _kStoriesDeletedKey = 'zflut-saved-stories-del-v1';
const int _kBackupFullLimit = 20000;

List<String> _strList(dynamic v) =>
    v is List ? [for (final w in v) w.toString()] : <String>[];

/// داستان‌های بلندتر از این (حرف) بدنه‌شان در BigStoryStore نگه‌داری می‌شود، نه در prefs.
const int _kBigTextChars = 120000;
const int _kPreviewChars = 3000;

/// داستانِ ذخیره‌شده در «کتابخانه‌ی من».
@immutable
class SavedStory {
  final String id;
  final String title;
  final String text;
  final String langCode;
  final String level;
  final String contentType;
  final List<String> words;
  final DateTime createdAt;

  /// ترجمه‌ی هر پاراگراف به زبان‌های انتخابی: کد زبان → لیست ترجمه‌ی پاراگراف‌ها
  final Map<String, List<String>> translations;

  /// یادداشت‌های کاربر درباره‌ی این داستان
  final String notes;

  /// علاقه‌مندی (ستاره)
  final bool favorite;

  /// بدنه (متن + ترجمه‌ها) در BigStoryStore است و در prefs فقط پیش‌نمایش مانده.
  final bool big;

  /// عکسِ صفحه‌های PDF این داستان: نام‌هایی مثل «o3» (اصلیِ صفحه‌ی ۴) و «t3» (ترجمه‌شده‌ی آن).
  /// خودِ عکس‌ها روی دیسک‌اند (StoryPageStore)، نه در prefs.
  final List<String> images;

  /// منبعِ متن: ai / pdf / photo / link / text (خالی = داستان‌های قدیمی)
  final String source;

  /// موضوعی که کاربر خودش برای کارتِ موضوعی انتخاب کرده (خالی = خودکار)
  final String topic;

  const SavedStory({
    required this.id,
    required this.title,
    required this.text,
    required this.langCode,
    required this.level,
    required this.contentType,
    required this.words,
    required this.createdAt,
    this.translations = const {},
    this.notes = '',
    this.favorite = false,
    this.big = false,
    this.images = const [],
    this.source = '',
    this.topic = '',
  });

  SavedStory copyWith({
    Map<String, List<String>>? translations,
    String? title,
    String? text,
    String? langCode,
    String? notes,
    bool? favorite,
    bool? big,
    List<String>? images,
    String? source,
    String? topic,
  }) =>
      SavedStory(
        id: id,
        title: title ?? this.title,
        text: text ?? this.text,
        langCode: langCode ?? this.langCode,
        level: level,
        contentType: contentType,
        words: words,
        createdAt: createdAt,
        translations: translations ?? this.translations,
        notes: notes ?? this.notes,
        favorite: favorite ?? this.favorite,
        big: big ?? this.big,
        images: images ?? this.images,
        source: source ?? this.source,
        topic: topic ?? this.topic,
      );

  /// نسخه‌ی سبک برای prefs: بدونِ متنِ کامل و ترجمه‌ها (آن‌ها در BigStoryStore‌اند).
  Map<String, dynamic> toLeanJson() => {
        'id': id,
        'title': title,
        'text': text.length > _kPreviewChars
            ? text.substring(0, _kPreviewChars)
            : text,
        'langCode': langCode,
        'level': level,
        'contentType': contentType,
        'words': words,
        'createdAt': createdAt.toIso8601String(),
        'translations': const <String, dynamic>{},
        'notes': notes,
        'favorite': favorite,
        'big': true,
        if (images.isNotEmpty) 'images': images,
        if (source.isNotEmpty) 'source': source,
        if (topic.isNotEmpty) 'topic': topic,
      };

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'text': text,
        'langCode': langCode,
        'level': level,
        'contentType': contentType,
        'words': words,
        'createdAt': createdAt.toIso8601String(),
        'translations': translations,
        'notes': notes,
        'favorite': favorite,
        if (images.isNotEmpty) 'images': images,
        if (source.isNotEmpty) 'source': source,
        if (topic.isNotEmpty) 'topic': topic,
      };

  factory SavedStory.fromJson(Map<String, dynamic> j) => SavedStory(
        id: (j['id'] ?? '').toString(),
        title: (j['title'] ?? '').toString(),
        text: (j['text'] ?? '').toString(),
        langCode: (j['langCode'] ?? 'en').toString(),
        level: (j['level'] ?? 'B1').toString(),
        contentType: (j['contentType'] ?? 'general').toString(),
        words: _strList(j['words']),
        createdAt:
            DateTime.tryParse((j['createdAt'] ?? '').toString()) ?? DateTime.now(),
        notes: (j['notes'] ?? '').toString(),
        favorite: j['favorite'] == true,
        big: j['big'] == true,
        images: _strList(j['images']),
        source: (j['source'] ?? '').toString(),
        topic: (j['topic'] ?? '').toString(),
        translations: {
          if (j['translations'] is Map)
            for (final e in (j['translations'] as Map).entries)
              e.key.toString(): _strList(e.value),
        },
      );
}

/// JSONِ بزرگ (چند ده داستان با متن و ترجمه) در isolateِ جدا ساخته می‌شود تا UI قفل نشود.
String _encodeJson(Map<String, dynamic> v) => jsonEncode(v);

/// بالاتر از این اندازه (تقریبی، حرف) کدگذاریِ JSON در isolateِ جدا انجام می‌شود.
const int _kIsolateEncodeChars = 60000;

/// تأخیرِ تجمیعِ نوشتن روی دیسک: چند تغییرِ پشتِ‌سرِهم (ستاره، یادداشت، ترجمه‌ی پاراگراف‌ها،
/// ذخیره‌ی خودکار) فقط یک‌بار نوشته می‌شوند. فهرستِ داخلِ برنامه همان لحظه عوض می‌شود.
const Duration _kPersistDelay = Duration(milliseconds: 700);

/// 🎁 متنِ آموزشیِ پیش‌فرض در «ذخیره‌شده‌ها» (برای همه‌ی کاربران: رایگان و Pro).
/// دقیقاً همان خروجیِ کپی/پیستِ این متن در داستان‌ساز ساخته می‌شود
/// (همان تابعِ جمله‌بندی و همان گروه‌بندیِ پاراگراف‌ها).
const String _kDefaultStoryId = 'zflut-default-pronouns-be-v1';
const String _kDefaultStoryRaw =
    '🙋 I, I am. 👉 You, You are. 👨 He, He is. 👩 She, She is. 👤 It, It is. '
    '👥 We, We are. 🫵 You, You are. 👨\u200D👩\u200D👧\u200D👦 They, They are.\n'
    '😊 Good. 🙋 I am good. 👉 You are good. 👨 He is good. 👩 She is good. '
    '👤 It is good. 👥 We are good. 🫵 You are good. '
    '👨\u200D👩\u200D👧\u200D👦 They are good.';

SavedStory _buildDefaultStory() {
  final sentences = splitSentencesText(_kDefaultStoryRaw);
  final paras = <String>[];
  for (var i = 0; i < sentences.length; i += kSentencesPerParagraph) {
    final end = i + kSentencesPerParagraph > sentences.length
        ? sentences.length
        : i + kSentencesPerParagraph;
    paras.add(sentences.sublist(i, end).join(' '));
  }
  return SavedStory(
    id: _kDefaultStoryId,
    title: 'I am · You are · He is · She is',
    text: paras.join('\n\n'),
    langCode: 'en',
    level: 'A1',
    contentType: 'reading',
    words: const [],
    createdAt: DateTime.now(),
  );
}

class StoryLibraryNotifier extends StateNotifier<List<SavedStory>>
    with WidgetsBindingObserver {
  final LocalStorage _storage;

  Timer? _persistTimer;
  bool _dirty = false;

  /// آخرین رشته‌ی نوشته‌شده برای هر کلید (برای ننوشتنِ دوباره‌ی بی‌تغییرها).
  final Map<String, String> _lastWritten = <String, String>{};

  /// شناسه‌ی داستان‌های بلندی که هنوز بدنه‌شان از دیتابیس نیامده (فعلاً فقط پیش‌نمایش دارند).
  /// تا آن موقع بدنه‌ی آن‌ها هرگز بازنویسی نمی‌شود.
  final Set<String> _pending = <String>{};

  /// امضای آخرین بدنه‌ی نوشته‌شده برای هر داستان (برای ننوشتنِ دوباره‌ی بی‌تغییرها).
  final Map<String, int> _bodySig = <String, int>{};

  /// شناسه‌ی داستان‌هایی که کاربر خودش حذف کرده (برای بازیابیِ نسخه‌ی پشتیبان).
  final Set<String> _deleted = <String>{};

  Future<void> _chain = Future<void>.value();

  StoryLibraryNotifier(this._storage) : super(_read(_storage)) {
    for (final s in state) {
      if (s.big) _pending.add(s.id);
    }
    _deleted.addAll(_readDeleted(_storage));
    // 🎁 متنِ پیش‌فرض: یک‌بار اضافه می‌شود؛ اگر کاربر حذفش کند دیگر برنمی‌گردد.
    if (!_deleted.contains(_kDefaultStoryId) &&
        !state.any((e) => e.id == _kDefaultStoryId)) {
      final d = _buildDefaultStory();
      _set(state.isEmpty ? [d] : [...state, d]);
    }
    if (_pending.isNotEmpty) unawaited(_hydrate());
    unawaited(AdminSync.resume());
    // داستانی از نسخه‌ی پشتیبان برگشته که در فهرست اصلی نبود → دوباره در اصلی نوشته شود
    final mainIds = _rawItems(_storage, _kStoriesKey)
        .map((e) => (e['id'] ?? '').toString())
        .toSet();
    if (state.any((e) => !mainIds.contains(e.id))) _set(state);
    try {
      WidgetsBinding.instance.addObserver(this);
    } catch (_) {}
  }

  /// برنامه به پس‌زمینه رفت/بسته شد → تغییرهای در صف همان لحظه نوشته شوند.
  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.paused ||
        s == AppLifecycleState.inactive ||
        s == AppLifecycleState.detached) {
      _flushNow();
    }
  }

  @override
  void dispose() {
    try {
      WidgetsBinding.instance.removeObserver(this);
    } catch (_) {}
    _flushNow();
    super.dispose();
  }

  static List<Map<String, dynamic>> _rawItems(LocalStorage s, String key) {
    final raw = s.readJson(key)['items'];
    if (raw is! List) return const [];
    return [
      for (final e in raw)
        if (e is Map) Map<String, dynamic>.from(e),
    ];
  }

  static Set<String> _readDeleted(LocalStorage s) {
    final raw = s.readJson(_kStoriesDeletedKey)['ids'];
    return raw is List ? {for (final e in raw) e.toString()} : <String>{};
  }

  static List<SavedStory> _read(LocalStorage s) {
    final out = <SavedStory>[];
    final seen = <String>{};
    final deleted = _readDeleted(s);
    void take(List<Map<String, dynamic>> raws, {required bool fromBackup}) {
      for (final e in raws) {
        try {
          final st = SavedStory.fromJson(e);
          if (st.id.isNotEmpty && seen.contains(st.id)) continue;
          if (fromBackup && deleted.contains(st.id)) continue;
          seen.add(st.id);
          out.add(st);
        } catch (_) {}
      }
    }

    take(_rawItems(s, _kStoriesKey), fromBackup: false);
    take(_rawItems(s, _kStoriesBackupKey), fromBackup: true);
    return out;
  }

  static int _sigOf(SavedStory s) {
    var n = 0;
    for (final l in s.translations.values) {
      for (final t in l) {
        n += t.length + 1;
      }
    }
    return Object.hash(s.text.length, s.text.hashCode, n, s.translations.length);
  }

  /// بدنه‌ی داستان‌های بلند را بعد از باز شدنِ برنامه (بدونِ مسدودکردنِ شروع) برمی‌گرداند.
  Future<void> _hydrate() async {
    for (final id in _pending.toList()) {
      if (!mounted) return;
      final body = await BigStoryStore.instance.get(id);
      if (!mounted) return;
      if (body == null) continue; // بدنه نیست → پیش‌نمایش می‌ماند و بازنویسی نمی‌شود
      final text = (body['text'] ?? '').toString();
      final tr = body['translations'];
      final translations =
          tr is Map<String, List<String>> ? tr : const <String, List<String>>{};
      state = [
        for (final e in state)
          e.id == id ? e.copyWith(text: text, translations: translations) : e,
      ];
      final cur = state.where((e) => e.id == id);
      if (cur.isNotEmpty) _bodySig[id] = _sigOf(cur.first);
      _pending.remove(id);
    }
  }

  void _set(List<SavedStory> next) {
    _deleted.removeAll(next.map((e) => e.id)); // دوباره ذخیره شد → دیگر «حذف‌شده» نیست
    state = next;
    _dirty = true;
    _persistTimer?.cancel();
    _persistTimer = Timer(_kPersistDelay, _flushNow);
  }

  /// نوشتنِ آخرین وضعیت (فقط یک‌بار برای چند تغییرِ پشتِ‌سرِهم) — به‌ترتیب و پشتِ نوشتنِ قبلی.
  void _flushNow() {
    _persistTimer?.cancel();
    _persistTimer = null;
    if (!_dirty) return;
    _dirty = false;
    final snapshot = state;
    _chain = _chain.then((_) => _persist(snapshot)).catchError((_) {});
  }

  /// مثلِ LocalStorage.writeJson، ولی JSONِ بزرگ در isolate ساخته می‌شود و اگر چیزی
  /// عوض نشده باشد اصلاً نوشته نمی‌شود.
  Future<void> _write(String key, Map<String, dynamic> value, int approxChars) async {
    String enc;
    if (!kIsWeb && approxChars > _kIsolateEncodeChars) {
      try {
        enc = await compute(_encodeJson, value);
      } catch (_) {
        enc = jsonEncode(value);
      }
    } else {
      enc = jsonEncode(value);
    }
    if (_lastWritten[key] == enc) return;
    await _storage.writeString(key, enc);
    _lastWritten[key] = enc;
  }

  /// ذخیره‌ی پیاپی و به‌ترتیب. داستانِ بلند اول در BigStoryStore نوشته می‌شود و
  /// فقط اگر نوشتن موفق بود نسخه‌ی سبک در prefs می‌ماند؛ وگرنه همان روشِ قدیمی (امن).
  Future<void> _persist(List<SavedStory> list) async {
    final items = <Map<String, dynamic>>[];
    var mainChars = 0;
    for (final s in list) {
      final offload = s.big || s.text.length > _kBigTextChars;
      if (!offload) {
        items.add(s.toJson());
        mainChars += _approxChars(s);
        continue;
      }
      if (_pending.contains(s.id)) {
        items.add(s.toLeanJson()); // بدنه دست‌نخورده می‌ماند
        mainChars += _kPreviewChars;
        continue;
      }
      final sig = _sigOf(s);
      var ok = _bodySig[s.id] == sig;
      if (!ok) {
        ok = await BigStoryStore.instance.put(s.id, s.text, s.translations);
        if (ok) _bodySig[s.id] = sig;
      }
      items.add(ok ? s.toLeanJson() : s.toJson());
      mainChars += ok ? _kPreviewChars : _approxChars(s);
    }
    await _write(_kStoriesKey, {'items': items}, mainChars);
    // نسخه‌ی پشتیبانِ سبک
    var bakChars = 0;
    final bak = <Map<String, dynamic>>[];
    for (final s in list) {
      final full = s.text.length <= _kBackupFullLimit && !_pending.contains(s.id);
      bak.add(full ? s.toJson() : s.toLeanJson());
      bakChars += full ? _approxChars(s) : _kPreviewChars;
    }
    await _write(_kStoriesBackupKey, {'items': bak}, bakChars);
    await _write(_kStoriesDeletedKey, {'ids': _deleted.toList()}, 0);
  }

  static int _approxChars(SavedStory s) {
    var n = s.text.length + s.notes.length + 200;
    for (final l in s.translations.values) {
      for (final t in l) {
        n += t.length;
      }
    }
    return n;
  }

  /// جدیدترین اول.
  void add(SavedStory s) => _set([s, ...state]);

  void update(SavedStory s) {
    for (final e in state) {
      if (e.id == s.id) {
        // 👑 اگر منتشر شده باشد، تغییرِ عنوان/متن خودکار به سرور می‌رود
        AdminSync.storyEdited(
            id: s.id, oldTitle: e.title, oldText: e.text, title: s.title, text: s.text);
      }
    }
    _set([for (final e in state) e.id == s.id ? s : e]);
  }

  void toggleFavorite(String id) => _set([
        for (final e in state)
          e.id == id ? e.copyWith(favorite: !e.favorite) : e,
      ]);

  void remove(String id) {
    _deleted.add(id);
    _pending.remove(id);
    _bodySig.remove(id);
    unawaited(BigStoryStore.instance.delete(id));
    unawaited(StoryPageStore.deleteStory(id));
    _set(state.where((s) => s.id != id).toList());
  }
}

final storyLibraryProvider =
    StateNotifierProvider<StoryLibraryNotifier, List<SavedStory>>(
  (ref) => StoryLibraryNotifier(ref.read(localStorageProvider)),
);

/// لغاتی که از «لغات ذخیره‌شده» با دکمه‌ی «افزودن به داستان‌ساز» فرستاده شده‌اند.
/// داستان‌ساز آن‌ها را برمی‌دارد و provider را دوباره null می‌کند.
@immutable
class StoryDraft {
  final String langCode;
  final List<String> words;
  const StoryDraft(this.langCode, this.words);
}

final storyDraftProvider = StateProvider<StoryDraft?>((ref) => null);
