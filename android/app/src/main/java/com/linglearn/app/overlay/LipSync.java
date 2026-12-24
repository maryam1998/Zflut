package com.linglearn.app.overlay;

import android.app.ActivityManager;
import android.content.Context;
import android.os.Process;
import android.util.Log;

import com.k2fsa.sherpa.onnx.FeatureConfig;
import com.k2fsa.sherpa.onnx.OfflineModelConfig;
import com.k2fsa.sherpa.onnx.OfflineRecognizer;
import com.k2fsa.sherpa.onnx.OfflineRecognizerConfig;
import com.k2fsa.sherpa.onnx.OfflineRecognizerResult;
import com.k2fsa.sherpa.onnx.OfflineStream;
import com.k2fsa.sherpa.onnx.OfflineZipformerCtcModelConfig;

import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

/**
 * 👄 Phoneme → Viseme: صدای ساخته‌شده‌ی TTS (قبل از رسیدن به بلندگو) تحلیل می‌شود و برای هر
 * لحظه‌ی پخش شکلِ دهان را می‌دهد. اگر مدل هنوز دانلود نشده یا گوشی ضعیف است، 0 برمی‌گرداند
 * و همان حرکتِ قبلی (بر اساسِ بلندیِ صدا) استفاده می‌شود. پخشِ صدا فقط در شروعِ جمله، حداکثر ۳۵۰ms
 * منتظرِ تحلیلِ قطعه‌ی اول می‌ماند (آن هم وقتی مدل از قبل بارگذاری شده).
 */
final class LipSync {
    private static final String TAG = "LipSync";

    // ⚠️ همین شماره‌ها در speaking_call.dart (جدولِ _kVisemePose) هم هستند
    static final int NONE = 0, REST = 1, PP = 2, FF = 3, AA = 4, EE = 5, OO = 6, UU = 7,
            TT = 8, CH = 9, KK = 10, SCHWA = 11;

    private static final ExecutorService WORKER = Executors.newSingleThreadExecutor(r -> {
        Thread t = new Thread(() -> {
            try { Process.setThreadPriority(Process.THREAD_PRIORITY_DEFAULT); } catch (Throwable ignored) {}
            r.run();
        }, "lipsync-asr");
        t.setDaemon(true);
        return t;
    });
    private static OfflineRecognizer recognizer; // فقط روی WORKER
    private static volatile boolean broken = false;
    private static volatile boolean loaded = false;

    /** ⚡ مدل را قبل از اولین جمله بارگذاری می‌کند؛ وگرنه جمله‌های اول بدونِ Lip Sync پخش می‌شدند. */
    static void warmUp(Context ctx) {
        final Context app = ctx.getApplicationContext();
        if (session(app, 16000) == null) return; // مدل نیست یا گوشی ضعیف است
        WORKER.execute(() -> {
            try {
                if (recognizer == null) recognizer = create(app);
                loaded = true;
            } catch (Throwable e) {
                Log.e(TAG, "warm up failed", e);
            }
        });
    }

    private static final class Cue {
        final long start, end; // بر حسبِ فریمِ صدا از اولِ جمله
        final int viseme;
        Cue(long start, long end, int viseme) { this.start = start; this.end = end; this.viseme = viseme; }
    }

    static final class Session {
        private final Context ctx;
        private final int sampleRate;
        private final List<Cue> cues = new ArrayList<>();
        private volatile boolean closed = false;
        private long analyzedEnd = 0;

        private Session(Context ctx, int sampleRate) { this.ctx = ctx; this.sampleRate = sampleRate; }

        /**
         * [offset] = فریمِ شروعِ این تکه در کلِ جمله. فوراً برمی‌گردد.
         * تکه‌ی بلند به قطعه‌های حدودِ ۱.۵ ثانیه‌ای (بریده در کم‌صداترین نقطه) تقسیم می‌شود
         * تا شکلِ دهانِ اولِ جمله خیلی زود آماده شود.
         */
        void submit(short[] pcm, long offset) {
            if (closed || pcm.length < sampleRate / 20) return;
            int from = 0;
            while (from < pcm.length) {
                int to = pcm.length - from <= sampleRate * 2 ? pcm.length : quietCut(pcm, from);
                final short[] part = java.util.Arrays.copyOfRange(pcm, from, to);
                final long at = offset + from;
                WORKER.execute(() -> {
                    if (!closed) analyze(this, part, at);
                });
                from = to;
            }
        }

        /** کم‌صداترین پنجره‌ی ۲۰ms بینِ ثانیه‌ی ۱ تا ۱.۸ */
        private int quietCut(short[] pcm, int from) {
            int win = Math.max(1, sampleRate / 50);
            int best = from + sampleRate * 3 / 2;
            long bestSum = Long.MAX_VALUE;
            for (int i = from + sampleRate; i + win <= from + sampleRate * 9 / 5; i += win) {
                long sum = 0;
                for (int k = i; k < i + win; k++) sum += Math.abs(pcm[k]);
                if (sum < bestSum) { bestSum = sum; best = i + win / 2; }
            }
            return best;
        }

        /** قبل از شروعِ پخش: اگر مدل آماده است، کوتاه منتظرِ تحلیلِ قطعه‌ی اول بمان. */
        synchronized void awaitStart(long maxMs) {
            if (!loaded) return;
            long until = System.currentTimeMillis() + maxMs;
            try {
                long left = maxMs;
                while (analyzedEnd == 0 && !closed && !broken && left > 0) {
                    wait(left);
                    left = until - System.currentTimeMillis();
                }
            } catch (InterruptedException e) {
                Thread.currentThread().interrupt();
            }
        }

