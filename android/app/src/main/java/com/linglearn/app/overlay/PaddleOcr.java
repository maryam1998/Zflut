package com.linglearn.app.overlay;

import android.app.Notification;
import android.app.NotificationManager;
import android.content.Context;
import android.graphics.Bitmap;
import android.graphics.Rect;
import android.os.Handler;
import android.os.Looper;
import android.util.Log;
import android.widget.Toast;

import com.google.mlkit.vision.common.InputImage;
import com.google.mlkit.vision.text.TextRecognizer;
import com.linglearn.app.BuildConfig;
import com.linglearn.app.overlay.ocr.ModelStore;
import com.linglearn.app.overlay.ocr.OcrCore;

import java.io.File;
import java.io.IOException;
import java.util.ArrayList;
import java.util.Collections;
import java.util.HashSet;
import java.util.List;
import java.util.Set;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

/**
 * مسیریابِ OCR: زبان‌های فارسی/عربی/کردی/چینی/ژاپنی/کره‌ای → PaddleOCR؛ بقیه → همان ML Kit.
 * مدل هر گروه فقط در اولین نیاز دانلود می‌شود؛ بعد از آن کاملاً آفلاین.
 */
final class PaddleOcr {

    interface Callback { void done(Text text); }

    private static final String TAG = "PaddleOcr";
    private static final int NOTIF_ID = 4731;
    private static final Set<ModelStore.Group> downloading = Collections.synchronizedSet(new HashSet<>());
    private static volatile long lastFail;

    private final Context ctx;
    private final ModelStore store;
    private final Handler main = new Handler(Looper.getMainLooper());
    private final ExecutorService exec = Executors.newSingleThreadExecutor();
    private OcrCore core;                      // فقط یک گروه در حافظه (RAM)
    private ModelStore.Group coreGroup;

    PaddleOcr(Context c) {
        ctx = c.getApplicationContext();
        store = new ModelStore(new File(ctx.getFilesDir(), "ocr-models"), BuildConfig.OCR_MODEL_BASE);
        // 📥 دانلود از مسیرِ مرکزی (همان .part و همان بررسیِ SHA-256)
        store.setFetcher((urls, target, sha, progress) ->
                ModelDownloadManager.fetchFile(urls, target, new ModelDownloadManager.Transfer() {
                    @Override public void checkCancelled() {}
                    @Override public void onBytes(long done, long total) {
                        if (total > 0) progress.on((int) Math.min(99, done * 100 / total));
                    }
                    @Override public void verify(File part) throws IOException {
                        if (!sha.equalsIgnoreCase(ModelDownloadManager.sha256(part))) {
                            throw new IOException("SHA-256 mismatch: " + target.getName());
                        }
                    }
                }));
    }

    /** مدلِ این زبان همین حالا در حالِ دانلود است. */
    static boolean pending(String lang) {
        ModelStore.Group g = ModelStore.Group.of(lang);
        return g != null && downloading.contains(g);
    }

    /** ناحیه‌ی [minY, maxY] حولِ ذره‌بین خوانده می‌شود. callback روی رشته‌ی اصلی؛ null = خطا. */
    void read(Bitmap bmp, String src, TextRecognizer mlkit, float x, float y, int minY, int maxY, Callback cb) {
        final ModelStore.Group g = ModelStore.Group.of(src);
        if (g != null && !store.ready(g)) download(g);
        if (g == null || !store.ready(g)) { mlKit(bmp, src, mlkit, x, y, minY, maxY, g == null, null, cb); return; }
        submit(() -> {
            Text t = null;
            try { t = run(g, bmp, src, minY, maxY); }
            catch (Throwable e) { Log.e(TAG, "paddle", e); }
            final Text r = t;
            if (r != null && near(r, x, y) != null) main.post(() -> cb.done(r));
            else main.post(() -> mlKit(bmp, src, mlkit, x, y, minY, maxY, true, g, cb));   // شاید متن به خطِ دیگری است
        });
    }

