import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:printing/printing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'engrave.dart';
import 'santur_play.dart';

// «نت به آهنگ»: خواندن نت چاپی (کلید سل) از عکس یا PDF و نواختن آن

/// اگر true باشد، صفحهٔ سنتور بعد از بازگشت از این صفحه نت‌ها را خودکار می‌نوازد
bool sheetPlayOnSantur = false;

// رنگ پیش‌فرض هر نت: دو ر می فا سل لا سی
const noteColors = [
  Color(0xFFD32F2F), Color(0xFFEF6C00), Color(0xFFF9A825), Color(0xFF2E7D32),
  Color(0xFF00838F), Color(0xFF1565C0), Color(0xFF7B1FA2),
];

class SheetNote {
  SheetNote(this.x, this.y, this.s, this.staff, this.d, this.beats);
  final double x, y, s; // position in image, staff spacing
  final int staff;
  int d; // diatonic index: octave * 7 + note (0 = دو)
  double beats;
  double at = 0, dur = 0; // MusicXML: onset and written length in quarter notes
  int voice = 1, alter = 0, bar = 0;
  double restBefore = 0; // سکوت (به ضرب) درست پیش از این نت
  bool up = true, tieStart = false, tiedStop = false;
  // تکنیک‌های سنتور
  final graces = <SheetNote>[]; // نت‌های زینتی پیش از این نت
  bool grace = false, slash = true; // اگر خود نت زینتی است (slash = کوتاه)
  int tremolo = 0; // تعداد خط ریز (۰ = ندارد)
  String? tremType; // single / start / stop
  String? ornament; // trill, mordent, imordent, turn
  bool accent = false, strong = false, staccato = false, tenuto = false;
  bool fermata = false, arpeggio = false, gliss = false;
  int hand = -1; // ۰ راست، ۱ چپ، -۱ خودکار
  Color? custom; // chosen by the user
  Color get color => custom ?? noteColors[n];
  int get n => d % 7;
  int get r => (d ~/ 7 - (n < 2 ? 4 : 3)).clamp(0, 2);
}

/// سکوتی که از روی عکس پیدا شده. slot: -۱ صدای بالا، ۰ وسط (همهٔ نت‌ها)، ۱ صدای پایین
class RestMark {
  RestMark(this.x, this.y, this.s, this.staff, this.beats, this.bar, this.slot, {this.whole = false});
  final double x, y, s, beats;
  final int staff, slot;
  final bool whole;
  int bar;
}

class SheetPageData {
  SheetPageData(this.rgba, this.w, this.h, this.notes);
  final Uint8List rgba;
  final int w, h;
  final List<SheetNote> notes;
  final rests = <RestMark>[];
  ui.Image? image;
  Score? score;
}

class _Blob {
  int x0 = 1 << 30, y0 = 1 << 30, x1 = 0, y1 = 0, area = 0;
  bool border = false;
  int get w => x1 - x0 + 1;
  int get h => y1 - y0 + 1;
  double get cx => (x0 + x1) / 2;
  double get cy => (y0 + y1) / 2;
}

List<_Blob> _blobs(Uint8List m, int w, int h) {
  final seen = Uint8List(w * h);
  final out = <_Blob>[];
  final stack = <int>[];
  for (var i = 0; i < w * h; i++) {
    if (m[i] == 0 || seen[i] == 1) continue;
    final b = _Blob();
    seen[i] = 1;
    stack.add(i);
    while (stack.isNotEmpty) {
      final p = stack.removeLast();
      final x = p % w, y = p ~/ w;
      b.area++;
      b.x0 = min(b.x0, x);
      b.x1 = max(b.x1, x);
      b.y0 = min(b.y0, y);
      b.y1 = max(b.y1, y);
      if (x == 0 || y == 0 || x == w - 1 || y == h - 1) b.border = true;
      for (final q in [if (x > 0) p - 1, if (x < w - 1) p + 1, if (y > 0) p - w, if (y < h - 1) p + w]) {
        if (m[q] == 1 && seen[q] == 0) {
          seen[q] = 1;
          stack.add(q);
        }
      }
    }
    out.add(b);
  }
  return out;
}

/// Black = 1. Local-mean threshold so that uneven light in photos is fine.
Uint8List _binarize(Uint8List c, int w, int h) {
  final g = Uint8List(w * h);
  for (var i = 0; i < w * h; i++) {
    final a = c[i * 4 + 3];
    final v = (c[i * 4] * 3 + c[i * 4 + 1] * 6 + c[i * 4 + 2]) ~/ 10;
    g[i] = (v * a + 255 * (255 - a)) ~/ 255;
  }
  final sum = Int32List((w + 1) * (h + 1));
  for (var y = 0; y < h; y++) {
    var row = 0;
    for (var x = 0; x < w; x++) {
      row += g[y * w + x];
      sum[(y + 1) * (w + 1) + x + 1] = sum[y * (w + 1) + x + 1] + row;
    }
  }
  final k = max(15, w ~/ 60);
  final out = Uint8List(w * h);
  for (var y = 0; y < h; y++) {
    final a = max(0, y - k), b = min(h, y + k);
    for (var x = 0; x < w; x++) {
      final l = max(0, x - k), r = min(w, x + k);
      final s = sum[b * (w + 1) + r] - sum[a * (w + 1) + r] - sum[b * (w + 1) + l] + sum[a * (w + 1) + l];
      final v = g[y * w + x];
      if (v < 200 && v * (r - l) * (b - a) < s * .85) out[y * w + x] = 1;
    }
  }
  return out;
}

/// Straightens a slightly rotated photo by shifting columns.
Uint8List _deskew(Uint8List rgba, Uint8List bin, int w, int h) {
  var best = 0.0, bestScore = -1.0;
  for (var k = -20; k <= 20; k++) {
    final t = k * .004;
    final rows = Float64List(h);
    for (var y = 0; y < h; y += 1) {
      for (var x = 0; x < w; x += 4) {
        if (bin[y * w + x] == 1) {
          final yy = (y + (x - w / 2) * t).round();
          if (yy >= 0 && yy < h) rows[yy]++;
        }
      }
    }
    final score = rows.fold(0.0, (a, v) => a + v * v);
    if (score > bestScore) {
      bestScore = score;
      best = t;
    }
  }
  if (best == 0) return rgba;
  final out = Uint8List(w * h * 4)..fillRange(0, w * h * 4, 255);
  for (var x = 0; x < w; x++) {
    final shift = ((x - w / 2) * best).round();
    for (var y = 0; y < h; y++) {
      final from = y - shift;
      if (from >= 0 && from < h) {
        out.setRange((y * w + x) * 4, (y * w + x) * 4 + 4, rgba, (from * w + x) * 4);
      }
    }
  }
  return out;
}

