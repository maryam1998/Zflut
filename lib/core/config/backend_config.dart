/// ⭐ تنها نقطهٔ تنظیم آدرس بک‌اند در سمتِ Dart.
/// نسخهٔ بومیِ اندروید: android/.../overlay/BackendConfig.java — هر دو باید یکی باشند.
/// آدرسِ دیگر فقط برای یک بیلد: --dart-define=BACKEND_BASE_URL (آدرسِ کاملِ HTTPS، بدونِ / آخر)
const String _kOverride = String.fromEnvironment('BACKEND_BASE_URL');
const String kBackendBaseUrl = _kOverride != ''
    ? _kOverride
    : 'https://phrasebook-api.phrasebookapp.workers.dev';
