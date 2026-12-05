import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/storage/local_storage.dart' show sharedPrefsProvider;

/// قدم‌های انجام‌شده‌ی مسیرِ «الفبا، خط و تلفظ». کلید: «زبان|شناسه‌ی قدم» (مثلاً zh|tones).
class StartPathDone extends StateNotifier<Set<String>> {
  final SharedPreferences _p;
  static const String _k = 'start-path-done-v1';
  StartPathDone(this._p) : super(_load(_p));

  static Set<String> _load(SharedPreferences p) {
    try {
      final s = p.getString(_k);
      if (s == null || s.isEmpty) return <String>{};
      return (jsonDecode(s) as List).map((e) => e.toString()).toSet();
    } catch (_) {
      return <String>{};
    }
  }

  void _save() {
    try {
      _p.setString(_k, jsonEncode(state.toList()));
    } catch (_) {}
  }

  bool isDone(String lang, String step) => state.contains('$lang|$step');

  void set(String lang, String step, bool done) {
    final key = '$lang|$step';
    final next = {...state};
    if (done) {
      next.add(key);
    } else {
      next.remove(key);
    }
    state = next;
    _save();
  }
}

final startPathDoneProvider =
    StateNotifierProvider<StartPathDone, Set<String>>(
        (ref) => StartPathDone(ref.watch(sharedPrefsProvider)));
