// 📁 مسیر: lib/core/providers/native_sync_provider.dart
//
// هماهنگ‌سازی اپ با بخش اندروید (معادل کدی که در Hope داخل PhrasebookMain.jsx و
// savedStoryHandlers.js بود):
//  • صفِ لغت‌هایی که از پنل شناور ذخیره شده‌اند ← «ذخیره برای داستان» / «گرامر» / «لایتنر»
//  • زیرنویس‌های ذخیره‌شده‌ی یوتیوب ← کتابخانه‌ی داستان‌ها
//  • وضعیت واقعی حباب بعد از برگشت به اپ
//  • فرستادن زبان‌ها به حباب
// روی وب/iOS هیچ کاری نمی‌کند.

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../bridge/linlearn_bridge.dart';
import '../debug/hang_log.dart';
import '../models/grammar_note.dart';
import '../models/language_selection.dart';
import '../models/saved_word.dart';
import '../practice/video_practice.dart';
import '../native/native_bridge.dart';
import 'app_prefs_provider.dart';
import 'language_selection_provider.dart';
import 'linlearn_provider.dart';
import 'reader_providers.dart';
import 'speech_provider.dart';
import '../storage/local_storage.dart' show sharedPrefsProvider;
import 'story_library_provider.dart';

class NativeSync with WidgetsBindingObserver {
  final Ref _ref;
  StreamSubscription<Map<String, dynamic>>? _sub;
  StreamSubscription<Map<String, dynamic>>? _tSub;
  StreamSubscription<Map<String, dynamic>>? _rSub;
  StreamSubscription<Map<String, dynamic>>? _pSub;
  bool _busy = false;

  NativeSync(this._ref) {
    if (!NativeBridge.instance.isSupported) return;
    WidgetsBinding.instance.addObserver(this);
    _sub = NativeBridge.instance
        .on('wordQueued')
        .listen((_) => importAll(), onError: (Object _) {});
    // 🌐 کاربر زبان‌های ترجمه را از داخلِ کادرِ شناور عوض کرد → همان لحظه در اپ هم اعمال شود
    _tSub = NativeBridge.instance
        .on('targetsChanged')
        .listen((_) => _pullPanelTargets(), onError: (Object _) {});
    // 🔁 ↺ داخلِ کادرِ ترجمه‌ی زنده: پلیر مکث کند تا صدای گوینده با صدای پلیر قاطی نشود،
    // و بعد از تمام شدنِ تکرار از همان‌جا ادامه دهد.
    _rSub = NativeBridge.instance.on('panelReplay').listen((d) {
      try {
        final sp = _ref.read(speechControllerProvider.notifier);
        if (d['active'] == true) {
          sp.holdForPanel();
        } else {
          sp.releasePanelHold();
        }
      } catch (_) {}
    }, onError: (Object _) {});
    // 🎥 دکمه‌ی «تمرین از این ویدیو» در کادرِ شناور
    _pSub = NativeBridge.instance
        .on('practiceRequested')
        .listen((_) => _takePractice(), onError: (Object _) {});
    // مثل Hope (useEffect در SettingsMenu): هر بار زبان‌های مقصد یا زبان رابط عوض شد،
    // به حبابِ در حال اجرا هم خبر بده — وگرنه زیرنویسِ یوتیوب به زبان‌های قبلی ترجمه می‌شد.
    _ref.listen<LanguageSelection>(languageSelectionProvider, (_, __) => pushLangs());
    _ref.listen(appPrefsProvider, (p, n) {
      if (p?.uiLang != n.uiLang) pushLangs();
    });
    // بعد از اولین فریم (تا پروایدرها آماده باشند)
    Future<void>.delayed(const Duration(milliseconds: 600), importAll);
  }

  void dispose() {
    _sub?.cancel();
    _tSub?.cancel();
    _rSub?.cancel();
    _pSub?.cancel();
    if (NativeBridge.instance.isSupported) {
      WidgetsBinding.instance.removeObserver(this);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) importAll();
  }

