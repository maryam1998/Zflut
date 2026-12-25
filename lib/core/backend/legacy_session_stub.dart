// موبایل/دسکتاپ: SDK قبلی نشست را در SharedPreferences نگه می‌داشت.
import 'package:shared_preferences/shared_preferences.dart';

final RegExp _key = RegExp(r'^sb-.+-auth-token$');

Map<String, String> readLegacySessions(SharedPreferences prefs) => {
      for (final k in prefs.getKeys())
        if (_key.hasMatch(k) && prefs.get(k) is String) k: prefs.get(k) as String,
    };

Future<void> removeLegacySession(SharedPreferences prefs, String key) async {
  await prefs.remove(key);
}