        synchronized int visemeAt(long frame) {
            if (frame >= analyzedEnd) return NONE; // هنوز تحلیل نشده → حرکت بر اساسِ بلندی
            for (int i = cues.size() - 1; i >= 0; i--) {
                Cue c = cues.get(i);
                if (frame >= c.start) return frame < c.end ? c.viseme : REST;
            }
            return NONE;
        }

        private synchronized void add(List<Cue> more, long end) {
            cues.addAll(more);
            analyzedEnd = end;
            notifyAll();
        }

        void close() { closed = true; }
    }

    /** null = Lip Syncِ پیشرفته در دسترس نیست */
    static Session session(Context ctx, int sampleRate) {
        if (ctx == null || broken || sampleRate <= 0 || !LipSyncModel.isReady(ctx)) return null;
        try {
            ActivityManager am = (ActivityManager) ctx.getSystemService(Context.ACTIVITY_SERVICE);
            ActivityManager.MemoryInfo mi = new ActivityManager.MemoryInfo();
            am.getMemoryInfo(mi);
            if (am.isLowRamDevice() || mi.totalMem < 2_800_000_000L) return null; // گوشیِ کم‌رم
        } catch (Throwable ignored) {}
        return new Session(ctx, sampleRate);
    }

    private static void analyze(Session s, short[] pcm, long offset) {
        OfflineStream stream = null;
        try {
            if (recognizer == null) recognizer = create(s.ctx);
            loaded = true;
            float[] samples = new float[pcm.length];
            int voicedEnd = 0;
            for (int i = 0; i < pcm.length; i++) {
                samples[i] = pcm[i] / 32768f;
                if (Math.abs(pcm[i]) > 500) voicedEnd = i;
            }
            stream = recognizer.createStream();
            stream.acceptWaveform(samples, s.sampleRate);
            recognizer.decode(stream);
            OfflineRecognizerResult r = recognizer.getResult(stream);
            String[] tokens = r.getTokens();
            float[] times = r.getTimestamps();
            int n = Math.min(tokens.length, times.length);
            if (n == 0) { s.add(new ArrayList<>(), offset + pcm.length); return; }
            // نسخه‌های قدیمیِ sherpa-onnx زمان‌های این مدل را دو برابر گزارش می‌کنند
            float voicedSec = voicedEnd / (float) s.sampleRate;
            float scale = times[n - 1] > voicedSec * 1.4f + 0.05f ? 0.5f : 1f;

            List<Cue> out = new ArrayList<>();
            long maxLen = s.sampleRate / 5;   // هر آوا حداکثر ۲۰۰ms
            long lead = s.sampleRate / 50;    // ۲۰ms جلوتر: لب کمی قبل از صدا شکل می‌گیرد
            long start = -1;
            int viseme = NONE;
            for (int i = 0; i < n; i++) {
                int v = visemeOf(tokens[i]);
                if (v == NONE) continue;      // فاصله، کشش و نشانه‌ها: آوای قبلی ادامه دارد
                long at = offset + Math.max(0, (long) (times[i] * scale * s.sampleRate) - lead);
                if (start >= 0) out.add(new Cue(start, Math.min(at, start + maxLen), viseme));
                start = at;
                viseme = v;
            }
            if (start >= 0) out.add(new Cue(start, start + maxLen, viseme));
            s.add(out, offset + pcm.length);
        } catch (Throwable e) {
            Log.e(TAG, "analyze failed", e);
            broken = true; // دوباره امتحان نکن؛ برمی‌گردد به حرکتِ بر اساسِ بلندی
        } finally {
            if (stream != null) {
                try { stream.release(); } catch (Throwable ignored) {}
            }
        }
    }

    private static OfflineRecognizer create(Context ctx) {
        OfflineZipformerCtcModelConfig zipa = new OfflineZipformerCtcModelConfig();
        zipa.setModel(LipSyncModel.model(ctx).getAbsolutePath());

        OfflineModelConfig mc = new OfflineModelConfig();
        mc.setZipformerCtc(zipa);
        mc.setTokens(LipSyncModel.tokens(ctx).getAbsolutePath());
        mc.setNumThreads(2);
        mc.setDebug(false);
        mc.setProvider("cpu");

        FeatureConfig fc = new FeatureConfig();
        fc.setSampleRate(16000);
        fc.setFeatureDim(80);

        OfflineRecognizerConfig cfg = new OfflineRecognizerConfig();
        cfg.setFeatConfig(fc);
        cfg.setModelConfig(mc);
        cfg.setDecodingMethod("greedy_search");
        return new OfflineRecognizer(null, cfg);
    }

    static int visemeOf(String token) {
        if (token == null || token.isEmpty()) return NONE;
        char c = token.charAt(0);
        if ("pbmɓ".indexOf(c) >= 0) return PP;
        if ("fvɱʋ".indexOf(c) >= 0) return FF;
        if ("aɑæʌɐɒ".indexOf(c) >= 0) return AA;
        if ("eɛiɪj".indexOf(c) >= 0) return EE;
        if ("oɔ".indexOf(c) >= 0) return OO;
        if ("uʊywøœʉɯʏɥ".indexOf(c) >= 0) return UU;
        if ("tdnlszθðɾɬɮɗʈɖɳɭ".indexOf(c) >= 0) return TT;
        if ("ʃʒɕʑʂʐrɹɻʧʤ".indexOf(c) >= 0) return CH;
        if ("kgɡŋxɣhɦqɢχʁʀʔħʕcɟɲçʝ".indexOf(c) >= 0) return KK;
        if ("əɜɨɤɚɝɘɵɞ".indexOf(c) >= 0) return SCHWA;
        return NONE;
    }
}