SheetPageData readSheet((Uint8List, int, int) args) {
  var (rgba, w, h) = args;
  rgba = _deskew(rgba, _binarize(rgba, w, h), w, h);
  final bin = _binarize(rgba, w, h);
  // staff lines: rows that are mostly black
  final lines = <(double, int)>[]; // (center, thickness)
  var start = -1;
  for (var y = 0; y <= h; y++) {
    var count = 0;
    if (y < h) {
      for (var x = 0; x < w; x++) {
        count += bin[y * w + x];
      }
    }
    if (count > w * .4) {
      if (start < 0) start = y;
    } else if (start >= 0) {
      lines.add(((start + y - 1) / 2, y - start));
      start = -1;
    }
  }
  final staves = <List<(double, int)>>[];
  for (var i = 0; i + 4 < lines.length;) {
    final g = lines.sublist(i, i + 5);
    final s = (g[4].$1 - g[0].$1) / 4;
    if (s >= 6 && [for (var k = 0; k < 4; k++) g[k + 1].$1 - g[k].$1].every((v) => (v - s).abs() < s * .25)) {
      staves.add(g);
      i += 5;
    } else {
      i++;
    }
  }
  final notes = <SheetNote>[];
  final restMarks = <RestMark>[];
  var barBase = 0;
  for (var si = 0; si < staves.length; si++) {
    final st = staves[si];
    final s = (st[4].$1 - st[0].$1) / 4;
    final thick = st.map((l) => l.$2).reduce(max);
    var top = max(0, (st[0].$1 - 5 * s).round()), bottom = min(h, (st[4].$1 + 5 * s).round());
    if (si > 0) top = max(top, ((staves[si - 1][4].$1 + st[0].$1) / 2).round());
    if (si + 1 < staves.length) bottom = min(bottom, ((st[4].$1 + staves[si + 1][0].$1) / 2).round());
    final rh = bottom - top;
    final img = Uint8List.fromList(Uint8List.sublistView(bin, top * w, bottom * w));
    var left = 0;
    final mid = st[2].$1.round();
    while (left < w - 1 && bin[mid * w + left] == 0) {
      left++;
    }
    // remove staff lines, keeping symbols that cross them
    for (final l in st) {
      final c = l.$1.round() - top;
      for (var x = 0; x < w; x++) {
        int? at;
        for (final o in [0, -1, 1]) {
          if (c + o >= 0 && c + o < rh && img[(c + o) * w + x] == 1) {
            at = c + o;
            break;
          }
        }
        if (at == null) continue;
        var a = at, b = at;
        while (a > 0 && img[(a - 1) * w + x] == 1) {
          a--;
        }
        while (b < rh - 1 && img[(b + 1) * w + x] == 1) {
          b++;
        }
        if (b - a + 1 <= thick + 1) {
          for (var y = a; y <= b; y++) {
            img[y * w + x] = 0;
          }
        }
      }
    }
    bool black(int x, int y) => x >= 0 && x < w && y >= 0 && y < rh && img[y * w + x] == 1;

    // longest stem touching a head: (x, tip y, length)
    (int, int, int) stem(_Blob b) {
      var res = (0, 0, 0);
      for (var x = (b.cx - s * .85).round(); x <= (b.cx + s * .85).round(); x++) {
        var y = b.cy.round();
        final from = [0, -1, 1, -2, 2, -3, 3].map((o) => y + (o * s * .15).round()).where((v) => black(x, v));
        if (from.isEmpty) continue;
        y = from.first;
        var a = y, z = y;
        while (black(x, a - 1)) {
          a--;
        }
        while (black(x, z + 1)) {
          z++;
        }
        if (z - a > res.$3) res = (x, b.cy - a > z - b.cy ? a : z, z - a);
      }
      return res;
    }

    int flags((int, int, int) t, double headY) {
      final dir = headY > t.$2 ? 1 : -1;
      var level = 0;
      for (final dx in [-s * .4, s * .4]) {
        var run = 0, found = 0;
        for (var k = 0; k <= (s * 2.3).round(); k++) {
          final y = t.$2 + dir * k;
          if ((y - headY).abs() < s * .8) break;
          if (black((t.$1 + dx).round(), y)) {
            run++;
          } else {
            if (run >= s * .25) found++;
            run = 0;
          }
        }
        if (run >= s * .25) found++;
        level = max(level, found);
      }
      return min(level, 3);
    }

    // filled heads: places where a box of about one head is almost all black
    final bw = max(3, (s * .7).round()), bh = max(3, (s * .65).round());
    final core = Uint8List(w * rh);
    final col = Int32List(w);
    for (var y = 0; y < rh; y++) {
      for (var x = 0; x < w; x++) {
        col[x] += img[y * w + x] - (y >= bh ? img[(y - bh) * w + x] : 0);
      }
      if (y < bh - 1) continue;
      var acc = 0;
      for (var x = 0; x < w; x++) {
        acc += col[x] - (x >= bw ? col[x - bw] : 0);
        if (x >= bw - 1 && acc >= bw * bh * .9) core[(y - bh ~/ 2) * w + x - bw ~/ 2] = 1;
      }
    }
    // barlines: thin vertical lines that fill the staff exactly
    final barX = <double>[];
    final yt = st[0].$1.round() - top, yb = st[4].$1.round() - top, pad = max(2, (s * .6).round());
    var thin = 0;
    for (var x = left + (s * 2).round(); x <= w; x++) {
      var full = x < w && yt - pad >= 0 && yb + pad < rh;
      for (var y = yt; full && y <= yb; y++) {
        if (img[y * w + x] == 0) full = false;
      }
      full = full && img[(yt - pad) * w + x] == 0 && img[(yb + pad) * w + x] == 0;
      if (full) {
        thin++;
      } else if (thin > 0) {
        if (thin <= s && (barX.isEmpty || x - thin / 2 - barX.last > s)) barX.add(x - thin / 2);
        thin = 0;
      }
    }
    final heads = <(_Blob, double, bool)>[]; // (head, beats, stem up)
    final skip = left + s * 3.5; // clef
    for (final c in _blobs(core, w, rh)) {
      if (c.cx < skip || c.w > s * 1.4) continue;
      final t = stem(c);
      if (t.$3 < s * 2.4) continue;
      final k = max(1, ((c.h - s * .35) / s).round() + 1); // stacked chord
      for (var j = 0; j < min(k, 4); j++) {
        final b = _Blob()
          ..x0 = c.x0
          ..x1 = c.x1
          ..y0 = (c.cy + (j - (k - 1) / 2) * s).round()
          ..area = 1;
        b.y1 = b.y0;
        heads.add((b, 1 / (1 << flags(t, b.cy)), t.$2 < b.cy));
      }
    }
    // hollow heads: closed white holes wider than tall
    final white = Uint8List(w * rh);
    for (var i = 0; i < w * rh; i++) {
      white[i] = 1 - img[i];
    }
    for (final b in _blobs(white, w, rh)) {
      if (b.border || b.cx < skip || b.w < s * .5 || b.w > s * 1.3 || b.h < s * .25 || b.h > s) continue;
      if (b.w < b.h || b.area < b.w * b.h * .45) continue;
      if (heads.any((e) => (e.$1.cx - b.cx).abs() < s && (e.$1.cy - b.cy).abs() < s * .6)) continue;
      // a head has a thin outline: white again just beyond it
      if (black(b.cx.round(), b.y0 - (s * .8).round()) && black(b.cx.round(), b.y1 + (s * .8).round())) continue;
      final t = stem(b);
      heads.add((b, t.$3 >= s * 2.4 ? 2 : 4, t.$2 <= b.cy));
    }
    final comps = _blobs(img, w, rh);
    final dots = comps
        .where((d) => d.w >= s * .2 && d.w <= s * .6 && d.h >= s * .2 && d.h <= s * .6)
        .toList();
    heads.sort((a, b) => a.$1.cx.compareTo(b.$1.cx));
    // a long stem is not a barline: heads sit right next to it
    barX.removeWhere((x) => heads.any((h) => (h.$1.cx - x).abs() < s * .85));
    _Blob? last;
    for (final (b, beats, up) in heads) {
      final y = b.cy + top;
      if (last != null && (b.cx - last.cx).abs() < s * .7 && (b.cy - last.cy).abs() < s * .7) continue;
      last = b;
      // bottom line of the treble staff = می (octave 4)
      final d = 30 + ((st[4].$1 - y) / (s / 2)).round();
      final dotted = dots.any((o) => o.cx - b.cx > s * .85 && o.cx - b.cx < s * 1.8 && (o.cy - b.cy).abs() < s * .7);
      notes.add(SheetNote(b.cx, y, s, si, d, dotted ? beats * 1.5 : beats)
        ..up = up
        ..bar = barBase + barX.where((v) => v < b.cx).length);
    }
    // سکوت‌ها: ربع، دو و گرد. هشتم و شانزدهم عمداً خوانده نمی‌شوند چون با نت زینتی اشتباه می‌شوند
    if (heads.isNotEmpty) {
      for (final b in comps) {
        if (b.border || b.cx < skip) continue;
        final rw = b.w / s, rt = b.h / s, cy = b.cy + top;
        String? kind;
        if (rw >= .7 && rw <= 1.35 && rt >= 2.85 && rt <= 3.8) {
          // ربع: زیگزاگ؛ برخلاف bemol/دیز هیچ خط عمودیِ بلند ندارد
          var run = 0;
          for (var x = b.x0; x <= b.x1; x++) {
            var r = 0;
            for (var y = b.y0; y <= b.y1; y++) {
              if (img[y * w + x] == 1) {
                r++;
                run = max(run, r);
              } else {
                r = 0;
              }
            }
          }
          if (run / s / rt < .8) kind = 'quarter';
        } else if (rw >= .8 && rw <= 1.7 && rt >= .3 && rt <= .7 && b.area >= b.w * b.h * .8) {
          // مستطیل پُر: گرد زیر خط دوم آویزان است، دو روی خط وسط نشسته
          final mid = (st[1].$1 + st[2].$1) / 2;
          if (cy >= st[1].$1 - s * .2 && cy < mid) {
            kind = 'whole';
          } else if (cy >= mid && cy <= st[2].$1 + s * .2) {
            kind = 'half';
          }
        }
        if (kind == null) continue;
        var beats = kind == 'quarter' ? 1.0 : kind == 'half' ? 2.0 : 4.0;
        if (dots.any((o) => o.cx > b.x1 && o.cx - b.x1 < s * 1.3 && (o.cy - b.cy).abs() < s)) beats *= 1.5;
        final rel = (cy - st[0].$1) / s; // ۰ = خط بالا، ۴ = خط پایین
        final slot = kind == 'quarter' ? (rel < 1.2 ? -1 : (rel > 2.8 ? 1 : 0)) : 0;
        restMarks.add(RestMark(b.cx, cy, s, si, beats, barBase + barX.where((v) => v < b.cx).length, slot,
            whole: kind == 'whole'));
      }
    }
    final here = notes.where((n) => n.staff == si);
    if (here.isNotEmpty) {
      barBase = [...here.map((n) => n.bar), ...restMarks.where((r) => r.staff == si).map((r) => r.bar)].reduce(max) + 1;
    }
  }
  // سکوتِ وسط (که همهٔ صداها را ساکت می‌کند) به نتِ بعدی‌اش می‌چسبد
  for (final r in restMarks.where((r) => r.slot == 0)) {
    for (final n in notes) {
      if (n.staff > r.staff || n.staff == r.staff && n.x > r.x) {
        n.restBefore += r.beats;
        break;
      }
    }
  }
  return SheetPageData(rgba, w, h, notes)..rests.addAll(restMarks);
}

