package com.linglearn.app.overlay;

import android.content.Context;
import android.net.ConnectivityManager;
import android.net.Network;
import android.util.Log;

import org.apache.commons.compress.archivers.tar.TarArchiveEntry;
import org.apache.commons.compress.archivers.tar.TarArchiveInputStream;
import org.apache.commons.compress.compressors.bzip2.BZip2CompressorInputStream;

import java.io.BufferedInputStream;
import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.util.concurrent.TimeUnit;

import okhttp3.OkHttpClient;
import okhttp3.Request;
import okhttp3.Response;

/**
 * 📥 دانلودِ بی‌صدای مدلِ Phoneme برای Lip Sync (وای‌فای و داده‌ی موبایل).
 * قطع شدنِ اینترنت یا بسته شدنِ اپ: فایلِ .part می‌ماند و دانلود با Range از همان‌جا ادامه پیدا می‌کند.
 *
 * مدل: ZIPA small (چندزبانه، خروجیِ IPA) — مجوز CC BY 4.0 — https://github.com/lingjzhu/zipa
 */
public final class LipSyncModel {
    private static final String TAG = "LipSyncModel";

    /** 🔗 لینکِ دانلود. برای انتشارِ تجاری بهتر است همین فایل را روی سرورِ خودت هم بگذاری و اینجا عوض کنی. */
    public static final String MODEL_URL =
            "https://github.com/k2-fsa/sherpa-onnx/releases/download/asr-models/"
                    + "sherpa-onnx-zipa-small-crctc-multi-lang-int8-2026-02-12.tar.bz2";

    private static final long MIN_MODEL_BYTES = 50L * 1024 * 1024;
    private static final long MIN_FREE_BYTES = 250L * 1024 * 1024;

    private static final Object WAKE = new Object();
    private static boolean started = false;

    private LipSyncModel() {}

    static File dir(Context c) { return new File(c.getFilesDir(), "lipsync"); }
    static File model(Context c) { return new File(dir(c), "model.int8.onnx"); }
    static File tokens(Context c) { return new File(dir(c), "tokens.txt"); }

    static boolean isReady(Context c) {
        return model(c).length() > MIN_MODEL_BYTES && tokens(c).length() > 0;
    }

    /** با هر بار باز شدنِ اپ صدا زده می‌شود؛ اگر مدل هست کاری نمی‌کند. */
    public static synchronized void ensure(Context context) {
        if (started) return;
        final Context app = context.getApplicationContext();
        if (isReady(app)) return;
        started = true;
        try {
            ConnectivityManager cm = (ConnectivityManager) app.getSystemService(Context.CONNECTIVITY_SERVICE);
            cm.registerDefaultNetworkCallback(new ConnectivityManager.NetworkCallback() {
                @Override public void onAvailable(Network network) {
                    synchronized (WAKE) { WAKE.notifyAll(); } // اینترنت وصل شد → همین حالا ادامه بده
                }
            });
        } catch (Throwable e) {
            Log.w(TAG, "network callback", e);
        }
        Thread t = new Thread(() -> loop(app), "lipsync-download");
        t.setDaemon(true);
        t.setPriority(Thread.MIN_PRIORITY);
        t.start();
    }

    private static void loop(Context app) {
        long delay = 15_000;
        try { Thread.sleep(8_000); } catch (InterruptedException e) { return; }
        while (!isReady(app)) {
            try {
                fetch(app);
                delay = 15_000;
            } catch (Throwable e) {
                Log.w(TAG, "download paused: " + e);
                synchronized (WAKE) {
                    try { WAKE.wait(delay); } catch (InterruptedException ie) { return; }
                }
                delay = Math.min(delay * 2, 10 * 60_000);
            }
        }
        Log.i(TAG, "model ready");
    }

    private static void fetch(Context app) throws IOException {
        File d = dir(app);
        if (!d.isDirectory() && !d.mkdirs()) throw new IOException("mkdir failed");
        File archive = new File(d, "model.tar.bz2");
        if (!archive.exists()) {
            if (d.getUsableSpace() < MIN_FREE_BYTES) throw new IOException("not enough space");
            download(new File(d, "model.tar.bz2.part"), archive);
        }
        try {
            extract(archive, d);
        } finally {
            // موفق یا خراب: آرشیو دیگر لازم نیست (خراب بود → دفعه‌ی بعد از نو)
            if (!archive.delete()) Log.w(TAG, "cannot delete archive");
        }
    }

    private static void download(File part, File target) throws IOException {
        OkHttpClient client = new OkHttpClient.Builder()
                .connectTimeout(30, TimeUnit.SECONDS)
                .readTimeout(60, TimeUnit.SECONDS)
                .build();
        long have = part.length();
        Request.Builder rb = new Request.Builder().url(MODEL_URL);
        if (have > 0) rb.header("Range", "bytes=" + have + "-");
        try (Response r = client.newCall(rb.build()).execute()) {
            if (r.code() == 416 && have > 0) {
                // .part کامل است یا با فایلِ سرور نمی‌خواند؛ استخراج درستی‌اش را معلوم می‌کند
                if (!part.renameTo(target)) throw new IOException("rename failed");
                return;
            }
            if (!r.isSuccessful() || r.body() == null) throw new IOException("HTTP " + r.code());
            boolean resumed = r.code() == 206 && have > 0;
            long length = r.body().contentLength();
            long total = length < 0 ? -1 : length + (resumed ? have : 0);
            try (InputStream in = r.body().byteStream();
                 OutputStream out = new FileOutputStream(part, resumed)) {
                byte[] buf = new byte[64 * 1024];
                int n;
                while ((n = in.read(buf)) > 0) out.write(buf, 0, n);
            }
            if (total > 0 && part.length() < total) throw new IOException("incomplete");
        }
        if (!part.renameTo(target)) throw new IOException("rename failed");
    }

    private static void extract(File archive, File d) throws IOException {
        try (TarArchiveInputStream tar = new TarArchiveInputStream(new BZip2CompressorInputStream(
                new BufferedInputStream(new FileInputStream(archive))))) {
            TarArchiveEntry e;
            byte[] buf = new byte[64 * 1024];
            while ((e = tar.getNextTarEntry()) != null) {
                String name = new File(e.getName()).getName();
                if (!e.isFile() || !(name.equals("model.int8.onnx") || name.equals("tokens.txt"))) continue;
                File tmp = new File(d, name + ".tmp");
                try (OutputStream out = new FileOutputStream(tmp)) {
                    int n;
                    while ((n = tar.read(buf)) > 0) out.write(buf, 0, n);
                }
                // جابه‌جاییِ اتمی: پروسه‌ی :tts هیچ‌وقت فایلِ نصفه نمی‌بیند
                if (tmp.length() != e.getSize() || !tmp.renameTo(new File(d, name))) {
                    throw new IOException("extract failed: " + name);
                }
            }
        }
        if (!new File(d, "model.int8.onnx").exists() || !new File(d, "tokens.txt").exists()) {
            throw new IOException("model files missing in archive");
        }
    }
}
