package com.linglearn.app.overlay;

import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;

import org.json.JSONArray;
import org.json.JSONObject;

import java.util.LinkedHashMap;
import java.util.Locale;
import java.util.Map;

/**
 * 🎥 «تمرین از این ویدیو» — فقط در حافظه‌ی همین جلسه.
 *  • متنِ زیرنویس/صدا هرگز اینجا نمی‌آید؛ فقط عنوان/کانال/لینکِ ویدیو + لغت‌هایی که خودِ کاربر
 *    با دکمه‌های ذخیره‌ی کادر زده (همان‌هایی که وارد WordQueue می‌شوند).
 *  • با عوض‌شدنِ ویدیو (پلیر|عنوان) فهرستِ لغت‌ها خودکار خالی می‌شود.
 *  • وقتی کاربر 🎥 را می‌زند، بسته در SharedPreferences گذاشته می‌شود (اپ ممکن است بسته باشد)،
 *    به اپ خبر می‌دهیم و اپ را جلو می‌آوریم؛ اپ با practiceTake آن را می‌خواند و پاک می‌کند.
 * هر خطایی بی‌صدا گرفته می‌شود تا پخش/ترجمه‌ی زنده هیچ‌وقت تحت‌تأثیر قرار نگیرد.
 */
final class PracticeSession {

    private static final String PREFS = "practice_session";
    private static final String KEY_PENDING = "pending";
    private static final int MAX_WORDS = 40;
    private static final Object LOCK = new Object();

    private static String sessionKey = "";
    /** word(lowercase) → {word, lang, meaning} */
    private static final LinkedHashMap<String, JSONObject> words = new LinkedHashMap<>();

    private PracticeSession() {}

    private static String keyOf(YtMedia.Now np) {
        if (np == null) return "";
        String t = np.title == null ? "" : np.title;
        if (t.isEmpty()) return "";
        return (np.pkg == null ? "" : np.pkg) + "|" + t;
    }

    /** از queueWord صدا زده می‌شود (ذخیره‌ی لغت از کادر). */
    static void addWord(Context ctx, String word, String lang, String meaning) {
        try {
            if (word == null || word.trim().isEmpty()) return;
            YtMedia.Now np = null;
            try { np = YtMedia.nowPlaying(ctx); } catch (Throwable ignored) {}
            String k = keyOf(np);
            synchronized (LOCK) {
                if (!k.isEmpty() && !k.equals(sessionKey)) {
                    words.clear();          // ویدیوی دیگر = جلسه‌ی تازه
                    sessionKey = k;
                } else if (!k.isEmpty()) {
                    sessionKey = k;
                }
                String lw = word.trim().toLowerCase(Locale.ROOT);
                JSONObject cur = words.get(lw);
                String m = meaning == null ? "" : meaning;
                if (cur != null) {
                    if (cur.optString("meaning", "").isEmpty() && !m.isEmpty()) cur.put("meaning", m);
                    return;
                }
                if (words.size() >= MAX_WORDS) {
                    String first = words.keySet().iterator().next();
                    words.remove(first);
                }
                words.put(lw, new JSONObject()
                        .put("word", word.trim())
                        .put("lang", lang == null || lang.isEmpty() ? "en" : lang)
                        .put("meaning", m));
            }
        } catch (Throwable ignored) {}
    }

    /** 🎥 زده شد: بسته را بساز، ذخیره کن، به اپ خبر بده و اپ را جلو بیاور. */
    static boolean request(Context ctx, YtMedia.Now np, String srcLang) {
        return request(ctx, np, srcLang, "");
    }

    /** مثلِ بالا + «content» = نمونه‌ای از متنِ ویدیو تا AI بتواند درباره‌ی محتوای آن گفتگو کند. */
    static boolean request(Context ctx, YtMedia.Now np, String srcLang, String content) {
        return request(ctx, np, srcLang, content, "");
    }

    /**
     * مثلِ بالا + «kind»: '' = ویدیو (رفتارِ قبلی) | 'text' = 💬 «گفتگو درباره‌ی متنِ ذره‌بین»
     * (متنِ خوانده‌شده از صفحه؛ عنوان/کانال/لغت‌های ویدیو نمی‌آید).
     */
    static boolean request(Context ctx, YtMedia.Now np, String srcLang, String content, String kind) {
        try {
            final boolean textKind = "text".equals(kind);
            JSONArray arr = new JSONArray();
            String k = keyOf(np);
            synchronized (LOCK) {
                // اگر ویدیو عوض شده و هنوز لغتی برایش نزده‌اند، لغت‌های ویدیوی قبلی نباید بیایند
                boolean same = k.isEmpty() || k.equals(sessionKey);
                if (same && !textKind) for (JSONObject o : words.values()) arr.put(o);
            }
            JSONObject p = new JSONObject()
                    .put("title", np == null || np.title == null ? "" : np.title)
                    .put("channel", np == null ? "" : (np.artist != null && !np.artist.isEmpty() ? np.artist
                            : (np.app == null ? "" : np.app)))
                    .put("url", np == null || np.url == null ? "" : np.url)
                    .put("pkg", np == null || np.pkg == null ? "" : np.pkg)
                    .put("lang", srcLang == null || srcLang.isEmpty() || "auto".equals(srcLang) ? "en" : srcLang)
                    .put("words", arr)
                    .put("content", content == null ? "" : content)
                    .put("kind", "lesson".equals(kind) ? "lesson" : textKind ? "text" : "")
                    .put("at", System.currentTimeMillis());
            SharedPreferences sp = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE);
            sp.edit().putString(KEY_PENDING, p.toString()).apply();
            BubblePlugin.notifyPracticeRequested();
            try {
                Intent i = ctx.getPackageManager().getLaunchIntentForPackage(ctx.getPackageName());
                if (i != null) {
                    i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_REORDER_TO_FRONT
                            | Intent.FLAG_ACTIVITY_SINGLE_TOP);
                    ctx.startActivity(i);
                }
            } catch (Throwable ignored) {}
            return true;
        } catch (Throwable t) {
            return false;
        }
    }

    /** اپ می‌خواند و پاک می‌شود. null = چیزی منتظر نیست. */
    static String take(Context ctx) {
        try {
            SharedPreferences sp = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE);
            String s = sp.getString(KEY_PENDING, null);
            if (s == null || s.isEmpty()) return null;
            sp.edit().remove(KEY_PENDING).apply();
            return s;
        } catch (Throwable t) {
            return null;
        }
    }
}