Future<(Uint8List, int, int)> _decode(Uint8List bytes) async {
  final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
  final desc = await ui.ImageDescriptor.encoded(buffer);
  final codec = await desc.instantiateCodec(targetWidth: desc.width > 2000 ? 2000 : null);
  final img = (await codec.getNextFrame()).image;
  final data = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
  return (data!.buffer.asUint8List(), img.width, img.height);
}

/// .mxl is a zip: return the score xml inside it
String unzipMxl(Uint8List b) {
  final v = ByteData.sublistView(b);
  int u16(int i) => v.getUint16(i, Endian.little);
  int u32(int i) => v.getUint32(i, Endian.little);
  var end = b.length - 22;
  while (end > 0 && u32(end) != 0x06054b50) {
    end--;
  }
  var p = u32(end + 16);
  for (var k = 0; k < u16(end + 10); k++) {
    final method = u16(p + 10), size = u32(p + 20), nameLen = u16(p + 28), local = u32(p + 42);
    final name = utf8.decode(b.sublist(p + 46, p + 46 + nameLen));
    if (!name.startsWith('META-INF') && (name.endsWith('.xml') || name.endsWith('.musicxml'))) {
      final from = local + 30 + u16(local + 26) + u16(local + 28);
      final data = b.sublist(from, from + size);
      return utf8.decode(method == 0 ? data : ZLibDecoder(raw: true).convert(data));
    }
    p += 46 + nameLen + u16(p + 30) + u16(p + 32);
  }
  throw const FormatException('فایل mxl نت ندارد');
}

/// First part (first staff) of a MusicXML score. x = onset * 100, so equal onsets form a chord.
Score parseMusicXml(String xml) {
  String? tag(String s, String t) => RegExp('<$t>([^<]*)</$t>').firstMatch(s)?.group(1)?.trim();
  final part = RegExp(r'<part\s[^>]*>.*?</part>', dotAll: true).firstMatch(xml)?.group(0);
  if (part == null) throw const FormatException('MusicXML نامعتبر است');
  final notes = <SheetNote>[];
  final rests = <SheetRest>[];
  final starts = <double>[];
  final tempos = <double, double>{};
  final dyns = <(double, double)>[];
  final wedges = <(double, String)>[];
  final pendingGraces = <SheetNote>[];
  var divisions = 1.0, start = 0.0, fifths = 0, beats = 4, beatType = 4;
  var keyed = false, timed = false;
  for (final m in RegExp(r'<measure\b.*?</measure>', dotAll: true).allMatches(part)) {
    final bar = starts.length;
    starts.add(start);
    final text = m.group(0)!;
    if (!keyed && tag(text, 'fifths') != null) {
      fifths = int.parse(tag(text, 'fifths')!);
      keyed = true;
    }
    if (!timed && tag(text, 'beats') != null && tag(text, 'beat-type') != null) {
      beats = int.parse(tag(text, 'beats')!);
      beatType = int.parse(tag(text, 'beat-type')!);
      timed = true;
    }
    var now = start, last = start, end = start;
    // <sound tempo> outside any <direction> applies at the start of the measure
    final loose = text.replaceAll(RegExp(r'<direction\b.*?</direction>', dotAll: true), '');
    for (final s in RegExp(r'<sound[^>]*tempo="([0-9.]+)"').allMatches(loose)) {
      tempos[start] = double.parse(s.group(1)!);
    }
    final items = RegExp(r'<(divisions|note|backup|forward|direction)\b[^>]*>(.*?)</\1>', dotAll: true);
    for (final e in items.allMatches(text)) {
      final kind = e.group(1)!, body = e.group(2)!;
      if (kind == 'divisions') {
        divisions = double.parse(body.trim());
        continue;
      }
      if (kind == 'direction') {
        final tp = RegExp(r'<sound[^>]*tempo="([0-9.]+)"').firstMatch(body)?.group(1);
        if (tp != null) tempos[now] = double.parse(tp);
        for (final e in _dynLevel.entries) {
          if (body.contains('<${e.key}/>')) dyns.add((now, e.value));
        }
        final w = RegExp(r'<wedge\s+type="(crescendo|diminuendo|stop)"').firstMatch(body)?.group(1);
        if (w != null) wedges.add((now, w));
        continue;
      }
      if (body.contains('<grace')) {
        // نت زینتی: وقت نمی‌گیرد؛ به نت بعدی می‌چسبد
        final st = tag(body, 'staff');
        final gs = tag(body, 'step'), go = tag(body, 'octave');
        if (gs != null && go != null && (st == null || st == '1')) {
          pendingGraces.add(SheetNote(now * 100, 0, 1, 0, int.parse(go) * 7 + 'CDEFGAB'.indexOf(gs), .25)
            ..grace = true
            ..slash = !RegExp(r'<grace[^>]*slash="no"').hasMatch(body)
            ..at = now);
        }
        continue;
      }
      final length = double.parse(tag(body, 'duration') ?? '0') / divisions;
      if (kind == 'backup') {
        now -= length;
        continue;
      }
      if (kind == 'forward') {
        now += length;
        end = max(end, now);
        continue;
      }
      final chord = body.contains('<chord');
      final at = chord ? last : now;
      if (!chord) {
        last = now;
        now += length;
      }
      end = max(end, now);
      final staff = tag(body, 'staff');
      if (staff != null && staff != '1') continue;
      final voice = int.tryParse(tag(body, 'voice') ?? '1') ?? 1;
      if (body.contains('<rest')) {
        pendingGraces.clear();
        rests.add(SheetRest(at, length, voice, bar));
        continue;
      }
      final step = tag(body, 'step'), octave = tag(body, 'octave');
      if (step == null || octave == null) continue;
      final note = SheetNote(at * 100, 0, 1, 0, int.parse(octave) * 7 + 'CDEFGAB'.indexOf(step), length)
        ..at = at
        ..dur = length
        ..voice = voice
        ..bar = bar
        ..alter = double.parse(tag(body, 'alter') ?? '0').round()
        ..tiedStop = RegExp(r'<tie\s+type="stop"').hasMatch(body)
        ..tieStart = RegExp(r'<tie\s+type="start"').hasMatch(body);
      readTechniques(note, body);
      if (pendingGraces.isNotEmpty) {
        note.graces.addAll(pendingGraces);
        pendingGraces.clear();
      }
      notes.add(note);
    }
    start = end;
  }
  notes.sort((a, b) => a.at.compareTo(b.at));
  // for playback each sounding note lasts until the next onset
  final sounding = notes.where((n) => !n.tiedStop).toList();
  var next = start;
  for (var i = sounding.length - 1; i >= 0; i--) {
    if (i + 1 < sounding.length && sounding[i + 1].at > sounding[i].at) next = sounding[i + 1].at;
    sounding[i].beats = max(.125, next - sounding[i].at);
  }
  return Score(notes, rests, starts, fifths, beats, beatType)
    ..tempos.addAll(tempos)
    ..dynamics.addAll(dyns)
    ..wedges.addAll(wedges);
}

