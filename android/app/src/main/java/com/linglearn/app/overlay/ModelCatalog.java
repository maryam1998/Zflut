package com.linglearn.app.overlay;

/**
 * 📚 فهرستِ مرکزیِ مدل‌ها: لینک، نسخه و مشخصاتِ هر مدلِ دانلودی فقط این‌جا تعریف می‌شود.
 * هیچ مدلی داخلِ APK نیست. برای نسخه‌ی تازه: version و urls (و sha256) را با هم عوض کنید.
 */
final class ModelCatalog {
    private ModelCatalog() {}

    static final class Entry {
        final String id;
        final String version;
        /** به ترتیب امتحان می‌شوند: لینکِ اصلی و بعد آینه‌ها */
        final String[] urls;
        /** SHA-256ِ فایلِ دانلودی؛ خالی = بررسی نمی‌شود */
        final String sha256;
        /** نامِ فایلِ دانلودی روی گوشی */
        final String archiveName;
        /** فایل‌هایی که از آرشیوِ tar.bz2 برداشته می‌شوند */
        final String[] files;
        /** کمترین حجمِ سالمِ هر فایل (بایت)، هم‌ترتیب با files */
        final long[] minBytes;
        final long minFreeBytes;

        Entry(String id, String version, String[] urls, String sha256, String archiveName,
              String[] files, long[] minBytes, long minFreeBytes) {
            this.id = id;
            this.version = version;
            this.urls = urls;
            this.sha256 = sha256;
            this.archiveName = archiveName;
            this.files = files;
            this.minBytes = minBytes;
            this.minFreeBytes = minFreeBytes;
        }
    }

    // ───────────── 🔊 TTS ─────────────
    /**
     * آینه‌ی نسخه‌ی ثابتِ مدل‌های TTS در Release همین مخزن (workflow: tts-models.yml).
     * فایل‌های این Release هرگز بازنویسی نمی‌شوند؛ برای نسخه‌ی تازه tag جدید (v2) بسازید.
     * اگر فایلی در آینه نبود، از لینکِ اصلی (Hugging Face) گرفته می‌شود.
     */
    static final String TTS_MIRROR = "https://github.com/shmra/modow/releases/download/tts-models-v1/";
    private static final String HF = "https://huggingface.co/";
    private static final String HF_MAIN = "/resolve/main/";
    /** espeak-ng-data در همه‌ی مخزن‌های Piper یکی است؛ فقط یک نسخه در آینه است */
    private static final String ESPEAK_REPO = "csukuangfj/vits-piper-en_US-amy-low";

    /** لینک‌های یک فایلِ TTS به ترتیبِ امتحان: آینه و بعد اصلی */
    static String[] ttsUrls(String url) {
        int i = url.indexOf(HF_MAIN);
        if (!url.startsWith(HF) || i < 0) return new String[]{url};
        String repo = url.substring(HF.length(), i);
        String path = url.substring(i + HF_MAIN.length());
        if (path.startsWith("espeak-ng-data/")) repo = ESPEAK_REPO;
        return new String[]{TTS_MIRROR + assetName(repo + "/" + path), url};
    }

    /** فهرستِ فایل‌های یک پوشه در آینه */
    static String ttsListUrl(String repo, String sub) {
        if ("espeak-ng-data".equals(sub)) repo = ESPEAK_REPO;
        return TTS_MIRROR + "list-" + assetName(repo + "/" + sub) + ".json";
    }

    /** ⚠️ همین قانون در scripts/mirror_tts_models.py هم هست */
    private static String assetName(String path) {
        StringBuilder s = new StringBuilder();
        for (byte b : path.getBytes(java.nio.charset.StandardCharsets.UTF_8)) {
            char c = (char) (b & 0xff);
            boolean plain = c >= 'a' && c <= 'z' || c >= 'A' && c <= 'Z' || c >= '0' && c <= '9'
                    || c == '.' || c == '-';
            if (plain) s.append(c);
            else s.append('_').append(String.format(java.util.Locale.ROOT, "%02x", b & 0xff));
        }
        return s.toString();
    }

    // ───────────── 🎙️ STT (Whisper، Vosk، Sherpa) ─────────────
    /** آینه‌ی نسخه‌ی ثابتِ مدل‌های STT؛ همان قانونِ آینه‌ی TTS */
    static final String STT_MIRROR = "https://github.com/shmra/modow/releases/download/stt-models-v1/";
    private static final String VOSK = "https://alphacephei.com/vosk/models/";

    /** لینک‌های یک فایلِ STT به ترتیبِ امتحان: آینه و بعد اصلی */
    static String[] sttUrls(String url) {
        int i = url.indexOf(HF_MAIN);
        if (url.startsWith(HF) && i >= 0) {
            String path = url.substring(HF.length(), i) + "/" + url.substring(i + HF_MAIN.length());
            return new String[]{STT_MIRROR + assetName(path), url};
        }
        if (url.startsWith(VOSK)) {
            return new String[]{STT_MIRROR + assetName("vosk/" + url.substring(VOSK.length())), url};
        }
        return new String[]{url};
    }

    /** 👄 Lip Sync: ZIPA small (چندزبانه، خروجیِ IPA) — مجوز CC BY 4.0 — https://github.com/lingjzhu/zipa */
    static final Entry LIPSYNC_ZIPA = new Entry(
            "lipsync-zipa",
            "2026-02-12",
            new String[]{
                    "https://github.com/k2-fsa/sherpa-onnx/releases/download/asr-models/"
                            + "sherpa-onnx-zipa-small-crctc-multi-lang-int8-2026-02-12.tar.bz2",
                    // لینکِ آینه‌ی خودتان را این‌جا اضافه کنید
            },
            "",
            "model.tar.bz2",
            new String[]{"model.int8.onnx", "tokens.txt"},
            new long[]{50L * 1024 * 1024, 1},
            250L * 1024 * 1024);
}
