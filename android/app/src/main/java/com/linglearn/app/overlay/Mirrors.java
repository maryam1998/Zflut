package com.linglearn.app.overlay;

import android.content.Context;

import org.json.JSONObject;

import java.util.Iterator;

/** آینه‌ی دانلودِ مدل‌ها؛ از بک‌اند می‌آید (lib/core/backend/remote_config.dart). خالی = آدرسِ اصلی. */
public final class Mirrors {
    private Mirrors() {}

    public static String apply(String url) {
        try {
            Context c = WorkerAuthNative.ctx();
            if (c == null || url == null) return url;
            String raw = c.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                    .getString("flutter.zflut-auth-mirrors-v1", "");
            if (raw == null || raw.isEmpty()) return url;
            JSONObject map = new JSONObject(raw);
            String best = null;
            for (Iterator<String> it = map.keys(); it.hasNext(); ) {
                String from = it.next();
                if (url.startsWith(from) && (best == null || from.length() > best.length())) best = from;
            }
            if (best == null) return url;
            String to = map.getString(best);
            return to.startsWith("https://") ? to + url.substring(best.length()) : url;
        } catch (Throwable e) {
            return url;
        }
    }
}