const _dynLevel = <String, double>{
  'pppp': .2, 'ppp': .28, 'pp': .38, 'p': .5, 'mp': .62, 'mf': .74,
  'f': .86, 'ff': .95, 'fff': 1.0, 'sf': 1.0, 'sfz': 1.0, 'fp': .6,
};

/// Techniques written on one <note> of a MusicXML score.
void readTechniques(SheetNote n, String body) {
  final trem = RegExp(r'<tremolo[^>]*type="(\w+)"').firstMatch(body)?.group(1) ??
      (body.contains('<tremolo') ? 'single' : null);
  if (trem != null) {
    n.tremType = trem == 'unmeasured' ? 'single' : trem;
    n.tremolo = int.tryParse(RegExp(r'<tremolo[^>]*>(\d)</tremolo>').firstMatch(body)?.group(1) ?? '') ?? 3;
  }
  n
    ..accent = body.contains('<accent') || body.contains('<soft-accent')
    ..strong = body.contains('<strong-accent')
    ..staccato = body.contains('<staccato') || body.contains('<staccatissimo') || body.contains('<spiccato')
    ..tenuto = body.contains('<tenuto')
    ..fermata = body.contains('<fermata')
    ..arpeggio = body.contains('<arpeggiate')
    ..gliss = RegExp(r'<(glissando|slide)[^>]*type="start"').hasMatch(body);
  if (body.contains('<trill-mark') || body.contains('<shake') || body.contains('<wavy-line')) {
    n.ornament = 'trill';
  } else if (body.contains('<inverted-mordent')) {
    n.ornament = 'imordent';
  } else if (body.contains('<mordent')) {
    n.ornament = 'mordent';
  } else if (body.contains('<turn') || body.contains('<delayed-turn') || body.contains('<inverted-turn')) {
    n.ornament = 'turn';
  }
  // V (up-bow) = left hand, down-bow = right hand
  if (body.contains('<up-bow')) n.hand = 1;
  if (body.contains('<down-bow')) n.hand = 0;
}

class SheetPlayerPage extends StatefulWidget {
  const SheetPlayerPage(
      {super.key, required this.onPluck, required this.label, required this.bpm, this.onStrike, this.onDamp});
  final void Function(int r, int n) onPluck;
  /// ضربهٔ سنتوری با شدت و نوع مضراب (۰ نرم، ۱ معمولی، ۲ سخت)
  final void Function(int r, int n, double v, int hard)? onStrike;
  /// خاموش‌کردن سیم (نت کوتاه)
  final void Function(int r, int n)? onDamp;
  final String Function(int r, int n) label;
  final double bpm;
  @override
  State<SheetPlayerPage> createState() => _SheetPlayerPageState();
}

class _SheetPlayerPageState extends State<SheetPlayerPage> {
  final pages = <SheetPageData>[];
  final keys = <SheetNote, GlobalKey>{};
  SheetNote? current;
  late double bpm = widget.bpm;
  String info = 'عکس یا PDF نت (کلید سل) را انتخاب کن';
  bool busy = false;
  bool showNames = true;
  bool santur = true; // اجرای حرفه‌ای سنتور با همهٔ تکنیک‌ها
  final view = TransformationController();
  final content = GlobalKey();
  final scoreBox = GlobalKey();
  final scorePos = <SheetNote, Offset>{};
  double scoreS = 8;
  int edits = 0;
  Size viewport = Size.zero;

  /// Sets the zoom and, if given, brings a point of the page into view.
  void look(double scale, [Offset? point]) {
    final box = content.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    final t = view.value.getTranslation();
    final old = view.value.getMaxScaleOnAxis();
    var x = t.x * scale / old, y = t.y * scale / old;
    if (point != null) {
      x = viewport.width / 2 - point.dx * scale;
      y = viewport.height * .4 - point.dy * scale;
    }
    x = x.clamp(min(0.0, viewport.width - box.size.width * scale), 0.0);
    y = y.clamp(min(0.0, viewport.height - box.size.height * scale), 0.0);
    view.value = Matrix4.diagonal3Values(scale, scale, 1)..setTranslationRaw(x, y, 0);
  }

  void follow(SheetNote n) {
    final at = scorePos[n];
    final sb = scoreBox.currentContext?.findRenderObject() as RenderBox?;
    final cb = content.currentContext?.findRenderObject() as RenderBox?;
    if (at != null && sb != null && cb != null) {
      look(view.value.getMaxScaleOnAxis(), sb.localToGlobal(at, ancestor: cb));
      return;
    }
    final note = keys[n]?.currentContext?.findRenderObject() as RenderBox?;
    final box = content.currentContext?.findRenderObject() as RenderBox?;
    if (note == null || box == null) return;
    look(view.value.getMaxScaleOnAxis(), note.localToGlobal(Offset.zero, ancestor: box));
  }
  int run = 0;
  // کلید دکمه‌های تکنیک (برای اسکرول خودکار به تکنیکِ در حال اجرا)
  final chipKeys = List.generate(24, (_) => GlobalKey());
  Object? scrolledFor; // نت (حالت ویرایش) یا شمارندهٔ روشن‌شدن (هنگام پخش)

  // روشن/خاموش‌شدن دکمه‌های تکنیک هنگام پخش
  // کلیدها به همان ترتیب دکمه‌های techniqueBar هستند (کلید 'none' = دکمهٔ بدون حالت)
  static const _techIds = [
    'trem', 'graceUp', 'graceDown', 'none', 'trill', 'mordent', 'turn',
    'accent', 'tenuto', 'staccato', 'arp', 'gliss', 'fermata', 'handR', 'handL',
  ];
  Set<String> lit = {}; // تکنیک‌های روشنِ لحظهٔ پخش
  int litSeq = 0; // هر رویداد روشن‌شدن یک شماره؛ تایمرهای قدیمی نادیده گرفته می‌شوند
  int liveRun = -1; // شمارهٔ پخشی که دکمه‌ها را زنده دنبال می‌کند
  bool get live => liveRun == run;

  /// دکمه‌های تکنیک نتِ تازه را جایگزین قبلی‌ها می‌کند و هرکدام پس از مدتش خاموش می‌شود
  void light(Map<String, double> m) {
    final seq = ++litSeq;
    final keys = m.keys.toSet();
    if (!(keys.length == lit.length && keys.containsAll(lit))) lit = keys;
    m.forEach((k, durMs) {
      Timer(Duration(milliseconds: durMs.round()), () {
        if (!mounted || seq != litSeq || !lit.contains(k)) return;
        setState(() => lit = {...lit}..remove(k));
      });
    });
  }

  List<SheetNote> get all => [for (final p in pages) ...p.notes];

  /// Notes that sound together form one group.
  List<List<SheetNote>> get groups {
    final out = <List<SheetNote>>[];
    for (final n in all.where((n) => !n.tiedStop)) {
      final g = out.isEmpty ? null : out.last.first;
      if (g != null && g.staff == n.staff && (n.x - g.x).abs() < n.s * .6) {
        out.last.add(n);
      } else {
        out.add([n]);
      }
    }
    return out;
  }