    private void mlKit(Bitmap bmp, String src, TextRecognizer mlkit, float x, float y, int minY, int maxY,
                       boolean auto, ModelStore.Group tried, Callback cb) {
        mlkit.process(InputImage.fromBitmap(bmp, 0))
                .addOnSuccessListener(found -> {
                    Text own = Text.from(found);
                    Text.TextBlock b = near(own, x, y);
                    String lang = b == null ? null : b.getRecognizedLanguage();
                    if (!auto || lang != null && !lang.isEmpty() && !"und".equals(lang)) { cb.done(own); return; }
                    // تشخیصِ خودکار: ML Kit مطمئن نیست → مدل‌های نصب‌شده امتحان می‌شوند (بدونِ دانلودِ جدید)
                    submit(() -> {
                        Text best = own;
                        for (ModelStore.Group g : ModelStore.Group.values()) {
                            if (g == tried || !store.ready(g)) continue;
                            try {
                                Text t = run(g, bmp, src, minY, maxY);
                                Text.TextBlock n = near(t, x, y);
                                if (n != null && matches(g, n.getText())) { best = t; break; }
                            } catch (Throwable e) { Log.e(TAG, "auto", e); }
                        }
                        final Text r = best;
                        main.post(() -> cb.done(r));
                    });
                })
                .addOnFailureListener(e -> cb.done(null));
    }

    private void submit(Runnable r) {
        try { exec.execute(r); } catch (Exception ignored) { /* سرویس در حال بسته شدن */ }
    }

    private Text run(ModelStore.Group g, Bitmap bmp, String src, int minY, int maxY) throws Exception {
        if (coreGroup != g) {
            closeCore();
            core = new OcrCore(store.file(g.files[0]), store.file(g.files[1]), store.file(g.files[2]));
            coreGroup = g;
        }
        int w = bmp.getWidth(), y0 = Math.max(0, minY), h = Math.min(bmp.getHeight(), maxY) - y0;
        Text out = new Text();
        if (h < 8) return out;
        int[] px = new int[w * h];
        bmp.getPixels(px, 0, w, 0, y0, w, h);

        List<Text.Line> block = new ArrayList<>();
        Rect box = null;
        for (OcrCore.Line l : core.read(px, w, h)) {
            Rect lr = rect(l.box, y0);
            List<Text.Element> els = new ArrayList<>();
            for (OcrCore.Word wd : l.words) els.add(new Text.Element(rect(wd.box, y0), wd.text));
            // پاراگراف: خط‌های پشتِ‌سرِهم با فاصله‌ی کم و هم‌پوشانیِ افقی
            if (box != null && (lr.top - box.bottom > lr.height() * 0.8f || lr.right < box.left || lr.left > box.right)) {
                add(out, box, block, g, src);
                block = new ArrayList<>();
                box = null;
            }
            block.add(new Text.Line(lr, l.text(), els));
            if (box == null) box = new Rect(lr); else box.union(lr);
        }
        if (box != null) add(out, box, block, g, src);
        return out;
    }

    private static void add(Text out, Rect box, List<Text.Line> lines, ModelStore.Group g, String src) {
        StringBuilder s = new StringBuilder();
        for (Text.Line l : lines) { if (s.length() > 0) s.append('\n'); s.append(l.getText()); }
        out.getTextBlocks().add(new Text.TextBlock(box, s.toString(), language(s.toString(), g, src), lines));
    }

    private static String language(String t, ModelStore.Group g, String src) {
        if (t.matches("(?s).*[\\u0695\\u06B5\\u06CE\\u06C6].*")) return "ckb";       // ڕ ڵ ێ ۆ
        String d = LangDetect.detect(t);
        if (d != null) return d;
        if (g == ModelStore.Group.of(src)) return src;
        return g == ModelStore.Group.ARABIC ? "fa" : g == ModelStore.Group.KOREAN ? "ko" : "zh";
    }