  Future<void> importAll() async {
    if (_busy) return;
    _busy = true;
    try {
      await _takePractice();
      await pushLangs();
      await _ref.read(bubbleProvider.notifier).syncFromNative();
      await _importWordQueue();
      await _importYtSaved();
    } catch (_) {
      // یک خطا نباید اپ را متوقف کند
    } finally {
      _busy = false;
    }
  }

  /// زبان صدا = «زبان صدا»ی تنظیمات (پیش‌فرض en)، مقصدها = *همه‌ی* زبان‌های مقصدِ انتخابی
  /// (اگر هیچ‌کدام نبود، زبان رابط) — دقیقاً مثل liveSrcLang / liveTargets در Hope.
  /// زبان‌هایی که کاربر از داخلِ کادرِ شناور انتخاب کرده (اگر عوض شده باشد) وارد اپ می‌شود.
  /// باید *قبل از* هر pushLangs اجرا شود، وگرنه انتخابِ کادر با زبان‌های قدیمیِ اپ بازنویسی می‌شد.
  Future<void> _pullPanelTargets() async {
    try {
      if (!NativeBridge.instance.isSupported) return;
      final r = await NativeBridge.instance.takePanelTargets();
      if (r['dirty'] != true) return;
      final raw = r['targets'];
      if (raw is! List) return;
      final codes = raw.map((e) => e.toString()).toList();
      if (codes.isEmpty) return;
      await _ref.read(languageSelectionProvider.notifier).setTargets(codes);
    } catch (_) {}
  }

  Future<void> pushLangs() async {
    HangLog.mark('pushLangs: start');
    await _pullPanelTargets();
    try {
      final prefs = _ref.read(appPrefsProvider);
      final sel = _ref.read(languageSelectionProvider);
      // 🌐 مثل Hope: زبانِ مبدأ همیشه صریح فرستاده می‌شود (پیش‌فرض en) تا مسیر سریعِ Sherpa فعال شود
      var src = 'en';
      var sttAuto = false;
      try {
        final sp = _ref.read(sharedPrefsProvider);
        const key = 'phrasebook-live-src-lang';
        const mig = 'phrasebook-live-src-explicit-v3';
        var s = sp.getString(key);
        if (sp.getBool(mig) != true) {
          sp.setBool(mig, true);
          if (s == null || s == 'auto') {
            s = 'en';
            sp.setString(key, 'en');
          }
        }
        if (s != null && s.isNotEmpty) src = s;
        // ✅ تیکِ «تشخیص خودکار» (جدا از زبانِ لیست؛ فقط STT را عوض می‌کند)
        sttAuto = sp.getBool('phrasebook-live-src-auto') == true;
      } catch (_) {}
      final targets = sel.targets.isNotEmpty
          ? List<String>.from(sel.targets)
          : <String>[prefs.uiLang];
      LinLearnBridge.configure(
        uiLang: prefs.uiLang,
        sourceLang: src,
        targetLangs: targets,
      );
      if (!NativeBridge.instance.isSupported) return;
      NativeBridge.instance.setUiLang(lang: prefs.uiLang).catchError(
          (Object _) => <String, dynamic>{});
      await NativeBridge.instance
          .setLanguages(
              targetLang: prefs.uiLang,
              sourceLang: src,
              targetLangs: targets,
              sttAuto: sttAuto)
          .catchError((Object _) => <String, dynamic>{});
      HangLog.mark('pushLangs: done');
    } catch (_) {}
  }

  // ───────────── 🎥 تمرین از این ویدیو ─────────────
  Future<void> _takePractice() async {
    try {
      if (!NativeBridge.instance.isSupported) return;
      final r = await NativeBridge.instance.practiceTake();
      final req = VideoPracticeRequest.fromJsonString(r['payload']?.toString());
      if (req == null) return;
      VideoPractice.pending.value = req;
    } catch (_) {
      // خطا فقط همین دکمه را بی‌اثر می‌کند
    }
  }

