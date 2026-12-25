// وب: SDK قبلی نشست را مستقیم در window.localStorage می‌نوشت.
// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;

import 'package:shared_preferences/shared_preferences.dart';

final RegExp _key = RegExp(r'^sb-.+-auth-token$');

Map<String, String> readLegacySessions(SharedPreferences prefs) => {
      for (final e in html.window.localStorage.entries)
        if (_key.hasMatch(e.key)) e.key: e.value,
    };

Future<void> removeLegacySession(SharedPreferences prefs, String key) async {
  html.window.localStorage.remove(key);
}
