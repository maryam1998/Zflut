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
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.util.HashSet;
import java.util.Set;
import java.util.concurrent.TimeUnit;

import okhttp3.OkHttpClient;
import okhttp3.Request;
import okhttp3.Response;

/**
 * 📥 مدیرِ مرکزیِ دانلودِ مدل‌ها. موتورها فقط {@link #request} را وقتی واقعاً مدل لازم است صدا می‌زنند.
 * اگر فایل‌ها روی گوشی باشند و نسخه عوض نشده باشد، کاری نمی‌کند. قطعِ اینترنت یا بسته شدنِ اپ:
 * فایلِ .part می‌ماند و دفعه‌ی بعد با Range ادامه پیدا می‌کند. فقط از پردازه‌ی اصلیِ اپ صدا زده شود.
 */
final class ModelDownloadManager {
    private static final String TAG = "ModelDownload";
    private static final String VERSION_FILE = ".version";

    private static final Object WAKE = new Object();
    private static final Set<String> RUNNING = new HashSet<>();
    private static boolean watching = false;
    private static final OkHttpClient HTTP = new OkHttpClient.Builder()
            .connectTimeout(15, TimeUnit.SECONDS)
            .readTimeout(30, TimeUnit.SECONDS)
            .build();

    /** پیشرفت و توقف. checkCancelled برای توقف IOException پرتاب می‌کند. */
    interface Transfer {
        void checkCancelled() throws IOException;
        void onBytes(long done, long total);
        /** کمتر از این = فایلِ خراب (۰ = بررسی نمی‌شود) */
        default long minBytes() { return 0; }
        /** بررسیِ فایلِ کامل‌شده قبل از نهایی شدن؛ خطا = فایل دور ریخته می‌شود و لینکِ بعدی امتحان می‌شود */
        default void verify(File part) throws IOException {}
    }

    private static final Transfer SILENT = new Transfer() {
        @Override public void checkCancelled() {}
        @Override public void onBytes(long done, long total) {}
    };

    private ModelDownloadManager() {}

    /** فایل‌ها قابلِ استفاده‌اند (حتی اگر نسخه‌ی قبلی باشند). */
    static boolean isInstalled(File dir, ModelCatalog.Entry e) {
        for (int i = 0; i < e.files.length; i++) {
            if (new File(dir, e.files[i]).length() < e.minBytes[i]) return false;
        }
        return true;
    }

    /** نصب‌شده و هم‌نسخه با کاتالوگ. نصب‌های قبلی (بدونِ فایلِ نسخه) دوباره دانلود نمی‌شوند. */
    private static boolean isCurrent(File dir, ModelCatalog.Entry e) {
        if (!isInstalled(dir, e)) return false;
        File v = new File(dir, VERSION_FILE);
        if (!v.exists()) return true;
        try (InputStream in = new FileInputStream(v)) {
            byte[] b = new byte[64];
            int n = in.read(b);
            return n > 0 && e.version.equals(new String(b, 0, n, StandardCharsets.UTF_8));
        } catch (IOException ex) {
            return true;
        }
    }

    /** «این مدل را لازم دارم». فوراً برمی‌گردد؛ درخواستِ تکراری دانلودِ دوم نمی‌سازد. */
    static synchronized void request(Context context, ModelCatalog.Entry e, File dir) {
        if (RUNNING.contains(e.id) || isCurrent(dir, e)) return;
        final Context app = context.getApplicationContext();
        watchNetwork(app);
        RUNNING.add(e.id);
        Thread t = new Thread(() -> {
            try {
                loop(e, dir);
            } finally {
                synchronized (ModelDownloadManager.class) { RUNNING.remove(e.id); }
            }
        }, "model-" + e.id);
        t.setDaemon(true);
        t.setPriority(Thread.MIN_PRIORITY);
        t.start();
    }

    private static void watchNetwork(Context app) {
        if (watching) return;
        try {
            ConnectivityManager cm = (ConnectivityManager) app.getSystemService(Context.CONNECTIVITY_SERVICE);
            cm.registerDefaultNetworkCallback(new ConnectivityManager.NetworkCallback() {
                @Override public void onAvailable(Network network) {
                    synchronized (WAKE) { WAKE.notifyAll(); } // اینترنت وصل شد → همین حالا ادامه بده
                }
            });
            watching = true;
        } catch (Throwable ex) {
            Log.w(TAG, "network callback", ex);
        }
    }

    private static void loop(ModelCatalog.Entry e, File dir) {
        long delay = 15_000;
        while (!isCurrent(dir, e)) {
            try {
                install(e, dir);
            } catch (Throwable ex) {
                Log.w(TAG, e.id + " paused: " + ex);
                synchronized (WAKE) {
                    try { WAKE.wait(delay); } catch (InterruptedException ie) { return; }
                }
                delay = Math.min(delay * 2, 10 * 60_000);
            }
        }
        Log.i(TAG, e.id + " ready");
    }

    private static void install(ModelCatalog.Entry e, File dir) throws IOException {
        if (!dir.isDirectory() && !dir.mkdirs()) throw new IOException("mkdir failed");
        File archive = new File(dir, e.archiveName);
        if (!archive.exists()) {
            if (dir.getUsableSpace() < e.minFreeBytes) throw new IOException("not enough space");
            fetchFile(e.urls, archive, SILENT);
        }
        try {
            if (!e.sha256.isEmpty() && !e.sha256.equalsIgnoreCase(sha256(archive))) {
                throw new IOException("SHA-256 mismatch");
            }
            extract(e, archive, dir);
            try (OutputStream out = new FileOutputStream(new File(dir, VERSION_FILE))) {
                out.write(e.version.getBytes(StandardCharsets.UTF_8));
            }
        } finally {
            // موفق یا خراب: آرشیو دیگر لازم نیست (خراب بود → دفعه‌ی بعد از نو)
            if (!archive.delete()) Log.w(TAG, "cannot delete archive");
        }
    }