  // ───────────── صفِ لغت‌های حباب ─────────────
  Future<void> _importWordQueue() async {
    final res = await NativeBridge.instance.wordQueueList();
    final raw = res['items'];
    if (raw is! List || raw.isEmpty) return;

    final saved = _ref.read(savedWordsProvider.notifier);
    final grammar = _ref.read(grammarNotesProvider.notifier);
    final leitner = _ref.read(leitnerProvider.notifier);
    final acked = <Map<String, dynamic>>[];

    for (final e in raw) {
      if (e is! Map) continue;
      final it = Map<String, dynamic>.from(e);
      acked.add(<String, dynamic>{'key': it['key'], 'rev': it['rev'] ?? 0});

      final word = (it['word'] ?? '').toString().trim();
      if (word.isEmpty) continue;
      final lang = (it['lang'] ?? 'en').toString();
      final meaning = (it['meaning'] ?? '').toString().trim();
      var sentence = (it['sentence'] ?? '').toString().trim();
      if (sentence.isEmpty) sentence = word;
      final now = DateTime.now();

      try {
        switch ((it['action'] ?? '').toString()) {
          case 'story':
            if (!saved.isSaved(word, lang)) {
              saved.toggleSave(SavedWord(
                word: word,
                langCode: lang,
                meaning: meaning,
                savedAt: now,
              ));
            }
            break;
          case 'grammar':
            final md = '## 🧩 $word\n\n'
                '${meaning.isEmpty ? '' : '**🔹 معنی:** $meaning\n\n'}'
                '**جمله:** $sentence';
            grammar.addNote(GrammarNote(
              id: now.microsecondsSinceEpoch.toString(),
              word: word,
              sentence: sentence,
              markdown: md,
              langCode: lang,
              savedAt: now,
            ));
            break;
          case 'leitner':
            leitner.addToLeitner(SavedWord(
              word: word,
              langCode: lang,
              meaning: meaning,
              savedAt: now,
            ));
            break;
        }
      } catch (_) {
        // یک ردیفِ خراب نباید بقیه را متوقف کند
      }
    }

    if (acked.isNotEmpty) {
      try {
        await NativeBridge.instance.wordQueueAck(items: acked);
      } catch (_) {}
    }
  }

  // ───────────── زیرنویس‌های ذخیره‌شده‌ی یوتیوب ─────────────
  Future<void> _importYtSaved() async {
    final res = await NativeBridge.instance.ytSavedList();
    final raw = res['items'];
    if (raw is! List || raw.isEmpty) return;

    final lib = _ref.read(storyLibraryProvider.notifier);
    final acked = <Map<String, dynamic>>[];

    for (final e in raw) {
      if (e is! Map) continue;
      final it = Map<String, dynamic>.from(e);
      final key = (it['key'] ?? '').toString();
      if (key.isEmpty) continue;
      acked.add(<String, dynamic>{'key': key, 'rev': it['rev'] ?? 0});

      if (it['lens'] == true) {
        _importLens(lib, it);
        continue;
      }

      final id = 'yt:$key';
      final live = it['live'] == true;
      final url = (it['url'] ?? '').toString();
      final channel = (it['channel'] ?? '').toString();
      var title = (it['title'] ?? '').toString().trim();
      if (title.isEmpty) title = live ? 'ترجمه‌ی زنده' : (url.isEmpty ? 'یوتیوب' : url);

      // منبع یک Map است (نه رشته) — قبلاً Map.toString() مستقیم در متن چاپ می‌شد.
      final srcRaw = it['source'];
      var sourceLine = '';
      if (srcRaw is Map) {
        sourceLine = <String>[
          (srcRaw['app'] ?? '').toString(),
          (srcRaw['artist'] ?? '').toString(),
        ].where((x) => x.trim().isNotEmpty && x.trim() != channel.trim()).join(' · ');
      } else if (srcRaw != null) {
        sourceLine = srcRaw.toString();
      }

      // جمله‌های زیرنویس (اگر گرفته شده): هر ۳ جمله یک پاراگراف
      final sentences = <String>[];
      final rawLines = it['lines'];
      if (rawLines is List) {
        for (final l in rawLines) {
          final t = (l is Map ? (l['src'] ?? l['text'] ?? '') : l).toString().trim();
          if (t.isNotEmpty) sentences.add(t);
        }
      }
      final paras = <String>[];
      for (var i = 0; i < sentences.length; i += 3) {
        paras.add(sentences.skip(i).take(3).join(' '));
      }
      final header = <String>[url, channel, sourceLine]
          .where((x) => x.isNotEmpty)
          .join('\n');
      final body = <String>[if (header.isNotEmpty) header, ...paras].join('\n\n');
      final lang = (it['lang'] ?? 'en').toString();

      final existing = _ref
          .read(storyLibraryProvider)
          .where((x) => x.id == id)
          .toList();
      if (existing.isNotEmpty) {
        // قبلاً فقط لینک ذخیره شده بود و حالا زیرنویس رسیده → همان ردیف کامل شود
        if (paras.isNotEmpty && existing.first.text.length < body.length) {
          lib.update(existing.first.copyWith(
            title: title,
            text: body,
            langCode: lang,
          ));
        }
        continue;
      }

      lib.add(SavedStory(
        id: id,
        title: title,
        text: body,
        langCode: lang,
        level: 'B1',
        contentType: 'youtube',
        words: const <String>[],
        createdAt: DateTime.tryParse((it['savedAt'] ?? '').toString()) ??
            DateTime.now(),
      ));
    }

    if (acked.isNotEmpty) {
      try {
        await NativeBridge.instance.ytSavedAck(items: acked);
      } catch (_) {}
    }
  }

