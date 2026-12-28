package com.linglearn.app.overlay;

import android.content.Context;
import android.content.SharedPreferences;

import java.io.IOException;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.atomic.AtomicBoolean;

import okhttp3.HttpUrl;
import okhttp3.Interceptor;
import okhttp3.OkHttpClient;
import okhttp3.Request;
import okhttp3.Response;

/**
 * 🔁 همتای backend_failover_io.dart برای OkHttp: فقط میزبانِ درخواستِ Worker را عوض می‌کند.
 * خودش هیچ درخواستی را دوباره نمی‌فرستد.
 */
final class BackendFailover implements Interceptor {
    static final BackendFailover INSTANCE = new BackendFailover();

    private static final String FALLBACK = "https://phrasebook-api.phrasebookapp.workers.dev";
    private static final String PREFS = "FlutterSharedPreferences";
    private static final String K_ACTIVE = "flutter.backend_active";
    private static final String K_SINCE = "flutter.backend_since";

    private static final OkHttpClient PROBE = new OkHttpClient.Builder()
            .callTimeout(6, TimeUnit.SECONDS)
            .build();
    private static final ExecutorService IO = Executors.newSingleThreadExecutor();
    private static final AtomicBoolean checking = new AtomicBoolean();
    private static volatile long lastCheck = 0;

    private BackendFailover() {}

    @Override
    public Response intercept(Chain chain) throws IOException {
        Request req = chain.request();
        HttpUrl primary = HttpUrl.parse(BackendConfig.BASE);
        HttpUrl fallback = HttpUrl.parse(FALLBACK);
        if (primary == null || fallback == null || primary.host().equals(fallback.host())
                || !req.url().host().equals(primary.host())) {
            return chain.proceed(req);
        }
        SharedPreferences sp = prefs();
        if (sp != null && "fallback".equals(sp.getString(K_ACTIVE, ""))) {
            if (System.currentTimeMillis() - sp.getLong(K_SINCE, 0) > 6L * 3600 * 1000) {
                check(true);            // دامنه‌ی اصلی دوباره امتحان شود
            }
            req = req.newBuilder()
                    .url(req.url().newBuilder().host(fallback.host()).port(fallback.port()).build())
                    .build();
        }
        long start = System.currentTimeMillis();
        try {
            return chain.proceed(req);
        } catch (IOException e) {
            // لغوِ سریع توسطِ خودِ اپ خطای شبکه نیست
            if (!chain.call().isCanceled() || System.currentTimeMillis() - start > 5000) check(false);
            throw e;
        }
    }

    private static SharedPreferences prefs() {
        Context c = WorkerAuthNative.ctx();
        return c == null ? null : c.getSharedPreferences(PREFS, Context.MODE_PRIVATE);
    }

    private static void check(final boolean recover) {
        if (System.currentTimeMillis() - lastCheck < 30000 || !checking.compareAndSet(false, true)) return;
        IO.execute(() -> {
            try {
                SharedPreferences sp = prefs();
                if (sp == null) return;
                boolean onFallback = "fallback".equals(sp.getString(K_ACTIVE, ""));
                boolean p = healthy(BackendConfig.BASE);
                if (recover && onFallback) {
                    use(sp, !p);
                    return;
                }
                boolean f = healthy(FALLBACK);
                if (!onFallback && !p && f) use(sp, true);
                else if (onFallback && !f && p) use(sp, false);
            } finally {
                lastCheck = System.currentTimeMillis();
                checking.set(false);
            }
        });
    }

    private static void use(SharedPreferences sp, boolean fallback) {
        sp.edit()
                .putString(K_ACTIVE, fallback ? "fallback" : "primary")
                .putLong(K_SINCE, System.currentTimeMillis())
                .apply();
    }

    private static boolean healthy(String base) {
        try (Response r = PROBE.newCall(new Request.Builder().url(base + "/health").build()).execute()) {
            return r.isSuccessful() && r.body() != null
                    && new org.json.JSONObject(r.body().string()).optBoolean("ok", false);
        } catch (Exception e) {
            return false;
        }
    }
}
