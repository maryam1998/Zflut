package com.linglearn.app;

import android.app.ActivityManager;
import android.app.ApplicationExitInfo;
import android.content.ContentValues;
import android.content.Context;
import android.content.SharedPreferences;
import android.net.Uri;
import android.os.Build;
import android.os.Environment;
import android.os.Handler;
import android.os.Looper;
import android.os.SystemClock;
import android.provider.MediaStore;
import android.widget.Toast;

import java.io.BufferedReader;
import java.io.ByteArrayOutputStream;
import java.io.File;
import java.io.FileInputStream;
import java.io.FileReader;
import java.io.InputStream;
import java.io.InputStreamReader;
import java.io.OutputStream;
import java.text.SimpleDateFormat;
import java.util.ArrayDeque;
import java.util.Date;
import java.util.List;
import java.util.Locale;
import java.util.Map;

/**
 * 🩺 لاگِ موقتِ هنگ (ANR). گزارش در Downloads/AllLingOne-hang-*.txt ذخیره می‌شود:
 *  ۱) وسطِ هنگ: نگهبان وقتی تردِ اصلی ۴ ثانیه جواب ندهد.
 *  ۲) اجرای بعدی: ردِّ رسمیِ ANR از خودِ اندروید (اندروید ۱۱ به بالا).
 */
final class HangLog {
    private static final String CRUMBS = "hang_crumbs.txt";
    private static final String PREV = "hang_crumbs_prev.txt";
    private static boolean started;

    static synchronized void start(Context context) {
        if (started) return;
        started = true;
        final Context ctx = context.getApplicationContext();
        try {
            // ردّپاهای اجرای قبلی کنار گذاشته می‌شوند (پیش از شروعِ دارت)
            File cur = new File(ctx.getFilesDir(), CRUMBS);
            File prev = new File(ctx.getFilesDir(), PREV);
            prev.delete();
            cur.renameTo(prev);
        } catch (Throwable ignored) {
        }
        Thread t = new Thread(() -> {
            reportLastAnr(ctx);
            watch(ctx);
        }, "hang-watchdog");
        t.setDaemon(true);
        t.start();
    }

    private static void watch(Context ctx) {
        final Handler main = new Handler(Looper.getMainLooper());
        final long[] pong = {0};
        final Runnable ping = () -> pong[0] = SystemClock.uptimeMillis();
        int saved = 0;
        while (saved < 3) {
            try {
                long sent = SystemClock.uptimeMillis();
                main.post(ping);
                Thread.sleep(4000);
                if (pong[0] >= sent) continue;
                String cpu1 = mainCpu();
                StringBuilder sb = header("WATCHDOG: main thread blocked > 4s");
                sb.append("main cpu ticks (utime+stime): ").append(cpu1);
                Thread.sleep(1000);
                sb.append(" -> after 1s: ").append(mainCpu())
                        .append("   (increasing = busy loop, same = waiting/deadlock)\n");
                sb.append("\n== BREADCRUMBS (this run) ==\n").append(tail(ctx, CRUMBS, 400));
                sb.append("\n== JAVA THREADS ==\n");
                Thread mt = Looper.getMainLooper().getThread();
                stack(sb, mt, mt.getStackTrace());
                for (Map.Entry<Thread, StackTraceElement[]> e : Thread.getAllStackTraces().entrySet()) {
                    if (e.getKey() != mt) stack(sb, e.getKey(), e.getValue());
                }
                sb.append("\n== LOGCAT ==\n").append(logcat());
                save(ctx, "watchdog", sb.toString());
                saved++;
                while (pong[0] < sent) Thread.sleep(1000); // تا پایانِ همین هنگ دوباره ننویس
            } catch (InterruptedException e) {
                return;
            } catch (Throwable ignored) {
            }
        }
    }

    private static void reportLastAnr(Context ctx) {
        if (Build.VERSION.SDK_INT < 30) return;
        try {
            ActivityManager am = (ActivityManager) ctx.getSystemService(Context.ACTIVITY_SERVICE);
            SharedPreferences p = ctx.getSharedPreferences("hang_log", Context.MODE_PRIVATE);
            long seen = p.getLong("seen", 0);
            List<ApplicationExitInfo> list = am.getHistoricalProcessExitReasons(null, 0, 8);
            for (ApplicationExitInfo info : list) { // جدیدترین اول
                int r = info.getReason();
                if (info.getTimestamp() <= seen) break;
                if (r != ApplicationExitInfo.REASON_ANR && r != ApplicationExitInfo.REASON_CRASH_NATIVE
                        && r != ApplicationExitInfo.REASON_LOW_MEMORY) continue;
                StringBuilder sb = header("EXIT reason=" + r + " at " + new Date(info.getTimestamp()));
                sb.append(info.getDescription()).append("\npss=").append(info.getPss())
                        .append("KB rss=").append(info.getRss()).append("KB\n");
                sb.append("\n== BREADCRUMBS (that run) ==\n").append(tail(ctx, PREV, 400));
                sb.append("\n== ANDROID TRACE ==\n");
                if (r == ApplicationExitInfo.REASON_ANR) {
                    try (InputStream in = info.getTraceInputStream()) {
                        if (in != null) {
                            ByteArrayOutputStream out = new ByteArrayOutputStream();
                            byte[] buf = new byte[8192];
                            int n;
                            while ((n = in.read(buf)) > 0 && out.size() < 1_500_000) out.write(buf, 0, n);
                            sb.append(out.toString("UTF-8"));
                        }
                    }
                }
                sb.append("\n== LOGCAT ==\n").append(logcat());
                save(ctx, "anr", sb.toString());
                p.edit().putLong("seen", info.getTimestamp()).apply();
                break;
            }
        } catch (Throwable ignored) {
        }
    }

