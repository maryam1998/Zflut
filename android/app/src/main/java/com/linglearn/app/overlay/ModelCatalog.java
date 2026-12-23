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
