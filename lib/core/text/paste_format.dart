// قالبِ متنِ پیست‌شده (خط‌ها + بولد/تیتر). متنِ داستان «تمیز» (بدونِ ** و #) ذخیره می‌شود تا
// ترجمه و صدا خراب نشوند؛ جای بولدها جدا و روی گوشی نگه داشته می‌شود (کلید = متنِ پاراگراف/جمله).
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../story/long_text_prep.dart' show splitSentencesText;

class PasteFormat {
  PasteFormat._();

  static const String _key = 'paste_format_v1';
  static const int _max = 4000;
  static final Map<String, List<List<int>>> _map = {};
  static Future<void>? _loading;

  static Future<void> load() => _loading ??= _read();

  static Future<void> _read() async {
    try {
      final sp = await SharedPreferences.getInstance();
      final raw = sp.getString(_key);
      if (raw == null) return;
      (jsonDecode(raw) as Map<String, dynamic>).forEach((k, v) {
        _map.putIfAbsent(
            k, () => [for (final r in v as List) List<int>.from(r as List)]);
      });
    } catch (_) {}
  }

  /// بازه‌های بولدِ [text]؛ null = این متن از پیستِ قالب‌دار نیامده.
  static List<List<int>>? ranges(String text) => _map[text];

  /// متنِ مارک‌داونِ سبک → خط‌های تمیز + بازه‌های بولدِ هر خط.
  static (List<String>, Map<String, List<List<int>>>) parse(String md) {
    final raw = md.split(RegExp(r'\r\n|\r|\n|\u2028|\u2029'));
    // خط‌های شکسته‌ی PDF (وسطِ جمله) به هم وصل می‌شوند
    final joined = <String>[];
    var canJoin = false;
    for (final r in raw) {
      final l = r.trim();
      if (l.isEmpty) {
        canJoin = false;
        continue;
      }
      if (canJoin && RegExp(r'^[a-z]').hasMatch(l)) {
        joined.last = '${joined.last} $l';
      } else {
        joined.add(l);
      }
      canJoin = l.length >= 45 && !RegExp(r'[.!?؟。:：]["”»’)*]*$').hasMatch(l);
    }

    final lines = <String>[];
    final bold = <String, List<List<int>>>{};
    for (var l in joined) {
      // خطِ جداکننده (---) و ردیفِ جداکننده‌ی جدول
      if (RegExp(r'^[|\s:\-_*]+$').hasMatch(l)) continue;
      final heading = RegExp(r'^#{1,6}\s+').hasMatch(l);
      l = l
          .replaceFirst(RegExp(r'^#{1,6}\s+'), '')
          .replaceFirst(RegExp(r'^[-*]\s+'), '• ')
          .replaceAll(RegExp(r'[ \t\u00A0\u2000-\u200A\u202F]+'), ' ');
      final out = StringBuffer();
      final ranges = <List<int>>[];
      final parts = l.split('**');
      for (var i = 0; i < parts.length; i++) {
        final start = out.length;
        out.write(parts[i]);
        if (i.isOdd && i < parts.length - 1 && parts[i].isNotEmpty) {
          ranges.add([start, out.length]);
        }
      }
      final text = out.toString().trimRight();
      if (text.isEmpty) continue;
      lines.add(text);
      bold[text] = heading
          ? [
              [0, text.length]
            ]
          : [
              for (final r in ranges)
                if (r[0] < text.length)
                  [r[0], r[1] > text.length ? text.length : r[1]]
            ];
    }
    return (lines, bold);
  }

  /// ثبتِ قالبِ پاراگراف‌ها و جمله‌هایشان.
  static Future<void> register(
      List<String> paras, Map<String, List<List<int>>> bold) async {
    await load();
    void put(String k, List<List<int>> v) {
      // ویرایشِ متنِ تمیز نباید بولدِ قبلیِ پاراگرافِ دست‌نخورده را پاک کند
      if (v.isEmpty && (_map[k]?.isNotEmpty ?? false)) return;
      _map.remove(k);
      _map[k] = v;
    }

    for (final p in paras) {
      final b = bold[p] ?? const <List<int>>[];
      put(p, b);
      var cursor = 0;
      for (final s in splitSentencesText(p)) {
        final at = p.indexOf(s, cursor);
        if (at < 0) continue;
        cursor = at + s.length;
        put(s, [
          for (final r in b)
            if (r[1] > at && r[0] < cursor)
              [
                r[0] > at ? r[0] - at : 0,
                (r[1] < cursor ? r[1] : cursor) - at
              ]
        ]);
      }
    }
    while (_map.length > _max) {
      _map.remove(_map.keys.first);
    }
    try {
      final sp = await SharedPreferences.getInstance();
      await sp.setString(_key, jsonEncode(_map));
    } catch (_) {}
  }
}
