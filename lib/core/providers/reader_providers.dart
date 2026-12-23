import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

import '../../features/auth/providers/auth_provider.dart' show authStateProvider;

import '../community/admin_sync.dart';
import '../models/grammar_note.dart';
import '../models/saved_word.dart';
import '../storage/local_storage.dart';
import '../translate/translation_service.dart' show looksLikeGuardOutput;

// ═══════════════════════════════════════════════════════════════════
// ذخیره‌ی ماندگار برای سه دکمه‌ی «کارت مشترکِ انتخاب» (SelectionCard):
//   • ذخیره برای داستان بعدی   → savedWordsProvider
//   • افزودن به یادگیری گرامر  → grammarNotesProvider
//   • افزودن به جعبه‌ی لایتنر   → leitnerProvider
// قبلاً هر سه فقط در حافظه بودند و با بستن برنامه پاک می‌شدند.
// ═══════════════════════════════════════════════════════════════════

const String _kSavedKey = 'zflut-saved-story-words-v1';
const String _kGrammarKey = 'zflut-grammar-notes-v1';
const String _kLeitnerKey = 'zflut-leitner-words-v1';

/// 👤 شناسه‌ی کاربرِ واردشده (خالی = مهمان / خارج‌شده).
String _currentUid() {
  try {
    return Supabase.instance.client.auth.currentUser?.id ?? '';
  } catch (_) {
    return '';
  }
}

/// گرامرها برای هر حساب جدا ذخیره می‌شوند؛ کلیدِ بدونِ پسوند = مهمان.
String _grammarKey(String uid) =>
    uid.isEmpty ? _kGrammarKey : '$_kGrammarKey::$uid';

/// کلیدِ گرامرِ یک حسابِ دیگر؟ (نباید به ابرِ حسابِ فعلی برود)
bool isOtherUsersGrammarKey(String k) =>
    k.startsWith('$_kGrammarKey::') && k != _grammarKey(_currentUid());

/// جوابِ خالی / خروجیِ گارد (مثل «User Safety: safe») جواب حساب نمی‌شود و
/// هرگز در یادداشت‌های گرامر ذخیره نمی‌شود.
bool isBadGrammarAnswer(String answer) {
  final a = answer.trim();
  return a.isEmpty || looksLikeGuardOutput(a);
}

/// نرمال‌سازی برای مقایسه‌ی لغت‌ها (بدون حساسیت به حروف بزرگ/فاصله‌ی کناره‌ها).
String normWord(String s) => s.trim().toLowerCase();

List<Map<String, dynamic>> _readItems(LocalStorage s, String key) {
  final raw = s.readJson(key)['items'];
  if (raw is! List) return const [];
  return [
    for (final e in raw)
      if (e is Map) Map<String, dynamic>.from(e),
  ];
}

List<SavedWord> _readWords(LocalStorage s, String key) {
  final out = <SavedWord>[];
  for (final m in _readItems(s, key)) {
    try {
      out.add(SavedWord.fromJson(m));
    } catch (_) {
      // ردیف خراب را نادیده بگیر
    }
  }
  return out;
}

// ───────────────────────── ذخیره برای داستان بعدی ─────────────────────────
class SavedWordsNotifier extends StateNotifier<List<SavedWord>> {
  final LocalStorage _storage;

  SavedWordsNotifier(this._storage) : super(_readWords(_storage, _kSavedKey));

  void _set(List<SavedWord> next) {
    state = next;
    unawaited(_storage.writeJson(
        _kSavedKey, {'items': next.map((e) => e.toJson()).toList()}));
  }

  bool _same(SavedWord w, String word, String langCode) =>
      w.langCode == langCode && normWord(w.word) == normWord(word);

  void toggleSave(SavedWord word) {
    final exists = state.any((w) => _same(w, word.word, word.langCode));
    if (exists) {
      _set(state.where((w) => !_same(w, word.word, word.langCode)).toList());
    } else {
      _set([...state, word]);
    }
  }

  bool isSaved(String word, String langCode) =>
      state.any((w) => _same(w, word, langCode));

  /// ترجمه‌هایی که بعد از ذخیره رسیدند به همان لغت اضافه می‌شوند (بدون تغییر ترتیب/زمانِ ذخیره).
  void mergeTranslations(
      String word, String langCode, Map<String, String> tr) {
    final clean = {
      for (final e in tr.entries)
        if (e.value.trim().isNotEmpty) e.key: e.value.trim()
    };
    if (clean.isEmpty) return;
    var changed = false;
    final next = [
      for (final w in state)
        if (_same(w, word, langCode))
          () {
            final merged = {...w.translations, ...clean};
            if (merged.length == w.translations.length &&
                merged.entries.every((e) => w.translations[e.key] == e.value)) {
              return w;
            }
            changed = true;
            return w.copyWith(translations: merged);
          }()
        else
          w
    ];
    if (changed) _set(next);
  }

  /// حذفِ چندتایی (برای «پاک کردن همه» / «حذف انتخاب‌شده‌ها» در تب لغات ذخیره‌شده).
  void removeWords(Iterable<SavedWord> words) {
    final list = words.toList();
    if (list.isEmpty) return;
    _set(state
        .where((w) => !list.any((x) => _same(w, x.word, x.langCode)))
        .toList());
  }
}

final savedWordsProvider =
    StateNotifierProvider<SavedWordsNotifier, List<SavedWord>>(
  (ref) => SavedWordsNotifier(ref.read(localStorageProvider)),
);

// ───────────────────────── یادداشت‌های گرامر ─────────────────────────
class GrammarNotesNotifier extends StateNotifier<List<GrammarNote>> {
  final LocalStorage _storage;

  final String _uid;

  GrammarNotesNotifier(this._storage, [this._uid = ''])
      : super(_read(_storage, _uid));

