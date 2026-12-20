import 'dart:async';

import 'package:flutter/foundation.dart';

import '../native/native_bridge.dart';
import '../player_sync/sync_widgets.dart' show syncSkipWord;
import 'speech_controller.dart';
import 'speech_state.dart';

/// 🎧 پلیرِ اپ را به نوتیفیکیشنِ مدیای اندروید وصل می‌کند: وقتی از برنامه بیرون می‌روی،
/// روی نوتیفیکیشن/صفحه‌ی قفل «قبلی ⏮ · پخش/توقف ⏯ · بعدی ⏭» (جمله/لغتِ قبلی و بعدی) داری.
class MediaNotificationSync {
  /// [translate]: ترجمه‌ی متنِ جمله از زبانِ [from] به زبانِ [to] — اختیاری؛ [peek]: خواندنِ فوریِ ترجمه از کش.
  /// [targets]: زبان‌های مقصدِ انتخابی برای زبانِ مبدأِ [from] (خودِ مبدأ در آن نیست).
  /// اگر داده شوند، ترجمه‌ی همه‌ی زبان‌های مقصد زیرِ جمله‌ی در حال خوانش در نوتیفیکیشن نشان داده می‌شود.
  MediaNotificationSync(this._ctl,
      {this.translate, this.peek, this.targets, this.appTranslation});

  final SpeechController _ctl;
  final Future<String> Function(String text, String from, String to)? translate;
  final String? Function(String text, String from, String to)? peek;
  final List<String> Function(String from)? targets;

  /// 📱 ترجمه‌ی «همان چیزی که داخلِ اپ روی کارت/خط نشان داده شده» برای آیتمی که الان خوانده می‌شود
  /// (کلیدِ پخش، آفستِ جمله، زبانِ مقصد). اگر null برگرداند، به مسیرِ قبلی (کش/مترجم) برمی‌گردد.
  /// نوتیفیکیشن دیگر جمله‌های کوتاهِ تکه‌شده (مثل «Genial!») را جداگانه ترجمه نمی‌کند.
  final String? Function(String key, int offset, String to)? appTranslation;

  // ترجمه‌ی جمله‌های اخیر (متن مبدأ → ترجمه) + جمله‌هایی که الان در حال ترجمه‌اند
  final Map<String, String> _trCache = {};
  final Set<String> _trBusy = {};
  SpeechState? _lastState;
  void Function()? _removeListener;
  StreamSubscription<Map<String, dynamic>>? _cmdSub;
  Timer? _debounce;
  Timer? _rotTimer;
  Timer? _hideTimer;
  int _rot = 0; // نوبتِ نمایشِ زبان‌های مقصد (نوتیفیکیشن فقط یک خط جا دارد)
  bool _multi = false;
  String _lastSig = '';
  bool _disposed = false;
  String? _heldTitle; // آخرین عنوان/زیرعنوانِ «جمله‌ی اصلی» (برای زمانی که ترجمه خوانده می‌شود)
  String? _heldSub;
  String? _heldCounter; // شماره‌ی جمله‌ی اصلی (مثلاً «4 / 21»)
  String? _heldNative; // ترجمه‌ی زبانِ مبدأِ کاربر برای «جمله‌ی اصلی»
  String? _heldSrc; // متنِ کاملِ «جمله‌ی اصلی» (مبدأِ ترجمه‌ی داخلِ اپ)
  String _heldFrom = 'en'; // زبانِ همان جمله‌ی اصلی