  Future<void> load() async {
    final file = await openFile(acceptedTypeGroups: const [
      XTypeGroup(label: 'score', mimeTypes: ['*/*'])
    ]);
    if (file == null || !mounted) return;
    final Uint8List data;
    try {
      data = await file.readAsBytes();
    } catch (e) {
      if (mounted) setState(() => info = 'خطا در خواندن فایل: $e');
      return;
    }
    await openBytes(file.name, data, save: true);
  }

  // ---- تاریخچهٔ فایل‌ها ----
  static const _histKey = 'sheet_history';

  Future<List<Map<String, dynamic>>> historyIndex() async {
    final p = await SharedPreferences.getInstance();
    try {
      return [for (final e in jsonDecode(p.getString(_histKey) ?? '[]') as List) Map<String, dynamic>.from(e as Map)];
    } catch (_) {
      return [];
    }
  }

  Future<File> _histFile(String id) async {
    final dir = Directory('${(await getApplicationDocumentsDirectory()).path}/sheet_history');
    if (!await dir.exists()) await dir.create(recursive: true);
    return File('${dir.path}/$id.bin');
  }

  /// بایت‌های یک فایل تاریخچه (روی حافظهٔ گوشی؛ نسخه‌های قدیمی‌تر از تنظیمات خوانده می‌شوند)
  Future<Uint8List?> readHistory(String id) async {
    try {
      final f = await _histFile(id);
      if (await f.exists()) return await f.readAsBytes();
      final old = (await SharedPreferences.getInstance()).getString('sheet_file_$id');
      return old == null ? null : base64Decode(old);
    } catch (_) {
      return null;
    }
  }

  Future<void> deleteHistory(String id) async {
    try {
      final f = await _histFile(id);
      if (await f.exists()) await f.delete();
      await (await SharedPreferences.getInstance()).remove('sheet_file_$id');
    } catch (_) {}
  }

  /// فایل واردشده را روی گوشی در تاریخچه نگه می‌دارد (نسخهٔ تکراری جایگزین می‌شود)
  Future<bool> saveHistory(String name, Uint8List bytes) async {
    try {
      final p = await SharedPreferences.getInstance();
      final idx = await historyIndex();
      for (final e in idx.where((e) => e['name'] == name && e['size'] == bytes.length).toList()) {
        await deleteHistory('${e['id']}');
        idx.remove(e);
      }
      final id = DateTime.now().millisecondsSinceEpoch.toString();
      await (await _histFile(id)).writeAsBytes(bytes, flush: true);
      idx.insert(0, {'id': id, 'name': name, 'size': bytes.length, 'ts': DateTime.now().millisecondsSinceEpoch});
      await p.setString(_histKey, jsonEncode(idx));
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> showHistory() async {
    final p = await SharedPreferences.getInstance();
    final idx = await historyIndex();
    if (!mounted) return;
    String two(int v) => v.toString().padLeft(2, '0');
    await showModalBottomSheet<void>(
      context: context,
      builder: (c) => Directionality(
        textDirection: TextDirection.rtl,
        child: StatefulBuilder(
          builder: (c, set) => SafeArea(
            child: idx.isEmpty
                ? const SizedBox(height: 120, child: Center(child: Text('تاریخچه خالی است')))
                : ListView(shrinkWrap: true, children: [
                    for (final e in idx)
                      ListTile(
                        title: Text('${e['name']}', maxLines: 1, overflow: TextOverflow.ellipsis),
                        subtitle: Text(() {
                          final d = DateTime.fromMillisecondsSinceEpoch((e['ts'] as num).toInt());
                          return '${d.year}/${two(d.month)}/${two(d.day)}  ${two(d.hour)}:${two(d.minute)}';
                        }()),
                        onTap: () async {
                          final b = await readHistory('${e['id']}');
                          if (c.mounted) Navigator.pop(c);
                          if (b != null && mounted) openBytes('${e['name']}', b);
                        },
                        trailing: IconButton(
                          tooltip: 'حذف از تاریخچه',
                          icon: const Icon(Icons.close),
                          onPressed: () async {
                            await deleteHistory('${e['id']}');
                            idx.remove(e);
                            await p.setString(_histKey, jsonEncode(idx));
                            set(() {});
                          },
                        ),
                      ),
                  ]),
          ),
        ),
      ),
    );
  }

  Future<void> openBytes(String name, Uint8List bytes, {bool save = false}) async {
    run++;
    setState(() {
      busy = true;
      info = 'در حال خواندن نت…';
      pages.clear();
      keys.clear();
      current = null;
      view.value = Matrix4.identity();
    });
    try {
      Future<void> add((Uint8List, int, int) raw) async {
        final p = await compute(readSheet, raw);
        final base = all.isEmpty ? 0 : [...all.map((n) => n.bar), for (final q in pages) ...q.rests.map((r) => r.bar)].reduce(max) + 1;
        for (final n in p.notes) {
          n.bar += base;
        }
        for (final r in p.rests) {
          r.bar += base;
        }
        final done = Completer<ui.Image>();
        ui.decodeImageFromPixels(p.rgba, p.w, p.h, ui.PixelFormat.rgba8888, done.complete);
        p.image = await done.future;
        if (mounted) setState(() => pages.add(p));
      }

      final lower = name.toLowerCase();
      final zipped = bytes.length > 4 && bytes[0] == 0x50 && bytes[1] == 0x4B;
      final head = utf8.decode(bytes.sublist(0, min(bytes.length, 600)), allowMalformed: true);
      if (zipped || lower.endsWith('xml') || head.contains('<?xml') || head.contains('<score-partwise')) {
        final xml = zipped ? unzipMxl(bytes) : utf8.decode(bytes);
        final tempo = RegExp(r'<sound[^>]*tempo="([0-9.]+)"').firstMatch(xml)?.group(1);
        if (tempo != null) bpm = double.parse(tempo).clamp(40.0, 160.0);
        final sc = parseMusicXml(xml);
        pages.add(SheetPageData(Uint8List(0), 0, 0, sc.notes)..score = sc);
      } else if (bytes.length > 4 && String.fromCharCodes(bytes.sublist(0, 4)) == '%PDF') {
        await for (final r in Printing.raster(bytes, dpi: 180)) {
          // transparent PDF background is treated as white
          final c = Uint8List.fromList(r.pixels);
          for (var i = 0; i < c.length; i += 4) {
            final a = c[i + 3];
            if (a == 255) continue;
            for (var k = 0; k < 3; k++) {
              c[i + k] = (c[i + k] * a + 255 * (255 - a)) ~/ 255;
            }
            c[i + 3] = 255;
          }
          await add((c, r.width, r.height));
          if (!mounted || pages.length >= 8) break;
        }
      } else {
        await add(await _decode(bytes));
      }
      final found = techniqueSummary(all);
      info = all.isEmpty
          ? 'نتی پیدا نشد؛ تصویر واضح و صاف‌تری بده'
          : '${all.length} نت${pages.fold<int>(0, (a, q) => a + q.rests.length) > 0 ? ' و ${pages.fold<int>(0, (a, q) => a + q.rests.length)} سکوت' : ''} پیدا شد. برای اصلاح روی هر نت بزن${found.isEmpty ? '' : ' | $found'}';
      if (save && all.isNotEmpty && !await saveHistory(name, bytes)) {
        info = '$info | ذخیره در تاریخچه ممکن نشد';
      }
    } catch (e) {
      info = 'خطا در خواندن فایل: $e';
    }
    if (mounted) setState(() => busy = false);
  }

  /// Asks key, meter and voices before converting.
  Future<(int, String, bool)?> askSpecs() async {
    var fifths = 0, meter = '4/4';
    var voices = all.where((n) => n.up).length > 3 && all.where((n) => !n.up).length > 3;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => Directionality(
        textDirection: TextDirection.rtl,
        child: StatefulBuilder(
          builder: (c, set) => AlertDialog(
            title: const Text('مشخصات نت'),
            content: Column(mainAxisSize: MainAxisSize.min, children: [
              DropdownButton<int>(
                value: fifths,
                isExpanded: true,
                items: [
                  for (var f = -7; f <= 7; f++)
                    DropdownMenuItem(value: f, child: Text(f == 0 ? 'بدون علامت' : f < 0 ? '${-f} بمل' : '$f دیز'))
                ],
                onChanged: (v) => set(() => fifths = v!),
              ),
              DropdownButton<String>(
                value: meter,
                isExpanded: true,
                items: [for (final m in ['2/4', '3/4', '4/4', '6/8', '12/8', '3/8', '2/2']) DropdownMenuItem(value: m, child: Text(m))],
                onChanged: (v) => set(() => meter = v!),
              ),
              CheckboxListTile(
                value: voices,
                onChanged: (v) => set(() => voices = v!),
                title: const Text('دو صدایی (نت‌های ساقه‌بالا و ساقه‌پایین جدا)'),
              ),
            ]),
            actions: [TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('تبدیل'))],
          ),
        ),
      ),
    );
    return ok == true ? (fifths, meter, voices) : null;
  }