  /// یادداشت‌های مهمان/نسخه‌ی قبلی، یک‌بار به اولین حسابِ واردشده منتقل می‌شوند.
  static void _claimGuestNotes(LocalStorage s, String uid) {
    if (uid.isEmpty || !s.containsKey(_kGrammarKey)) return;
    final mine = _readItems(s, _grammarKey(uid));
    final ids = {for (final m in mine) m['id']};
    unawaited(s.writeJson(_grammarKey(uid), {
      'items': [
        ...mine,
        for (final m in _readItems(s, _kGrammarKey))
          if (!ids.contains(m['id'])) m,
      ],
    }));
    unawaited(s.remove(_kGrammarKey));
  }

  static List<GrammarNote> _read(LocalStorage s, String uid) {
    _claimGuestNotes(s, uid);
    final out = <GrammarNote>[];
    for (final m in _readItems(s, _grammarKey(uid))) {
      try {
        final n = GrammarNote.fromJson(m);
        // پرسش‌وپاسخ‌های خراب/بی‌جوابِ ذخیره‌شده‌ی قبلی پاک می‌شوند
        final clean = n.thread.where((t) => !isBadGrammarAnswer(t.answer)).toList();
        out.add(clean.length == n.thread.length ? n : n.copyWith(thread: clean));
      } catch (_) {}
    }
    return out;
  }

  void _set(List<GrammarNote> next) {
    // 👑 اگر منتشر شده باشد، ویرایشِ گرامر خودکار به سرور می‌رود
    final before = {for (final n in state) n.id: n};
    for (final n in next) {
      final old = before[n.id];
      if (old != null) AdminSync.grammarEdited(old, n);
    }
    state = next;
    unawaited(_storage.writeJson(
        _grammarKey(_uid), {'items': next.map((e) => e.toJson()).toList()}));
  }

  bool hasNote(String word, String langCode) => state.any(
      (n) => n.langCode == langCode && normWord(n.word) == normWord(word));

  /// اگر همین لغت/عبارت قبلاً ذخیره شده باشد چیزی اضافه نمی‌شود.
  /// (یادداشت‌های بدون لغت — مثل تصحیحات «تمرین مکالمه» — همیشه اضافه می‌شوند.)
  void addNote(GrammarNote note) {
    if (note.word.trim().isNotEmpty && hasNote(note.word, note.langCode)) {
      return;
    }
    _set([note, ...state]);
  }

  /// متنِ واردشده توسطِ کاربر؛ همان متن در همان زبان دوباره ذخیره نمی‌شود.
  bool importNote(GrammarNote note) {
    String key(String s) => s.replaceAll(RegExp(r'\s+'), ' ').trim();
    final k = key(note.markdown);
    if (state.any((n) => n.langCode == note.langCode && key(n.markdown) == k)) {
      return false;
    }
    _set([note, ...state]);
    return true;
  }

  void editNote(String id, {required String title, required String markdown}) =>
      _set([
        for (final n in state)
          n.id == id
              ? n.copyWith(
                  title: title, markdown: markdown, updatedAt: DateTime.now())
              : n,
      ]);

  void removeNote(String id) => _set(state.where((n) => n.id != id).toList());

  void setTopic(String id, String topic) => _set([
        for (final n in state) n.id == id
            ? n.copyWith(topic: topic, updatedAt: DateTime.now())
            : n,
      ]);

  /// یک پرسش‌وپاسخ را به رشته‌ی همان یادداشت اضافه می‌کند (فوراً ذخیره می‌شود).
  /// ویرایش/رفرشِ یک پرسش: از ایندکسِ [index] به بعد حذف و با [item] جایگزین می‌شود.
  void replaceThreadFrom(String id, int index, GrammarThreadItem item) {
    if (isBadGrammarAnswer(item.answer)) return;
    _set([
        for (final n in state)
          if (n.id == id)
            n.copyWith(updatedAt: DateTime.now(), thread: [
              ...n.thread.take(index.clamp(0, n.thread.length)),
              item,
            ])
          else
            n,
      ]);
  }

  void appendThread(String id, GrammarThreadItem item) {
    if (isBadGrammarAnswer(item.answer)) return;
    _set([
      for (final n in state)
        if (n.id == id)
          n.copyWith(thread: [...n.thread, item], updatedAt: DateTime.now())
        else
          n,
    ]);
  }
}

final grammarNotesProvider =
    StateNotifierProvider<GrammarNotesNotifier, List<GrammarNote>>(
  (ref) {
    // با ورود/خروج/تعویضِ حساب، فهرست دوباره خوانده می‌شود
    ref.watch(authStateProvider.select((s) => s.valueOrNull?.session?.user.id));
    return GrammarNotesNotifier(ref.read(localStorageProvider), _currentUid());
  },
);

// ───────────────────────── جعبه‌ی لایتنر (ساده) ─────────────────────────
class LeitnerNotifier extends StateNotifier<List<SavedWord>> {
  final LocalStorage _storage;

  LeitnerNotifier(this._storage) : super(_readWords(_storage, _kLeitnerKey));

  void _set(List<SavedWord> next) {
    state = next;
    unawaited(_storage.writeJson(
        _kLeitnerKey, {'items': next.map((e) => e.toJson()).toList()}));
  }

  bool contains(String word, String langCode) => state.any(
      (w) => w.langCode == langCode && normWord(w.word) == normWord(word));

  void addToLeitner(SavedWord word) {
    if (contains(word.word, word.langCode)) return;
    _set([...state, word]);
  }
}

final leitnerProvider = StateNotifierProvider<LeitnerNotifier, List<SavedWord>>(
  (ref) => LeitnerNotifier(ref.read(localStorageProvider)),
);
