package com.linglearn.app.overlay;

import android.app.Activity;
import android.content.Context;
import android.content.SharedPreferences;
import android.view.WindowManager;

import okhttp3.OkHttpClient;

/**
 * 🛡 جلوگیری از اسکرین‌شات و ضبطِ ویدیو از صفحه‌ی اپ (FLAG_SECURE) برای همه به‌جز مدیر.
 * پیش‌فرض «بسته» است؛ فقط وقتی سرور حساب را مدیر بداند باز می‌شود
 * (مهمان، خطا یا آفلاین = بسته).
 */
public final class ScreenGuard {

    private static final String PREFS = "FlutterSharedPreferences";
    private static final String TOKEN_KEY = "flutter.worker_token";

    private final Activity activity;
    private final SharedPreferences prefs;
    private final OkHttpClient http = new OkHttpClient();
    // SharedPreferences فقط ارجاعِ ضعیف نگه می‌دارد؛ باید اینجا نگه داشته شود
    private final SharedPreferences.OnSharedPreferenceChangeListener listener;

    public ScreenGuard(Activity activity) {
        this.activity = activity;
        WorkerAuthNative.init(activity);
        block();
        prefs = activity.getSharedPreferences(PREFS, Context.MODE_PRIVATE);
        // ورود، خروج یا عوض‌شدنِ حساب: اول بسته، بعد دوباره از سرور پرسیده می‌شود
        listener = (p, key) -> {
            if (key == null || TOKEN_KEY.equals(key)) {
                block();
                check();
            }
        };
        prefs.registerOnSharedPreferenceChangeListener(listener);
    }

    /** بررسیِ وضعیتِ مدیر در پس‌زمینه. */
    public void check() {
        final String token = WorkerAuthNative.token();
        if (token.isEmpty()) {
            block();
            return;
        }
        new Thread(() -> {
            final boolean admin = WorkerAuthNative.isAdmin(http);
            activity.runOnUiThread(() -> {
                // اگر در این فاصله حساب عوض شده، این جواب دیگر معتبر نیست
                if (!token.equals(WorkerAuthNative.token())) return;
                if (admin) {
                    activity.getWindow().clearFlags(WindowManager.LayoutParams.FLAG_SECURE);
                } else {
                    block();
                }
            });
        }, "screen-guard").start();
    }

    public void dispose() {
        prefs.unregisterOnSharedPreferenceChangeListener(listener);
    }

    private void block() {
        activity.getWindow().addFlags(WindowManager.LayoutParams.FLAG_SECURE);
    }
}
