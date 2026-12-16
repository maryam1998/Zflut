import 'dart:math';

import 'engrave.dart';
import 'sheet.dart';

// ---------------------------------------------------------------------------
// اجرای سنتوری: نت را به فهرست ضربه‌های مضراب (زمان، سیم، شدت، دست) تبدیل می‌کند.
// تکنیک‌های پشتیبانی‌شده:
//   ریز (ترمولو)، ریز بین دو نت، نت زینتی (کوتاه و تکیه‌ای)، تریل، موردنت، ترن،
//   تأکید، تأکید قوی، استاکاتو، تنوتو، آرپژ، لغزش (گلیساندو)، مکث (فرمات)،
//   دینامیک (p … ff و کرِشندو/دیمینوئندو)، تغییر تمپو، دست راست/چپ.
// ---------------------------------------------------------------------------

/// یک ضربهٔ مضراب (یا خاموش‌کردن سیم اگر [damp] باشد)
class Strike {
  Strike(this.ms, this.r, this.n, this.v, this.hard,
      {this.hand = 0, this.note, this.label = '', this.damp = false, this.grace = false});
  final double ms; // زمان از شروع پخش
  final int r, n; // ردیف سیم (۰ زرد، ۱ سفید، ۲ پشت خرک) و نت
  final double v; // شدت ۰ تا ۱
  final int hard; // ۰ مضراب نرم، ۱ معمولی، ۲ سخت و درخشان
  final int hand; // ۰ راست، ۱ چپ
  final SheetNote? note; // برای دنبال‌کردن نت روی صفحه
  final String label;
  final bool damp, grace;
  /// تکنیک‌هایی که با این ضربه روشن می‌شوند (کلید تکنیک ← مدت روشن‌ماندن، میلی‌ثانیه).
  /// فقط روی اولین ضربهٔ هر گروه نت می‌آید؛ نقشهٔ خالی یعنی همهٔ دکمه‌ها خاموش شوند.
  Map<String, double>? lit;
}

/// کلید تکنیک‌های یک نت؛ همان کلیدهای دکمه‌های نوار تکنیک در sheet.dart
Set<String> techKeys(SheetNote n) => {
      if (n.tremolo > 0) 'trem',
      if (n.graces.any((g) => g.d > n.d)) 'graceUp',
      if (n.graces.any((g) => g.d < n.d)) 'graceDown',
      if (n.ornament == 'trill') 'trill',
      if (n.ornament == 'mordent' || n.ornament == 'imordent') 'mordent',
      if (n.ornament == 'turn') 'turn',
      if (n.accent || n.strong) 'accent',
      if (n.tenuto) 'tenuto',
      if (n.staccato) 'staccato',
      if (n.arpeggio) 'arp',
      if (n.gliss) 'gliss',
      if (n.fermata) 'fermata',
      if (n.hand == 0) 'handR',
      if (n.hand == 1) 'handL',
    };

/// مدت روشن‌ماندن دکمهٔ تکنیک هنگام پخش (حداقل چند صدمیلی‌ثانیه تا دیده شود)
double _litMs(String k, double span) => switch (k) {
      'trem' || 'trill' => max(450.0, span),
      'fermata' => max(600.0, span),
      'mordent' || 'turn' || 'arp' || 'gliss' || 'graceUp' || 'graceDown' => max(450.0, min(span, 800.0)),
      _ => max(400.0, min(span, 700.0)),
    };

class _Item {
  _Item(this.at, this.beats, this.notes);
  final double at, beats;
  final List<SheetNote> notes;
}

(int, int) _str(int d) {
  final n = d % 7;
  return ((d ~/ 7 - (n < 2 ? 4 : 3)).clamp(0, 2), n);
}

/// نام فارسی تکنیک‌های یک نت (برای نمایش)
String techniqueLabel(SheetNote n) => [
      if (n.graces.isNotEmpty) 'نت زینتی',
      if (n.tremolo > 0 && n.tremType == 'single' || n.tremolo > 0 && n.tremType == null) 'ریز ${n.tremolo}',
      if (n.tremType == 'start' || n.tremType == 'stop') 'ریز بین دو نت',
      if (n.ornament == 'trill') 'تریل',
      if (n.ornament == 'mordent' || n.ornament == 'imordent') 'موردنت',
      if (n.ornament == 'turn') 'ترن',
      if (n.strong) 'تأکید قوی' else if (n.accent) 'تأکید',
      if (n.staccato) 'کوتاه',
      if (n.tenuto) 'کشیده',
      if (n.arpeggio) 'آرپژ',
      if (n.gliss) 'لغزش',
      if (n.fermata) 'مکث',
      if (n.hand == 0) 'دست راست',
      if (n.hand == 1) 'دست چپ',
    ].join('، ');