  // ───────────── 🔍 متن‌های ذره‌بین + پاسخ‌های کاربر ─────────────
  // پاراگرافِ اول = متنِ ذره‌بین؛ بقیه = متن‌هایی که کاربر تایپ کرده. ترجمه‌ها هم‌ردیف ذخیره می‌شوند.
  void _importLens(StoryLibraryNotifier lib, Map<String, dynamic> it) {
    String one(Object? v) => (v ?? '').toString().replaceAll(RegExp(r'\s+'), ' ').trim();
    final text = one(it['text']);
    final reply = one(it['reply']);
    // save = دکمه‌ی ذخیره‌ی ذره‌بین (متنِ بدونِ پاسخ)
    if (text.isEmpty || (reply.isEmpty && it['save'] != true)) return;
    final id = 'lens:${it['sid']}';
    final found = _ref.read(storyLibraryProvider).where((x) => x.id == id);
    final old = found.isEmpty ? null : found.first;

    final paras = old == null ? <String>[text] : old.text.split('\n\n');
    final tr = <String, List<String>>{
      for (final e in (old?.translations ?? const <String, List<String>>{}).entries)
        e.key: List<String>.from(e.value),
    };
    void setTr(Object? m, int i) {
      if (m is! Map) return;
      for (final e in m.entries) {
        final list = tr.putIfAbsent(e.key.toString(), () => <String>[]);
        while (list.length <= i) {
          list.add('');
        }
        list[i] = one(e.value);
      }
    }

    setTr(it['tr'], 0);
    var i = reply.isEmpty ? 0 : paras.indexOf(reply, 1);
    if (i < 0) {
      // ادامه‌ی همان پیشِ‌نویسِ قبلی → جایگزین می‌شود، نه ردیفِ تازه
      if (paras.length > 1 && reply.startsWith(paras.last)) {
        i = paras.length - 1;
        paras[i] = reply;
        for (final list in tr.values) {
          if (list.length > i) list[i] = '';
        }
      } else {
        i = paras.length;
        paras.add(reply);
      }
    }
    if (reply.isNotEmpty) setTr(it['replyTr'], i);
    for (final list in tr.values) {
      while (list.length < paras.length) {
        list.add('');
      }
    }

    final body = paras.join('\n\n');
    if (old != null) {
      lib.update(old.copyWith(text: body, translations: tr));
      return;
    }
    lib.add(SavedStory(
      id: id,
      title: text.length > 48 ? '${text.substring(0, 48)}…' : text,
      text: body,
      langCode: (it['lang'] ?? 'en').toString(),
      level: 'B1',
      contentType: 'general',
      source: 'lens',
      words: const <String>[],
      translations: tr,
      createdAt: DateTime.now(),
    ));
  }
}

final nativeSyncProvider = Provider<NativeSync>((ref) {
  final s = NativeSync(ref);
  ref.onDispose(s.dispose);
  return s;
});