  /// Recognized (and corrected) notes as MusicXML with measures, key, meter, two voices and the santur techniques.
  String buildXml(int fifths, String meter, bool voices) {
    const types = {1: '32nd', 2: '16th', 4: 'eighth', 8: 'quarter', 16: 'half', 32: 'whole'};
    final meterParts = meter.split('/');
    final barLen = int.parse(meterParts[0]) * 4 / int.parse(meterParts[1]); // طول میزان به ضرب
    (String, int) voiceXml(List<SheetNote> ns, int voice, List<RestMark> rs) {
      ns.sort((a, b) => a.x.compareTo(b.x));
      final rq = [...rs]..sort((a, b) => a.x.compareTo(b.x));
      var ri = 0;
      final out = StringBuffer();
      var total = 0;
      void rest(RestMark r) {
        final len = max(1, ((r.whole ? barLen : r.beats) * 8).round());
        var base = 1;
        while (base * 2 <= min(len, 32)) {
          base *= 2;
        }
        out.write('<note><rest/><duration>$len</duration><voice>$voice</voice><type>${types[base]}</type>'
            '${len * 2 == base * 3 ? '<dot/>' : ''}</note>');
        total += len;
      }

      for (var i = 0; i < ns.length;) {
        while (ri < rq.length && rq[ri].x < ns[i].x) {
          rest(rq[ri++]);
        }
        final g = [ns[i]];
        var j = i + 1;
        while (j < ns.length && ns[j].x - ns[i].x < ns[i].s * .6) {
          g.add(ns[j]);
          j++;
        }
        i = j;
        final len = max(1, (g.map((n) => n.beats).reduce(min) * 8).round());
        var base = 1;
        while (base * 2 <= min(len, 32)) {
          base *= 2;
        }
        for (var k = 0; k < g.length; k++) {
          final n = g[k], a = keyAlter(n.n, fifths);
          if (k == 0) {
            for (final gr in n.graces) {
              final ga = keyAlter(gr.n, fifths);
              out.write('<note><grace${gr.slash ? ' slash="yes"' : ''}/><pitch><step>${'CDEFGAB'[gr.n]}</step>'
                  '${ga != 0 ? '<alter>$ga</alter>' : ''}<octave>${gr.d ~/ 7}</octave></pitch>'
                  '<voice>$voice</voice><type>16th</type></note>');
            }
          }
          final art = [
            if (n.strong) '<strong-accent/>' else if (n.accent) '<accent/>',
            if (n.staccato) '<staccato/>',
            if (n.tenuto) '<tenuto/>',
          ].join();
          final orn = [
            if (n.tremolo > 0 && n.tremType != 'stop') '<tremolo type="${n.tremType ?? 'single'}">${n.tremolo}</tremolo>',
            if (n.ornament == 'trill') '<trill-mark/>',
            if (n.ornament == 'mordent') '<mordent/>',
            if (n.ornament == 'imordent') '<inverted-mordent/>',
            if (n.ornament == 'turn') '<turn/>',
          ].join();
          final tech = n.hand == 1 ? '<up-bow/>' : n.hand == 0 ? '<down-bow/>' : '';
          final extra = [
            if (n.fermata) '<fermata/>',
            if (n.arpeggio) '<arpeggiate/>',
            if (n.gliss) '<glissando type="start" number="1"/>',
          ].join();
          final notations = [
            if (art.isNotEmpty) '<articulations>$art</articulations>',
            if (orn.isNotEmpty) '<ornaments>$orn</ornaments>',
            if (tech.isNotEmpty) '<technical>$tech</technical>',
            extra,
          ].join();
          out.write('<note>${k > 0 ? '<chord/>' : ''}<pitch><step>${'CDEFGAB'[n.n]}</step>'
              '${a != 0 ? '<alter>$a</alter>' : ''}<octave>${n.d ~/ 7}</octave></pitch>'
              '<duration>$len</duration><voice>$voice</voice><type>${types[base]}</type>'
              '${len * 2 == base * 3 ? '<dot/>' : ''}<stem>${voice == 1 ? 'up' : 'down'}</stem>'
              '${notations.isEmpty ? '' : '<notations>$notations</notations>'}</note>');
        }
        total += len;
      }
      while (ri < rq.length) {
        rest(rq[ri++]);
      }
      return (out.toString(), total);
    }

    final parts = meter.split('/');
    final bars = <int, List<SheetNote>>{};
    for (final n in all) {
      bars.putIfAbsent(n.bar, () => []).add(n);
    }
    final out = StringBuffer('<?xml version="1.0" encoding="UTF-8"?>\n<score-partwise version="3.1">'
        '<part-list><score-part id="P1"><part-name>Santur</part-name></score-part></part-list><part id="P1">');
    var number = 1;
    final rbars = <int, List<RestMark>>{};
    for (final p in pages) {
      for (final r in p.rests) {
        rbars.putIfAbsent(r.bar, () => []).add(r);
      }
    }
    for (final k in ({...bars.keys, ...rbars.keys}.toList()..sort())) {
      final ns = bars[k] ?? <SheetNote>[];
      final br = rbars[k] ?? <RestMark>[];
      final top = voices ? ns.where((n) => n.up).toList() : ns, low = voices ? ns.where((n) => !n.up).toList() : <SheetNote>[];
      final restsTop = voices ? br.where((r) => r.slot <= 0).toList() : br.where((r) => r.slot == 0).toList();
      final restsLow = voices ? br.where((r) => r.slot > 0).toList() : <RestMark>[];
      final a = voiceXml(top, 1, restsTop), b = voiceXml(low, 2, restsLow);
      out.write('<measure number="$number">');
      if (number == 1) {
        out.write('<attributes><divisions>8</divisions><key><fifths>$fifths</fifths></key>'
            '<time><beats>${parts[0]}</beats><beat-type>${parts[1]}</beat-type></time>'
            '<clef><sign>G</sign><line>2</line></clef></attributes>'
            '<direction placement="above"><direction-type><words/></direction-type><sound tempo="${bpm.round()}"/></direction>');
      }
      out.write(a.$1);
      if (a.$2 > 0 && b.$2 > 0) out.write('<backup><duration>${a.$2}</duration></backup>');
      out.write('${b.$1}</measure>');
      number++;
    }
    out.write('</part></score-partwise>');
    return '$out';
  }

  Future<void> export() async {
    final spec = await askSpecs();
    if (spec == null) return;
    final xml = buildXml(spec.$1, spec.$2, spec.$3);
    await Printing.sharePdf(bytes: Uint8List.fromList(utf8.encode(xml)), filename: 'santur.musicxml');
  }

  List<SheetPageData>? rasterBackup;

  /// Photo/PDF notes -> MusicXML (in memory) -> engraved score that plays with all santur techniques.
  Future<void> convertToScore() async {
    final spec = await askSpecs();
    if (spec == null) return;
    try {
      final sc = parseMusicXml(buildXml(spec.$1, spec.$2, spec.$3));
      run++;
      setState(() {
        rasterBackup = List.of(pages);
        pages
          ..clear()
          ..add(SheetPageData(Uint8List(0), 0, 0, sc.notes)..score = sc);
        keys.clear();
        current = null;
        edits++;
        info = 'نت به MusicXML تبدیل شد. حالا پخش با تکنیک‌های سنتور';
      });
    } catch (e) {
      setState(() => info = 'خطا در تبدیل: $e');
    }
  }