    /** آیا خطِ متن واقعاً همان خطِ نوشتاریِ این مدل است؟ */
    private static boolean matches(ModelStore.Group g, String t) {
        int hit = 0, letters = 0;
        for (int i = 0; i < t.length(); i++) {
            char c = t.charAt(i);
            if (!Character.isLetter(c)) continue;
            letters++;
            if (g == ModelStore.Group.ARABIC ? c >= 0x0600 && c <= 0x06FF
                    : g == ModelStore.Group.KOREAN ? c >= 0xAC00 && c <= 0xD7AF
                    : c >= 0x3040 && c <= 0x30FF || c >= 0x4E00 && c <= 0x9FFF) hit++;
        }
        return letters > 0 && hit * 2 >= letters;
    }

    private Text.TextBlock near(Text t, float x, float y) {
        float max = 40 * ctx.getResources().getDisplayMetrics().density;
        Text.TextBlock best = null;
        double bd = max;
        for (Text.TextBlock b : t.getTextBlocks()) {
            Rect r = b.getBoundingBox();
            if (r == null) continue;
            double d = Math.hypot(Math.max(0, Math.max(r.left - x, x - r.right)), Math.max(0, Math.max(r.top - y, y - r.bottom)));
            if (d <= bd) { bd = d; best = b; }
        }
        return best;
    }

    private static Rect rect(int[] b, int dy) { return new Rect(b[0], b[1] + dy, b[2], b[3] + dy); }

    private void download(ModelStore.Group g) {
        if (System.currentTimeMillis() - lastFail < 30_000 || !downloading.add(g)) return;
        toast(msg("مدلِ خواندنِ متن (حدود " + g.approxMb + " مگابایت) دانلود می‌شود؛ فقط همین یک بار",
                "Downloading the text-reading model (about " + g.approxMb + " MB), one time only"));
        new Thread(() -> {
            try {
                final int[] shown = {-5};
                store.download(g, p -> { if (p >= shown[0] + 5) notice(msg("دانلودِ مدلِ OCR", "Downloading OCR model"), shown[0] = p); });
                notice(msg("مدلِ OCR آماده شد", "OCR model is ready"), -1);
                toast(msg("مدل آماده شد؛ دوباره ذره‌بین را رها کنید", "Model ready — release the magnifier again"));
            } catch (Throwable e) {
                Log.e(TAG, "download", e);
                lastFail = System.currentTimeMillis();
                String why = msg("دانلودِ مدلِ OCR ناموفق بود؛ اینترنت و فضای خالی را بررسی کنید (ادامه از همان‌جا)",
                        "OCR model download failed — check internet and free space (it will resume)");
                notice(why, -1);
                toast(why);
            } finally {
                downloading.remove(g);
            }
        }, "ocr-download").start();
    }

    private void notice(String title, int percent) {
        try {
            Notification.Builder b = new Notification.Builder(ctx, "magnifier_channel")
                    .setSmallIcon(android.R.drawable.stat_sys_download).setContentTitle(title).setOnlyAlertOnce(true);
            if (percent >= 0) b.setProgress(100, percent, false).setContentText(percent + "%");
            else b.setSmallIcon(android.R.drawable.stat_sys_download_done).setStyle(new Notification.BigTextStyle().bigText(title));
            ((NotificationManager) ctx.getSystemService(Context.NOTIFICATION_SERVICE)).notify(NOTIF_ID, b.build());
        } catch (Exception ignored) { }
    }

    private String msg(String fa, String en) { return NativeI18n.tr(NativeI18n.lang(ctx), fa, en); }

    private void toast(String s) { main.post(() -> Toast.makeText(ctx, s, Toast.LENGTH_LONG).show()); }

    private void closeCore() {
        if (core != null) core.close();
        core = null;
        coreGroup = null;
    }

    void close() {
        submit(this::closeCore);
        exec.shutdown();
    }
}