    /**
     * یک فایل را از اولین لینکِ سالم می‌گیرد؛ دانلودِ نیمه‌کاره (.part) ادامه پیدا می‌کند.
     * فایلِ نهایی فقط بعد از کامل شدن ساخته می‌شود.
     */
    static void fetchFile(String[] urls, File target, Transfer t) throws IOException {
        IOException last = new IOException("no url");
        for (String url : urls) {
            t.checkCancelled();
            try {
                fetchOne(url, target, t);
                return;
            } catch (IOException ex) {
                t.checkCancelled();
                Log.w(TAG, target.getName() + " failed: " + ex);
                last = ex;
            }
        }
        throw last;
    }

    /** متنِ کوچک (فهرستِ فایل‌ها)؛ null = در دسترس نیست */
    static String fetchText(String url) {
        try (Response r = HTTP.newCall(new Request.Builder().url(Mirrors.apply(url)).build()).execute()) {
            return r.isSuccessful() && r.body() != null ? r.body().string() : null;
        } catch (IOException ex) {
            return null;
        }
    }

    private static void fetchOne(String url, File target, Transfer t) throws IOException {
        File part = new File(target.getParentFile(), target.getName() + ".part");
        long existing = part.isFile() ? part.length() : 0;
        Request.Builder rb = new Request.Builder().url(Mirrors.apply(url));
        if (existing > 0) rb.header("Range", "bytes=" + existing + "-");
        try (Response r = HTTP.newCall(rb.build()).execute()) {
            if (r.code() == 416 && existing > 0) {
                // بخشِ قبلی با فایلِ سرور نمی‌خواند؛ از اول
                if (!part.delete()) throw new IOException("cannot delete part");
                fetchOne(url, target, t);
                return;
            }
            if (!r.isSuccessful() || r.body() == null) {
                throw new IOException("HTTP " + r.code() + " for " + target.getName());
            }
            // صفحه‌ی خطا (HTML) به‌جای فایل → ردش کن
            String type = r.header("Content-Type");
            if (type != null && type.toLowerCase(java.util.Locale.ROOT).startsWith("text/html")) {
                part.delete();
                throw new IOException("server returned HTML instead of " + target.getName());
            }
            boolean resumed = r.code() == 206 && existing > 0;
            long base = resumed ? existing : 0;
            long length = r.body().contentLength();
            long total = length > 0 ? base + length : -1;
            long done = base;
            long lastEmit = 0;
            try (InputStream in = r.body().byteStream();
                 OutputStream out = new FileOutputStream(part, resumed)) {
                byte[] buf = new byte[64 * 1024];
                int n;
                while ((n = in.read(buf)) > 0) {
                    t.checkCancelled();
                    out.write(buf, 0, n);
                    done += n;
                    long now = System.currentTimeMillis();
                    if (now - lastEmit > 300) { lastEmit = now; t.onBytes(done, total); }
                }
            }
            t.onBytes(done, total);
            if (total > 0 && part.length() != total) throw new IOException("incomplete download");
            if (part.length() < t.minBytes()) {
                part.delete();
                throw new IOException("model file too small");
            }
            try {
                t.verify(part);
            } catch (IOException ex) {
                part.delete();
                throw ex;
            }
        }
        if (target.exists()) target.delete();
        if (!part.renameTo(target)) throw new IOException("rename failed: " + target.getName());
    }

    private static void extract(ModelCatalog.Entry e, File archive, File dir) throws IOException {
        Set<String> wanted = new HashSet<>();
        for (String f : e.files) wanted.add(f);
        try (TarArchiveInputStream tar = new TarArchiveInputStream(new BZip2CompressorInputStream(
                new BufferedInputStream(new FileInputStream(archive))))) {
            TarArchiveEntry entry;
            byte[] buf = new byte[64 * 1024];
            while ((entry = tar.getNextTarEntry()) != null) {
                String name = new File(entry.getName()).getName();
                if (!entry.isFile() || !wanted.contains(name)) continue;
                File tmp = new File(dir, name + ".tmp");
                try (OutputStream out = new FileOutputStream(tmp)) {
                    int n;
                    while ((n = tar.read(buf)) > 0) out.write(buf, 0, n);
                }
                // جابه‌جاییِ اتمی: پردازه‌ی :tts هیچ‌وقت فایلِ نصفه نمی‌بیند
                if (tmp.length() != entry.getSize() || !tmp.renameTo(new File(dir, name))) {
                    throw new IOException("extract failed: " + name);
                }
                wanted.remove(name);
            }
        }
        if (!wanted.isEmpty()) throw new IOException("model files missing in archive: " + wanted);
    }

    static String sha256(File f) throws IOException {
        try (InputStream in = new FileInputStream(f)) {
            MessageDigest d = MessageDigest.getInstance("SHA-256");
            byte[] buf = new byte[64 * 1024];
            int n;
            while ((n = in.read(buf)) > 0) d.update(buf, 0, n);
            StringBuilder s = new StringBuilder();
            for (byte b : d.digest()) s.append(String.format(java.util.Locale.ROOT, "%02x", b & 0xff));
            return s.toString();
        } catch (NoSuchAlgorithmException ex) {
            throw new IOException(ex);
        }
    }
}