    private static StringBuilder header(String title) {
        return new StringBuilder(title).append('\n')
                .append(Build.MANUFACTURER).append(' ').append(Build.MODEL)
                .append("  Android ").append(Build.VERSION.RELEASE)
                .append("  ").append(new Date()).append('\n');
    }

    private static void stack(StringBuilder sb, Thread t, StackTraceElement[] st) {
        sb.append('"').append(t.getName()).append("\" ").append(t.getState()).append('\n');
        for (StackTraceElement e : st) sb.append("    at ").append(e).append('\n');
    }

    private static String mainCpu() {
        int pid = android.os.Process.myPid();
        try (BufferedReader r = new BufferedReader(new FileReader("/proc/self/task/" + pid + "/stat"))) {
            String s = r.readLine();
            String[] f = s.substring(s.lastIndexOf(')') + 2).split(" ");
            return String.valueOf(Long.parseLong(f[11]) + Long.parseLong(f[12]));
        } catch (Throwable e) {
            return "?";
        }
    }

    private static String tail(Context ctx, String name, int max) {
        File f = new File(ctx.getFilesDir(), name);
        if (!f.exists()) return "(empty)\n";
        ArrayDeque<String> q = new ArrayDeque<>();
        try (BufferedReader r = new BufferedReader(new InputStreamReader(new FileInputStream(f), "UTF-8"))) {
            String line;
            while ((line = r.readLine()) != null) {
                q.add(line);
                if (q.size() > max) q.poll();
            }
        } catch (Throwable ignored) {
        }
        StringBuilder sb = new StringBuilder();
        for (String s : q) sb.append(s).append('\n');
        return sb.toString();
    }

    /** فقط لاگِ خودِ همین برنامه؛ خط‌های دارای توکن/کلید حذف می‌شوند. */
    private static String logcat() {
        StringBuilder sb = new StringBuilder();
        try {
            Process p = Runtime.getRuntime().exec(new String[]{"logcat", "-d", "-t", "600", "-v", "time"});
            try (BufferedReader r = new BufferedReader(new InputStreamReader(p.getInputStream(), "UTF-8"))) {
                String line;
                while ((line = r.readLine()) != null) {
                    String l = line.toLowerCase(Locale.ROOT);
                    if (l.contains("token") || l.contains("bearer") || l.contains("apikey")
                            || l.contains("authorization") || l.contains("password")) continue;
                    sb.append(line).append('\n');
                }
            }
        } catch (Throwable e) {
            sb.append("logcat failed: ").append(e).append('\n');
        }
        return sb.toString();
    }

    private static void save(Context ctx, String kind, String text) {
        // فقط مدیر گزارش و پیام را می‌بیند (نشانه را دارت می‌سازد)
        if (!new File(ctx.getFilesDir(), "hang_admin").exists()) return;
        String name = "AllLingOne-hang-" + kind + "-"
                + new SimpleDateFormat("MMdd-HHmmss", Locale.US).format(new Date()) + ".txt";
        try {
            ContentValues v = new ContentValues();
            v.put(MediaStore.MediaColumns.DISPLAY_NAME, name);
            v.put(MediaStore.MediaColumns.MIME_TYPE, "text/plain");
            v.put(MediaStore.MediaColumns.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS);
            Uri uri = ctx.getContentResolver().insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, v);
            if (uri == null) return;
            try (OutputStream out = ctx.getContentResolver().openOutputStream(uri)) {
                out.write(text.getBytes("UTF-8"));
            }
            // اگر تردِ اصلی قفل باشد، این پیام بعد از آزاد شدنش دیده می‌شود
            new Handler(Looper.getMainLooper()).post(() ->
                    Toast.makeText(ctx, "لاگ در Downloads ذخیره شد: " + name, Toast.LENGTH_LONG).show());
        } catch (Throwable ignored) {
        }
    }
}