  void attach() {
    final nb = NativeBridge.instance;
    if (!nb.isSupported) return;
    _removeListener = _ctl.addListener(_onState, fireImmediately: false);
    // وقتی چند زبان مقصد هست، هر ۳ ثانیه نوبتِ زبانِ بعدی می‌شود تا همه دیده شوند
    _rotTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      final st = _lastState;
      if (_disposed || !_multi || st == null) return;
      if (st.status == SpeechStatus.idle || st.key == null) return;
      _rot++;
      _lastSig = '';
      _push(st);
    });
    _cmdSub = nb.on('mediaCmd').listen((d) {
      switch (d['cmd']?.toString()) {
        case 'toggle':
          unawaited(_ctl.togglePlayPause());
          break;
        case 'next':
          // وسطِ خوانشِ ترجمه‌ها: لغتِ بعدی (نه زبانِ بعدیِ همین لغت)
          if (syncSkipWord(1)) break;
          unawaited(_ctl.nextChunk());
          break;
        case 'prev':
          if (syncSkipWord(-1)) break;
          unawaited(_ctl.prevChunk());
          break;
        case 'stop':
          unawaited(_ctl.stop());
          break;
        // 🎛 دکمه‌های اضافه‌ی نوتیفیکیشن: تکرار · سرعت · A-B (همان منطقِ پلیرِ داخلِ اپ)
        case 'repeat':
          _cycleRepeat();
          break;
        case 'speed':
          _cycleSpeed();
          break;
        case 'ab':
          _ctl.markAB();
          break;
      }
    }, onError: (Object e) => debugPrint('mediaCmd stream error: $e'));
  }

  void _onState(SpeechState s) {
    if (_disposed) return;
    _lastState = s;
    // «جمله‌ی اصلی» همان لحظه نگه داشته می‌شود (نه بعد از debounce)، تا وقتی خوانشِ ترجمه شروع شد
    // ترجمه‌ی داخلِ اپ برای همین جمله پیدا شود، نه ترجمه‌ی جمله‌ی قبلی یا ترجمه‌ی برگشتی.
    if (s.key != null &&
        s.status != SpeechStatus.idle &&
        s.key != SpeechController.translationReadKey) {
      _holdMain(s);
    }
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 120), () => _push(s));
  }

  void _push(SpeechState s) {
    if (_disposed) return;
    final nb = NativeBridge.instance;
    if (s.status == SpeechStatus.idle || s.key == null) {
      // بینِ دو مرحله‌ی خوانش (مثلاً لغت ← ترجمه) لحظه‌ای idle می‌شود؛ فوراً مخفی نکن تا اسلاید ورق نخورد
      if (s.key != null) {
        _hideTimer ??= Timer(const Duration(milliseconds: 2500), () {
          _hideTimer = null;
          final st = _lastState;
          if (_disposed || st == null) return;
          if (st.status != SpeechStatus.idle && st.key != null) return;
          if (_lastSig != 'hidden') {
            _lastSig = 'hidden';
            unawaited(NativeBridge.instance
                .mediaNotifHide()
                .catchError((_) => <String, dynamic>{}));
          }
        });
        return;
      }
      _hideTimer?.cancel();
      _hideTimer = null;
      if (_lastSig != 'hidden') {
        _lastSig = 'hidden';
        unawaited(nb.mediaNotifHide().catchError((_) => <String, dynamic>{}));
      }
      return;
    }
    _hideTimer?.cancel();
    _hideTimer = null;
    final playing = s.status == SpeechStatus.playing;
    String title;
    String sub;
    if (s.key != null && s.key == SpeechController.translationReadKey &&
        _heldTitle != null) {
      // 🌐 پلیر دارد یک ترجمه را می‌خواند. قانون: خط اول = متنِ همان زبانِ در حال پخش (برای زبانِ مبدأِ کاربر:
      // متنِ اصلی)، خط دوم = ترجمه‌ی زبانِ مبدأِ کاربر. هیچ‌وقت دو متنِ تکراری نشان داده نمی‌شود.
      final lang = _langOf(s);
      final full = _keyText(s);
      final counter = _heldCounter ?? '';
      if (_targetsOf(lang).isEmpty) {
        // ترجمه‌ی زبانِ مبدأِ کاربر (مثلاً فارسی) در حال پخش است ← خط اول: متنِ اصلی، خط دوم: همین ترجمه
        title = _heldTitle!;
        var nat = _clip(full, 140);
        if (nat.isEmpty || nat == _clip(title, 140)) nat = _heldNative ?? '';
        // اگر همان ترجمه‌ای است که قبلاً زیرِ اسلاید بود، دقیقاً همان متن بماند (بدونِ ورق‌خوردن)
        if (_heldNative != null && _norm(nat) == _norm(_heldNative!)) nat = _heldNative!;
        sub = counter.isEmpty ? nat : (nat.isEmpty ? counter : '$counter · $nat');
      } else {
        // ترجمه‌ی یکی از زبان‌های مقصد (مثلاً اسپانیایی) ← خط اول: متنِ همان زبان، خط دوم: ترجمه‌ی زبانِ مبدأِ کاربر
        title = _clip(full, 90);
        // متنِ همین زبان با متنِ اسلاید یکی است ← همان اسلاید می‌ماند
        if (_norm(title) == _norm(_heldTitle!)) title = _heldTitle!;
        // ❗ قبلاً اگر ترجمه‌ی جمله‌ی اصلی هنوز آماده نبود، متنِ اسپانیایی مستقیم به فارسی ترجمه می‌شد
        // (ترجمه‌ی تحت‌اللفظیِ متفاوت با داخلِ اپ). حالا همیشه از «جمله‌ی اصلی» همان ترجمه‌ی کارت گرفته می‌شود.
        var nat = _heldNative ?? '';
        if (nat.isEmpty && _heldSrc != null && _heldSrc!.isNotEmpty) {
          nat = _translationFor(_heldSrc!, s, from: _heldFrom);
          if (nat.isNotEmpty) _heldNative = nat;
        }
        sub = counter.isEmpty ? nat : (nat.isEmpty ? counter : '$counter · $nat');
      }
    } else {
      final text = _ctl.currentChunkText.trim();
      title = text.length > 90 ? '${text.substring(0, 90)}…' : text;
      final counter = s.total > 1 ? '${s.chunkIndex + 1} / ${s.total}' : '';
      // 🌐 ترجمه‌ی همین جمله (زیرِ جمله، همان خطی که شماره‌ی جمله بود)
      final tr = _appTr(s) ?? _translationFor(text, s);
      sub = tr.isEmpty ? counter : (counter.isEmpty ? tr : '$counter · $tr');
      _heldTitle = title;
      _heldSub = sub;
      _heldCounter = counter;
      _heldNative = tr;
      _heldSrc = text;
      _heldFrom = _langOf(s);
      // ⚡ ترجمه‌ی چند جمله‌ی بعدی از قبل آماده می‌شود تا در بارِ اول هم همراهِ جمله نشان داده شود
      _prefetchAhead(s);
    }
    // 🎛 برچسبِ دکمه‌های تکرار / سرعت / A-B
    final optRepeat = '🔁 ${s.globalRepeat == -1 ? '∞' : (s.globalRepeat <= 1 ? '—' : '×${s.globalRepeat}')}';
    final optSpeed = '⏩ ${_fmtRate(s.rate)}×';
    final optAb = s.abState == 'looping'
        ? 'A-B ↻'
        : (s.abState == 'waitingB' ? 'A-B (A)' : 'A-B');
    final sig =
        '$title|$sub|$playing|${s.hasPrev}|${s.hasNext}|$optRepeat|$optSpeed|$optAb';
    if (sig == _lastSig) return;
    _lastSig = sig;
    unawaited(nb
        .mediaNotifUpdate(
          title: title,
          sub: sub,
          playing: playing,
          // «قبلی/بعدی» همیشه کار می‌کنند (در لبه‌ی متن، همان جمله را از اول می‌خوانند)
          prev: true,
          next: true,
          optRepeat: optRepeat,
          optSpeed: optSpeed,
          optAb: optAb,
        )
        .catchError((_) => <String, dynamic>{}));
  }

  /// «جمله‌ی اصلی» (جمله‌ای که الان با پلیر خوانده می‌شود) را همان لحظه نگه می‌دارد.
  void _holdMain(SpeechState s) {
    final text = _ctl.currentChunkText.trim();
    if (text.isEmpty) return;
    final counter = s.total > 1 ? '${s.chunkIndex + 1} / ${s.total}' : '';
    final from = _langOf(s);
    if (text == _heldSrc && from == _heldFrom) {
      _heldCounter = counter;
      final app = _appTr(s);
      if (app != null) {
        _heldNative = app;
      } else if ((_heldNative ?? '').isEmpty) {
        _heldNative = _translationForLang(text, from);
      }
      return;
    }
    _heldSrc = text;
    _heldFrom = from;
    _heldCounter = counter;
    _heldTitle = text.length > 90 ? '${text.substring(0, 90)}…' : text;
    _heldNative = _appTr(s) ?? _translationForLang(text, from);
  }

  /// 🔁 تکرار از روی نوتیفیکیشن: خاموش → ۲ → ۳ → ۵ → ۱۰ → ∞ → خاموش
  /// (اگر کاربر داخلِ اپ عددِ دلخواه گذاشته باشد، از همان عدد به مقدارِ بعدی می‌رود).
  void _cycleRepeat() {
    const order = <int>[2, 3, 5, 10];
    final cur = _ctl.state.globalRepeat;
    int next;
    if (cur == -1) {
      next = 0;
    } else {
      next = -1;
      for (final n in order) {
        if (n > cur) {
          next = n;
          break;
        }
      }
    }
    _ctl.setRepeat(next);
  }

  /// ⏩ سرعت از روی نوتیفیکیشن: ۰٫۵ → ۰٫۶ → … → ۱٫۰ → ۱٫۲۵ → ۱٫۵ → ۲٫۰ → دوباره ۰٫۵
  void _cycleSpeed() {
    const rates = <double>[0.5, 0.6, 0.7, 0.8, 0.9, 1.0, 1.25, 1.5, 2.0];
    final cur = _ctl.state.rate;
    var next = rates.first;
    for (final r in rates) {
      if (r > cur + 0.01) {
        next = r;
        break;
      }
    }
    unawaited(_ctl.setRate(next));
  }

  String _fmtRate(double r) {
    var t = r.toStringAsFixed(2);
    if (t.endsWith('0')) t = t.substring(0, t.length - 1);
    return t;
  }

  /// زبان‌های مقصدِ [from] (خالی = [from] خودش زبانِ مبدأِ کاربر است)
  List<String> _targetsOf(String from) {
    try {
      return targets?.call(from) ?? const <String>[];
    } catch (_) {
      return const <String>[];
    }
  }

  /// متنِ کاملِ کلیدِ پخش ('en-US::متن' → 'متن')
  String _keyText(SpeechState s) {
    final k = s.key ?? '';
    final i = k.indexOf('::');
    return (i < 0 ? k : k.substring(i + 2)).trim();
  }

  String _norm(String t) =>
      t.trim().replaceAll(RegExp(r'\s+'), ' ').replaceAll('…', '').toLowerCase();

  String _clip(String t, int max) {
    final c = t.trim().replaceAll(RegExp(r'\s+'), ' ');
    return c.length > max ? '${c.substring(0, max)}…' : c;
  }

  /// زبانِ متنِ در حال خوانش از روی کلیدِ پخش ('en-US::متن' → 'en')
  String _langOf(SpeechState s) {
    final k = s.key ?? '';
    final i = k.indexOf('::');
    if (i <= 0) return 'en';
    return k.substring(0, i).split('-').first.toLowerCase();
  }

  /// ترجمه‌ی همین آیتم از خودِ اپ (همانی که روی صفحه است)؛ null = پیدا نشد.
  String? _appTr(SpeechState s) {
    final cb = appTranslation;
    final k = s.key;
    if (cb == null || k == null) return null;
    try {
      final tos = _targetsOf(_langOf(s));
      if (tos.isEmpty) return null;
      final r = cb(k, s.charOffset, tos.first)?.trim() ?? '';
      if (r.isEmpty) return null;
      return _clip(r, 140);
    } catch (_) {
      return null;
    }
  }

  /// ترجمه‌ی آماده‌ی همه‌ی زبان‌های مقصد (از کش) را برمی‌گرداند؛ هر کدام که نبود در پس‌زمینه
  /// می‌گیرد و به‌محضِ آماده شدن نوتیفیکیشن را تازه می‌کند.
  String _translationFor(String text, SpeechState s, {String? from}) {
    if (text.isEmpty || translate == null) return '';
    return _translationForLang(text, from ?? _langOf(s));
  }

  String _translationForLang(String text, String from) {
    List<String> tos;
    try {
      tos = targets?.call(from) ?? const <String>[];
    } catch (_) {
      tos = const <String>[];
    }
    if (tos.isEmpty) return '';
    final parts = <String>[];
    for (final to in tos) {
      if (to == from) continue;
      final ck = '$from>$to|$text';
      // اول کشِ اصلیِ برنامه (ترجمه‌ی رفرش‌شده‌ی کاربر همان‌جا ذخیره می‌شود)؛ بعد حافظه‌ی همین کلاس
      String? hit;
      try {
        final quick = peek?.call(text, from, to);
        if (quick != null && quick.trim().isNotEmpty) {
          hit = _remember(ck, quick);
        }
      } catch (_) {}
      hit ??= _trCache[ck];
      if (hit == null) {
        _fetch(text, from, to, ck);
        continue;
      }
      parts.add(tos.length > 1 ? '${to.toUpperCase()}: $hit' : hit);
    }
    _multi = parts.length > 1;
    if (parts.isEmpty) return '';
    return parts[_rot % parts.length];
  }

  /// ترجمه‌ی ۳ جمله‌ی بعدیِ متنِ در حال خوانش را از قبل در کش می‌گذارد.
  void _prefetchAhead(SpeechState s) {
    if (translate == null) return;
    final from = _langOf(s);
    List<String> tos;
    try {
      tos = targets?.call(from) ?? const <String>[];
    } catch (_) {
      tos = const <String>[];
    }
    if (tos.isEmpty) return;
    final n = _ctl.getChunkCount();
    for (var i = s.chunkIndex + 1; i <= s.chunkIndex + 3 && i < n; i++) {
      final t = _ctl.getChunkText(i).trim();
      if (t.isEmpty) continue;
      for (final to in tos) {
        if (to == from) continue;
        final ck = '$from>$to|$t';
        try {
          final quick = peek?.call(t, from, to);
          if (quick != null && quick.trim().isNotEmpty) {
            _remember(ck, quick);
            continue;
          }
        } catch (_) {}
        if (_trCache.containsKey(ck)) continue;
        _fetch(t, from, to, ck);
      }
    }
  }

  void _fetch(String text, String from, String to, String ck, [int tries = 0]) {
    if (!_trBusy.add(ck)) return;
    unawaited(() async {
      String r = '';
      try {
        r = (await translate!(text, from, to)).trim();
      } catch (_) {}
      _trBusy.remove(ck);
      if (_disposed) return;
      // ترجمه‌ی ناموفق (همان متن مبدأ) نشان داده نمی‌شود؛ یک بار دیگر هم تلاش می‌کنیم
      if (r.isEmpty || r.toLowerCase() == text.toLowerCase()) {
        if (tries < 1) {
          Timer(const Duration(milliseconds: 1500), () {
            if (_disposed) return;
            _fetch(text, from, to, ck, tries + 1);
          });
        }
        return;
      }
      _remember(ck, r);
      // فقط اگر هنوز همین جمله در حال خوانش است نوتیفیکیشن را تازه کن
      final st = _lastState;
      if (text == _heldSrc && from == _heldFrom && (_heldNative ?? '').isEmpty) {
        _heldNative = _trCache[ck];
      }
      if (st != null &&
          (_ctl.currentChunkText.trim() == text ||
              _keyText(st) == text ||
              (text == _heldSrc && from == _heldFrom))) {
        _lastSig = '';
        _push(st);
      }
    }());
  }

  String _remember(String key, String tr) {
    var t = tr.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (t.length > 140) t = '${t.substring(0, 140)}…';
    if (_trCache.length > 200) _trCache.remove(_trCache.keys.first);
    _trCache[key] = t;
    return t;
  }

  void dispose() {
    _disposed = true;
    _debounce?.cancel();
    _rotTimer?.cancel();
    _hideTimer?.cancel();
    _removeListener?.call();
    _cmdSub?.cancel();
    if (NativeBridge.instance.isSupported) {
      unawaited(NativeBridge.instance
          .mediaNotifHide()
          .catchError((_) => <String, dynamic>{}));
    }
  }
}