  void backToImage() {
    final back = rasterBackup;
    if (back == null) return;
    run++;
    setState(() {
      pages
        ..clear()
        ..addAll(back);
      rasterBackup = null;
      keys.clear();
      current = null;
    });
  }

  Future<void> play() async {
    if (santur && all.isNotEmpty) return playSantur();
    final id = ++run;
    final list = groups;
    var from = list.indexWhere((g) => g.contains(current));
    if (from < 0 || from == list.length - 1) from = 0;
    for (final g in list.skip(from)) {
      if (!mounted || id != run) return;
      final pause = g.map((n) => n.restBefore).reduce(max);
      if (pause > 0) {
        await Future.delayed(Duration(milliseconds: (60000 / bpm * pause).round()));
        if (!mounted || id != run) return;
      }
      setState(() => current = g.first);
      follow(g.first);
      for (final n in g) {
        widget.onPluck(n.r, n.n);
      }
      await Future.delayed(Duration(milliseconds: (60000 / bpm * g.map((n) => n.beats).reduce(min)).round()));
    }
  }

  /// اجرای فهرست ضربه‌ها با ساعت دقیق (نه جمع‌شدن تأخیرها)
  Future<void> perform(List<Strike> strikes, int from, int id, {bool liveTech = false}) async {
    if (strikes.isEmpty) return;
    final origin = strikes[from].ms;
    final sw = Stopwatch()..start();
    var litEnd = 0.0; // زمانی که آخرین دکمهٔ روشن خاموش می‌شود
    if (liveTech) {
      // دکمه‌های تکنیک از همین لحظه فقط تکنیک‌های در حال اجرا را نشان می‌دهند
      setState(() {
        litSeq++;
        lit = {};
        liveRun = id;
      });
    }
    for (var i = from; i < strikes.length; i++) {
      final s = strikes[i];
      final wait = s.ms - origin - sw.elapsedMilliseconds;
      if (wait > 2) await Future.delayed(Duration(milliseconds: wait.floor()));
      if (!mounted || id != run) return;
      if (s.damp) {
        widget.onDamp?.call(s.r, s.n);
        continue;
      }
      final strike = widget.onStrike;
      if (strike != null) {
        strike(s.r, s.n, s.v, s.hard);
      } else {
        widget.onPluck(s.r, s.n);
      }
      final note = s.note;
      final lt = liveTech ? s.lit : null;
      if (note != null || lt != null) {
        setState(() {
          if (note != null) {
            current = note;
            if (s.label.isNotEmpty) info = s.label;
          }
          if (lt != null) light(lt);
        });
        if (lt != null) {
          litEnd = s.ms + lt.values.fold<double>(0, (a, b) => max(a, b));
        }
        if (note != null) follow(note);
      }
    }
    // آخرین تکنیک هم تا پایان مدتش روشن بماند، بعد دکمه‌ها به حالت عادی برگردند
    final rest = litEnd - origin - sw.elapsedMilliseconds;
    if (liveTech && rest > 0) await Future.delayed(Duration(milliseconds: rest.ceil() + 30));
    if (liveTech && mounted && id == run) {
      setState(() {
        litSeq++;
        lit = {};
        liveRun = -1;
      });
    }
  }

  Future<void> playSantur() async {
    final id = ++run;
    final score = pages.isNotEmpty ? pages.first.score : null;
    final strikes = buildSantur(score: score, groups: groups, bpm: bpm);
    var from = 0;
    final cur = current;
    if (cur != null) {
      final i = strikes.indexWhere((s) => s.note == cur);
      if (i > 0 && i < strikes.length - 1) {
        from = i;
        // نت زینتی درست پیش از نت انتخابی هم شنیده شود
        while (from > 0 && strikes[from - 1].grace) {
          from--;
        }
      }
    }
    await perform(strikes, from, id, liveTech: true);
  }

  /// شنیدن یک نت با تکنیک‌هایش
  void preview(SheetNote n) {
    final id = ++run;
    perform(buildSantur(groups: [
      [n]
    ], bpm: bpm), 0, id);
  }

  void tech(void Function(SheetNote) f) {
    final n = current;
    if (n == null) return;
    setState(() {
      f(n);
      edits++;
    });
    preview(n);
  }

  void edit(void Function(SheetNote) f) {
    final n = current;
    if (n == null) return;
    setState(() {
      f(n);
      edits++;
    });
    if (all.contains(n)) widget.onPluck(n.r, n.n);
  }

  /// Same text format as the home page (top note of each chord).
  String get text => [
        '=${bpm.round()}',
        for (final g in groups)
          () {
            final n = g.reduce((a, b) => a.d > b.d ? a : b);
            final name = widget.label(n.r, n.n).split(' ').first;
            final suffix = n.r == 0 ? '_' : n.r == 2 ? '+' : '';
            return '$name$suffix${n.beats == 1 ? '' : ':${n.beats}'}';
          }()
      ].join(' ');

  @override
  void dispose() {
    run++;
    view.dispose();
    super.dispose();
  }

