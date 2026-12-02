import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/storage/local_storage.dart' show sharedPrefsProvider;

/// امتیازِ هر حرف (۰ تا ۵). از ۳ به بالا = «یاد گرفته».
const int kAlphaLearned = 3;

class AlphaProgress extends StateNotifier<Map<String, int>> {
  final SharedPreferences _p;
  static const String _k = 'alpha-progress-v1';
  AlphaProgress(this._p) : super(_load(_p));

  static Map<String, int> _load(SharedPreferences p) {
    try {
      final s = p.getString(_k);
      if (s == null || s.isEmpty) return {};
      final m = jsonDecode(s) as Map;
      return {for (final e in m.entries) e.key as String: (e.value as num).toInt()};
    } catch (_) {
      return {};
    }
  }

  int score(String script, String glyph) => state['$script|$glyph'] ?? 0;

  void record(String script, String glyph, bool ok) {
    final key = '$script|$glyph';
    final cur = state[key] ?? 0;
    final next = ok ? math.min(5, cur + 1) : math.max(0, cur - 1);
    state = {...state, key: next};
    try {
      _p.setString(_k, jsonEncode(state));
    } catch (_) {}
  }
}

final alphaProgressProvider =
    StateNotifierProvider<AlphaProgress, Map<String, int>>(
        (ref) => AlphaProgress(ref.watch(sharedPrefsProvider)));

/// حالتِ نمایشِ رومنایز: always | fade | hide
class AlphaRomanMode extends StateNotifier<String> {
  final SharedPreferences _p;
  static const String _k = 'alpha-roman-mode';
  AlphaRomanMode(this._p) : super(_p.getString(_k) ?? 'fade');
  void set(String v) {
    state = v;
    try {
      _p.setString(_k, v);
    } catch (_) {}
  }
}

final alphaRomanModeProvider =
    StateNotifierProvider<AlphaRomanMode, String>(
        (ref) => AlphaRomanMode(ref.watch(sharedPrefsProvider)));

bool alphaShowRoman(String mode, int score) {
  if (mode == 'always') return true;
  if (mode == 'hide') return false;
  return score < kAlphaLearned; // fade
}
