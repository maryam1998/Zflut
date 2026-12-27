package com.linglearn.app.overlay;

import com.linglearn.app.BuildConfig;

/** ⭐ تنها نقطهٔ تنظیم آدرس بک‌اند در سمتِ جاوا. نسخهٔ Dart: lib/core/config/backend_config.dart */
final class BackendConfig {
    static final String BASE = !BuildConfig.BACKEND_BASE_URL.isEmpty()
            ? BuildConfig.BACKEND_BASE_URL
            : "https://phrasebook-api.phrasebookapp.workers.dev";
    private BackendConfig() {}
}