/// خلاصهٔ تکنیک‌های پیدا‌شده در کل نت
String techniqueSummary(Iterable<SheetNote> notes) {
  var tr = 0, gr = 0, orn = 0, acc = 0, stc = 0, arp = 0, fer = 0, gl = 0;
  for (final n in notes) {
    if (n.tremolo > 0) tr++;
    gr += n.graces.length;
    if (n.ornament != null) orn++;
    if (n.accent || n.strong) acc++;
    if (n.staccato) stc++;
    if (n.arpeggio) arp++;
    if (n.fermata) fer++;
    if (n.gliss) gl++;
  }
  final parts = [
    if (tr > 0) '$tr ریز',
    if (gr > 0) '$gr نت زینتی',
    if (orn > 0) '$orn تریل/موردنت',
    if (acc > 0) '$acc تأکید',
    if (stc > 0) '$stc کوتاه',
    if (arp > 0) '$arp آرپژ',
    if (gl > 0) '$gl لغزش',
    if (fer > 0) '$fer مکث',
  ];
  return parts.isEmpty ? '' : 'تکنیک‌ها: ${parts.join('، ')}';
}

/// [score] برای فایل MusicXML؛ [groups] برای نتی که از عکس/PDF خوانده شده.
List<Strike> buildSantur({Score? score, required List<List<SheetNote>> groups, required double bpm}) {
  final rnd = Random(7);
  final out = <Strike>[];
  final items = <_Item>[];
  final all = <SheetNote>[];

  if (score != null) {
    all.addAll(score.notes);
    final by = <int, List<SheetNote>>{};
    for (final n in score.notes.where((n) => !n.tiedStop)) {
      (by[(n.at * 1000).round()] ??= []).add(n);
    }
    for (final k in (by.keys.toList()..sort())) {
      final g = by[k]!;
      items.add(_Item(k / 1000, g.map((n) => n.beats).reduce(min), g));
    }
  } else {
    var at = 0.0;
    for (final g in groups) {
      if (g.isEmpty) continue;
      at += g.map((n) => n.restBefore).reduce(max); // سکوت پیش از این گروه
      final b = g.map((n) => n.beats).reduce(min);
      items.add(_Item(at, b, g));
      at += b;
      all.addAll(g);
    }
  }
  if (items.isEmpty) return out;

  // ---- تمپو: تمپوی نت نسبت به تمپوی اول، با لغزندهٔ برنامه مقیاس می‌شود
  final tempos = score?.tempos ?? const <double, double>{};
  final changes = tempos.entries.toList()..sort((a, b) => a.key.compareTo(b.key));
  final base = changes.isEmpty ? bpm : changes.first.value;
  final scale = bpm / base;
  double tempoAt(double beat) {
    var t = base;
    for (final c in changes) {
      if (c.key > beat + 1e-9) break;
      t = c.value;
    }
    return t * scale;
  }

  // ---- مکث‌ها
  final graceMax =
      items.fold<int>(0, (m, it) => it.notes.fold<int>(m, (mm, n) => max(mm, n.graces.length)));
  final lead = 100.0 + 60.0 * graceMax;
  final pauses = <(double, double)>[]; // (beat, extra ms)
  double ms(double beat) {
    var t = 0.0, b = 0.0, tempo = base;
    for (final c in changes) {
      if (c.key >= beat) break;
      t += (c.key - b) * 60000 / (tempo * scale);
      b = c.key;
      tempo = c.value;
    }
    t += (beat - b) * 60000 / (tempo * scale);
    for (final p in pauses) {
      if (p.$1 <= beat + 1e-9) t += p.$2;
    }
    return t + lead;
  }

  // مدت نوشته‌شدهٔ نت + نت‌های متصل با خط اتصال
  double sustain(SheetNote n) {
    var d = n.dur > 0 ? n.dur : n.beats;
    var cur = n;
    for (var guard = 0; cur.tieStart && guard < 16; guard++) {
      SheetNote? next;
      for (final m in all) {
        if (m.tiedStop && m.d == cur.d && (m.at - (cur.at + cur.dur)).abs() < 1e-3) {
          next = m;
          break;
        }
      }
      if (next == null) break;
      d += next.dur;
      cur = next;
    }
    return d;
  }

  for (final it in items) {
    for (final n in it.notes) {
      if (!n.fermata) continue;
      final s = sustain(n);
      pauses.add((it.at + s, s * 60000 / tempoAt(it.at) * .8));
    }
  }

  // ---- دینامیک
  final dynamics = [...?score?.dynamics]..sort((a, b) => a.$1.compareTo(b.$1));
  final wedgePairs = <(double, double, double)>[]; // (شروع، پایان، +۱ کرشندو / -۱ دیمینوئندو)
  double? ws;
  var sign = 0.0;
  for (final (b, t) in score?.wedges ?? const <(double, String)>[]) {
    if (t == 'stop') {
      if (ws != null) wedgePairs.add((ws, b, sign));
      ws = null;
    } else {
      ws = b;
      sign = t == 'crescendo' ? 1 : -1;
    }
  }
  double level(double beat) {
    var v = score == null ? .78 : .74, la = -1e9;
    for (final (b, x) in dynamics) {
      if (b > beat + 1e-9) break;
      v = x;
      la = b;
    }
    for (final (s, e, sg) in wedgePairs) {
      if (s >= la - 1e-9 && s <= beat) v += sg * .22 * min(1.0, (beat - s) / max(1e-6, e - s));
    }
    return v;
  }

  double vel(double at, SheetNote n) {
    var v = level(at);
    if (score != null && score.barStarts.any((b) => (b - at).abs() < 1e-6)) v += .05;
    if (n.strong) {
      v *= 1.4;
    } else if (n.accent) {
      v *= 1.25;
    } else if (n.tenuto) {
      v *= 1.05;
    }
    return (v * (1 + (rnd.nextDouble() - .5) * .08)).clamp(.12, 1.0);
  }

  // ---- دست‌ها: به‌صورت پیش‌فرض یکی‌درمیان؛ علامت دست روی نت اولویت دارد
  var hand = 0;
  int takeHand(SheetNote? n) {
    final h = n != null && n.hand >= 0 ? n.hand : hand;
    hand = 1 - h;
    return h;
  }

  void hit(double t, int d, double v, int h,
      {SheetNote? note, String label = '', bool hard = false, bool grace = false}) {
    final (r, n) = _str(d);
    final vv = (h == 1 ? v * .95 : v).clamp(.1, 1.0);
    out.add(Strike(t, r, n, vv, hard || vv > .88 ? 2 : vv < .5 ? 0 : 1,
        hand: h, note: note, label: label, grace: grace));
  }

  void damp(double t, int d) {
    final (r, n) = _str(d);
    out.add(Strike(t, r, n, 0, 1, damp: true));
  }

  final skip = <SheetNote>{};
  var prev = -1e9;
  for (var ii = 0; ii < items.length; ii++) {
    final it = items[ii];
    final t0 = ms(it.at);
    final chord = [...it.notes]..sort((a, b) => a.d.compareTo(b.d));
    final arp = chord.any((n) => n.arpeggio);
    final strikeFrom = out.length;
    final litMap = <String, double>{}; // تکنیک‌های این گروه نت برای روشن‌شدن دکمه‌ها
    for (var i = 0; i < chord.length; i++) {
      final n = chord[i];
      if (skip.contains(n)) continue;
      var t = t0 + (arp ? i * 36.0 : 0);
      final sus = sustain(n);
      var end = ms(it.at + sus);
      final v = vel(it.at, n);
      final firm = n.accent || n.strong;
      final label = techniqueLabel(n);
      final focus = i == 0 ? n : null;
      for (final k in techKeys(n)) {
        litMap[k] = max(litMap[k] ?? 0, _litMs(k, end - t0));
      }

      // نت‌های زینتی
      if (n.graces.isNotEmpty) {
        final g = n.graces, c = g.length;
        if (g.first.slash) {
          // کوتاه، درست پیش از ضرب
          final gl = min(55.0, max(18.0, (t - prev) * .5 / c));
          for (var k = 0; k < c; k++) {
            hit(t - gl * (c - k), g[k].d, v * .6, takeHand(null), label: 'نت زینتی', grace: true);
          }
        } else {
          // تکیه‌ای: روی ضرب و از زمان نت اصلی
          final gl = min(90.0, (end - t) * .4 / c);
          for (var k = 0; k < c; k++) {
            hit(t + gl * k, g[k].d, v * .7, takeHand(null), label: 'نت زینتی', grace: true);
          }
          t += gl * c;
        }
      }

      if (n.tremolo > 0 && n.tremType != 'stop') {
        // ریز: ضربه‌های پیاپی دست راست و چپ؛ اگر دو نت باشد بین آن دو
        var span = end - t;
        var total = sus;
        var pitches = [n.d];
        if (n.tremType == 'start') {
          SheetNote? p;
          for (final m in all) {
            if (m.tremType == 'stop' && m.voice == n.voice && m.at > n.at && (p == null || m.at < p.at)) p = m;
          }
          if (p != null) {
            skip.add(p);
            pitches = [n.d, p.d];
            total += sustain(p);
            end = ms(p.at + sustain(p));
            span = end - t;
            litMap['trem'] = max(litMap['trem'] ?? 0, _litMs('trem', end - t0));
          }
        }
        var count = (total * pow(2, n.tremolo)).round();
        count = max(1, min(count, (span / 40).floor()));
        for (var k = 0; k < count; k++) {
          hit(t + span * k / count, pitches[k % pitches.length],
              k == 0 ? v : v * (.64 + .1 * sin(k * 1.3)), takeHand(k == 0 ? n : null),
              note: k == 0 ? focus : null, label: label, hard: k == 0 && firm);
        }
      } else if (n.ornament != null) {
        final up = n.d + 1, low = n.d - 1, span = end - t;
        late List<int> seq;
        late double gap;
        switch (n.ornament) {
          case 'trill':
            final c = max(2, (span / 80).floor());
            seq = [for (var k = 0; k < c; k++) (k.isEven || k == c - 1) ? n.d : up];
            gap = span / c;
          case 'mordent':
            seq = [n.d, low, n.d];
            gap = min(60.0, span / 4);
          case 'imordent':
            seq = [n.d, up, n.d];
            gap = min(60.0, span / 4);
          default: // turn
            seq = [up, n.d, low, n.d];
            gap = min(70.0, span / 6);
        }
        for (var k = 0; k < seq.length; k++) {
          hit(t + gap * k, seq[k], k == 0 ? v : v * .75, takeHand(k == 0 ? n : null),
              note: k == 0 ? focus : null, label: label, hard: k == 0 && firm);
        }
      } else if (n.gliss && ii + 1 < items.length) {
        // لغزش مضراب روی سیم‌های میان این نت و نت بعدی
        final target = items[ii + 1].notes.map((m) => m.d).reduce(max);
        final step = target > n.d ? 1 : -1;
        final mid = [for (var d = n.d + step; d != target; d += step) d];
        hit(t, n.d, v, takeHand(n), note: focus, label: label, hard: firm);
        if (mid.isNotEmpty) {
          final gap = min(45.0, (ms(items[ii + 1].at) - t) / (mid.length + 1));
          for (var k = 0; k < mid.length; k++) {
            hit(t + gap * (k + 1), mid[k], v * (.5 + .2 * k / mid.length), takeHand(null));
          }
        }
      } else {
        hit(t, n.d, v, takeHand(n), note: focus, label: label, hard: firm);
        if (n.staccato) damp(t + min(160.0, (end - t) * .45), n.d);
      }
    }
    // دکمه‌های تکنیک روی زودترین ضربهٔ این گروه روشن می‌شوند (نت زینتی کوتاه پیش از ضرب می‌آید)
    var firstStrike = -1;
    for (var q = strikeFrom; q < out.length; q++) {
      if (!out[q].damp && (firstStrike < 0 || out[q].ms < out[firstStrike].ms)) firstStrike = q;
    }
    if (firstStrike >= 0) out[firstStrike].lit = litMap;
    prev = t0;
  }
  out.sort((a, b) => a.ms.compareTo(b.ms));
  return out;
}