  /// نوار تکنیک‌ها: تکنیک‌های نتِ در حال اجرا (یا انتخاب‌شده) خودکار رنگ می‌گیرند
  Widget techniqueBar(SheetNote c) {
    final items = <(String, bool, void Function(SheetNote), Color)>[
      ('ریز ${c.tremolo > 0 ? c.tremolo : ''}', c.tremolo > 0, (n) {
        n.tremolo = n.tremolo >= 3 ? 0 : n.tremolo + 1;
        n.tremType = n.tremolo == 0 ? null : 'single';
      }, const Color(0xFFFF7043)),
      ('نت زینتی بالا', c.graces.any((g) => g.d > c.d),
          (n) => n.graces.add(SheetNote(n.x, n.y, n.s, n.staff, n.d + 1, .25)..grace = true), const Color(0xFF00ACC1)),
      ('نت زینتی پایین', c.graces.any((g) => g.d < c.d),
          (n) => n.graces.add(SheetNote(n.x, n.y, n.s, n.staff, n.d - 1, .25)..grace = true), const Color(0xFF1E88E5)),
      ('حذف زینتی', false, (n) => n.graces.clear(), const Color(0xFF90A4AE)),
      ('تریل', c.ornament == 'trill', (n) => n.ornament = n.ornament == 'trill' ? null : 'trill', const Color(0xFFAB47BC)),
      ('موردنت', c.ornament == 'mordent' || c.ornament == 'imordent',
          (n) => n.ornament = (n.ornament == 'mordent' || n.ornament == 'imordent') ? null : 'mordent', const Color(0xFFEC407A)),
      ('ترن', c.ornament == 'turn', (n) => n.ornament = n.ornament == 'turn' ? null : 'turn', const Color(0xFF7E57C2)),
      ('تأکید', c.accent || c.strong, (n) {
        final on = n.accent || n.strong;
        n.accent = !on;
        n.strong = false;
      }, const Color(0xFFFFB300)),
      ('کشیده', c.tenuto, (n) => n.tenuto = !n.tenuto, const Color(0xFF9CCC65)),
      ('کوتاه', c.staccato, (n) => n.staccato = !n.staccato, const Color(0xFF43A047)),
      ('آرپژ', c.arpeggio, (n) => n.arpeggio = !n.arpeggio, const Color(0xFF26A69A)),
      ('لغزش', c.gliss, (n) => n.gliss = !n.gliss, const Color(0xFF42A5F5)),
      ('مکث', c.fermata, (n) => n.fermata = !n.fermata, const Color(0xFFBDBDBD)),
      ('دست راست', c.hand == 0, (n) => n.hand = n.hand == 0 ? -1 : 0, const Color(0xFF4C8DFF)),
      ('دست چپ', c.hand == 1, (n) => n.hand = n.hand == 1 ? -1 : 1, const Color(0xFFFF8A4C)),
    ];
    // هنگام پخش فقط تکنیکِ در حال اجرا روشن است و بعد از مدتش خاموش می‌شود؛
    // در حالت عادی (انتخاب/ویرایش نت) تکنیک‌های همان نت روشن‌اند
    final liveNow = live;
    bool isOn(int i) => liveNow ? lit.contains(_techIds[i]) : items[i].$2;
    // اولین تکنیک روشن را در دید بیاور
    final stamp = liveNow ? litSeq : c;
    if (scrolledFor != stamp) {
      scrolledFor = stamp;
      var first = -1;
      for (var i = 0; i < items.length; i++) {
        if (isOn(i)) {
          first = i;
          break;
        }
      }
      if (first >= 0) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final ctx = chipKeys[first].currentContext;
          if (ctx == null) return;
          if (liveNow) {
            // هنگام پخش فقط اگر دکمه بیرون از دید است حرکت کن (بدون لرزش)
            Scrollable.ensureVisible(ctx,
                duration: const Duration(milliseconds: 150),
                alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd);
          } else {
            Scrollable.ensureVisible(ctx, duration: const Duration(milliseconds: 150), alignment: .5);
          }
        });
      }
    }
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(children: [
        const Text('تکنیک: '),
        for (var i = 0; i < items.length; i++)
          Padding(
            key: chipKeys[i],
            padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 6),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                boxShadow: isOn(i) ? [BoxShadow(color: items[i].$4.withAlpha(150), blurRadius: 10, spreadRadius: 1)] : null,
              ),
              child: FilterChip(
                label: Text(items[i].$1,
                    style: TextStyle(
                        color: isOn(i) ? Colors.white : null,
                        fontWeight: isOn(i) ? FontWeight.bold : null)),
                selected: isOn(i),
                showCheckmark: false,
                selectedColor: items[i].$4,
                onSelected: (_) => tech(items[i].$3),
              ),
            ),
          ),
      ]),
    );
  }

  Widget score(SheetPageData p) => ScoreView(
        key: scoreBox,
        score: p.score!,
        current: current,
        names: showNames,
        rev: edits,
        label: (n) => widget.label(n.r, n.n).split(' ').first,
        onLayout: (pos, size) {
          scorePos
            ..clear()
            ..addAll(pos);
          scoreS = size;
        },
        onTap: (n) {
          run++;
          setState(() => current = n);
          widget.onPluck(n.r, n.n);
        },
      );

  Widget page(SheetPageData p) => p.score != null ? score(p) : LayoutBuilder(builder: (context, box) {
        final k = box.maxWidth / p.w;
        return SizedBox(
          height: p.h * k,
          child: Stack(children: [
            Positioned.fill(child: RawImage(image: p.image, fit: BoxFit.fill)),
            // colored note heads (tap to select)
            for (final n in p.notes)
              Positioned(
                key: keys[n] ??= GlobalKey(),
                left: (n.x - n.s * .65) * k,
                top: (n.y - n.s * .5) * k,
                width: n.s * 1.3 * k,
                height: n.s * k,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    run++;
                    setState(() => current = n);
                    widget.onPluck(n.r, n.n);
                  },
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: n.color.withAlpha(190),
                      borderRadius: BorderRadius.all(Radius.elliptical(n.s * .65 * k, n.s * .5 * k)),
                      border: n == current ? Border.all(color: const Color(0xFFFF6F00), width: 3) : null,
                      boxShadow: n == current
                          ? [BoxShadow(color: const Color(0xFFFFC107), blurRadius: n.s * k * 1.2, spreadRadius: n.s * k * .6)]
                          : null,
                    ),
                  ),
                ),
              ),
            // note names: no background, only a thin white glow
            if (showNames)
              for (final n in p.notes)
                Positioned(
                  left: n.x * k - 20,
                  top: (n.y + n.s * .5) * k,
                  width: 40,
                  child: IgnorePointer(
                    child: Text(widget.label(n.r, n.n).split(' ').first,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: n.color,
                            height: 1,
                            fontSize: (n.s * k * 1.2).clamp(8.0, 18.0),
                            fontWeight: FontWeight.w900,
                            shadows: const [
                              Shadow(color: Colors.white, blurRadius: 2),
                              Shadow(color: Colors.white, blurRadius: 3),
                            ])),
                  ),
                ),
          ]),
        );
      });

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('نت به آهنگ'), toolbarHeight: 40),
        body: SafeArea(
          child: Column(children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                TextButton(onPressed: busy ? null : load, child: const Text('باز کردن عکس / PDF / MusicXML')),
                TextButton(onPressed: busy ? null : showHistory, child: const Text('تاریخچه')),
                TextButton(onPressed: busy || pages.isEmpty || pages.any((p) => p.score != null) ? null : export, child: const Text('تبدیل به MusicXML')),
                TextButton(
                    onPressed: busy || pages.isEmpty || pages.any((p) => p.score != null) ? null : convertToScore,
                    child: const Text('تبدیل و اجرا با تکنیک‌ها')),
                if (rasterBackup != null) TextButton(onPressed: backToImage, child: const Text('بازگشت به عکس')),
                IconButton(tooltip: 'پخش', onPressed: busy ? null : play, icon: const Icon(Icons.play_arrow)),
                IconButton(tooltip: 'توقف', onPressed: () => run++, icon: const Icon(Icons.stop)),
                TextButton(
                    onPressed: () => setState(() => santur = !santur),
                    child: Text(santur ? 'اجرای سنتوری: روشن' : 'اجرای ساده')),
                Text('تمپو ${bpm.round()}'),
                SizedBox(width: 130, child: Slider(value: bpm, min: 40, max: 160, onChanged: (v) => setState(() => bpm = v))),
                TextButton(
                    onPressed: () => setState(() => showNames = !showNames),
                    child: Text(showNames ? 'پنهان‌کردن نام نت‌ها' : 'نمایش نام نت‌ها')),
                TextButton(
                    onPressed: () => view.value = Matrix4.identity(),
                    child: const Text('اندازهٔ عادی')),
                TextButton(onPressed: () => edit((n) => n.d++), child: const Text('نت بالاتر')),
                TextButton(onPressed: () => edit((n) => n.d--), child: const Text('نت پایین‌تر')),
                TextButton(
                    onPressed: () => edit((n) => n.beats = n.beats >= 4 ? .25 : n.beats * 2),
                    child: const Text('کشش')),
                TextButton(
                    onPressed: () => edit((n) {
                          for (final p in pages) {
                            p.notes.remove(n);
                          }
                          current = null;
                        }),
                    child: const Text('حذف')),
                TextButton(
                    onPressed: busy || all.isEmpty ? null : () => Navigator.pop(context, text),
                    child: const Text('ارسال به سنتور')),
                TextButton(
                    onPressed: busy || all.isEmpty
                        ? null
                        : () {
                            run++;
                            sheetPlayOnSantur = true;
                            Navigator.pop(context, text);
                          },
                    child: const Text('اجرا روی سنتور')),
              ]),
            ),
            Text(current == null
                ? info
                : '${widget.label(current!.r, current!.n)} | کشش ${current!.beats}'
                    '${techniqueLabel(current!).isEmpty ? '' : ' | ${techniqueLabel(current!)}'}'),
            if (current != null)
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Text('رنگ نت: '),
                for (final c in [...noteColors, Colors.black])
                  GestureDetector(
                    onTap: () => setState(() => current!.custom = c),
                    child: Container(width: 24, height: 24, margin: const EdgeInsets.all(3), color: c),
                  ),
              ]),
            if (current != null) techniqueBar(current!),
            if (busy) const LinearProgressIndicator(),
            Expanded(
              // two fingers: zoom, one finger: move
              child: LayoutBuilder(builder: (context, box) {
                viewport = box.biggest;
                return InteractiveViewer(
                  transformationController: view,
                  constrained: false,
                  minScale: 1,
                  maxScale: 6,
                  child: SizedBox(
                    key: content,
                    width: box.maxWidth,
                    child: Column(children: [for (final p in pages) page(p)]),
                  ),
                );
              }),
            ),
          ]),
        ),
      );
}
