package com.linglearn.app.overlay.ocr;

import java.io.File;
import java.io.FileInputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.RandomAccessFile;
import java.net.HttpURLConnection;
import java.net.URL;
import java.security.MessageDigest;
import java.util.ArrayList;
import java.util.List;

/** دانلودِ مدل‌ها: ادامه‌ی دانلودِ ناقص، بررسیِ SHA-256، جایگزینیِ اتمی. منبعِ اول GitHub Release، پشتیبان Hugging Face. */
public final class ModelStore {

    public static final class Spec {
        public final String name, sha256, fallback; public final long size;
        public Spec(String name, String sha256, long size, String fallback) {
            this.name = name; this.sha256 = sha256; this.size = size; this.fallback = fallback;
        }
    }

    public interface Progress { void on(int percent); }

    private static final String HF = "https://huggingface.co/PaddlePaddle/";

    private static final Spec DET = new Spec("det.onnx",
            "a431985659dc921974177a95adcfbb90fd9e51989a5e04d70d0b75f597b6e61d", 4826518,
            HF + "PP-OCRv5_mobile_det_onnx/resolve/e6f4fa85f00e168c862bc462aebca69eef9b3d3d/inference.onnx");

    public enum Group {
        ARABIC(8, DET,
                new Spec("arabic_rec.onnx", "799113ebf267fbe742deb99eb36e8d42c9ddc5291ceacf92add41b4d52a59110", -1,
                        HF + "arabic_PP-OCRv5_mobile_rec_onnx/resolve/14aaedcd75825982689ecf5cd64ab33ee083215a/inference.onnx"),
                new Spec("arabic_rec.yml", "21368419e6c016c31db55d316d59e11c128e1913e6e6fe10287084710043d3a6", -1,
                        HF + "arabic_PP-OCRv5_mobile_rec_onnx/resolve/14aaedcd75825982689ecf5cd64ab33ee083215a/inference.yml")),
        CJK(21, DET,
                new Spec("cjk_rec.onnx", "5435fd747c9e0efe15a96d0b378d5bd157e9492ed8fd80edf08f30d02fa24634", 21159378,
                        HF + "PP-OCRv6_small_rec_onnx/resolve/b8f84f0b80c529de40b4fbb3544b84fa7233a513/inference.onnx"),
                new Spec("cjk_rec.yml", "ab078671bb49f06228eadccd34f1bb501e157f7a047095ffb943ba81512c77d1", 150579,
                        HF + "PP-OCRv6_small_rec_onnx/resolve/b8f84f0b80c529de40b4fbb3544b84fa7233a513/inference.yml")),
        KOREAN(14, DET,
                new Spec("korean_rec.onnx", "92f0b7785e64fc9090106a241cf4c1eb97472824558272751b88a2a4476d3a08", -1,
                        HF + "korean_PP-OCRv5_mobile_rec_onnx/resolve/5c6f574b8e2230adf4287b33e736d71b9fabd28e/inference.onnx"),
                new Spec("korean_rec.yml", "f757fa1c40e99edcf27e9cce879b93eb2a51fa46f5ef39095689b8c37dd75998", -1,
                        HF + "korean_PP-OCRv5_mobile_rec_onnx/resolve/5c6f574b8e2230adf4287b33e736d71b9fabd28e/inference.yml"));

        public final int approxMb;
        public final Spec[] files;
        Group(int mb, Spec... files) { approxMb = mb + 5; this.files = files; }

        public static Group of(String lang) {
            if (lang == null) return null;
            switch (lang) {
                case "fa": case "ar": case "ckb": return ARABIC;
                case "zh": case "ja": return CJK;
                case "ko": return KOREAN;
                default: return null;
            }
        }
    }

    /** در اپ، انتقالِ فایل با مدیرِ مرکزیِ دانلود است (این کلاس برای تست‌ها بدونِ اندروید هم کار می‌کند). */
    public interface Fetcher {
        /** target فقط وقتی ساخته شود که SHA-256 درست باشد */
        void fetch(String[] urls, File target, String sha256, Progress progress) throws IOException;
    }

    private final File dir;
    private final String base;
    private Fetcher fetcher;

    public void setFetcher(Fetcher f) { fetcher = f; }

    /** base = نشانیِ Release (خالی = فقط پشتیبان). */
    public ModelStore(File dir, String base) { this.dir = dir; this.base = base == null ? "" : base; }

    public File file(Spec s) { return new File(dir, s.name); }

    /** فایلِ نهایی فقط بعد از تأییدِ SHA ساخته می‌شود؛ پس وجود و اندازه کافی است. */
    public boolean ready(Group g) {
        for (Spec s : g.files) if (!file(s).isFile() || s.size > 0 && file(s).length() != s.size) return false;
        return true;
    }

    public void download(Group g, Progress progress) throws IOException {
        if (!dir.isDirectory() && !dir.mkdirs()) throw new IOException("mkdir");
        for (int i = 0; i < g.files.length; i++) {
            Spec s = g.files[i];
            if (file(s).isFile() && (s.size < 0 || file(s).length() == s.size)) continue;
            List<String> urls = new ArrayList<>();
            if (!base.isEmpty()) urls.add(base + s.name);
            if (!s.fallback.isEmpty()) urls.add(s.fallback);
            final int idx = i, n = g.files.length;
            if (fetcher != null) {
                fetcher.fetch(urls.toArray(new String[0]), file(s), s.sha256,
                        pc -> { if (progress != null) progress.on((idx * 100 + pc) / n); });
                continue;
            }
            IOException last = new IOException("no url");
            boolean done = false;
            for (String u : urls) {
                try {
                    fetch(u, s, pc -> { if (progress != null) progress.on((idx * 100 + pc) / n); });
                    done = true;
                    break;
                } catch (IOException e) { last = e; }
            }
            if (!done) throw last;
        }
    }

    void fetch(String url, Spec s, Progress progress) throws IOException {
        File part = new File(dir, s.name + ".part");
        long have = part.length();
        if (s.size > 0 && have > s.size) { part.delete(); have = 0; }
        if (!(s.size > 0 && have == s.size)) {
            HttpURLConnection c = (HttpURLConnection) new URL(com.linglearn.app.overlay.Mirrors.apply(url)).openConnection();
            c.setConnectTimeout(15000);
            c.setReadTimeout(30000);
            c.setRequestProperty("Accept-Encoding", "identity");
            if (have > 0) c.setRequestProperty("Range", "bytes=" + have + "-");
            try {
                int code = c.getResponseCode();
                if (code == 416) { if (!sha256(part).equals(s.sha256)) { part.delete(); throw new IOException("range"); } }
                else {
                    if (code != 200 && code != 206) throw new IOException("HTTP " + code);
                    if (code == 200) have = 0;
                    long len = c.getContentLengthLong(), total = len > 0 ? have + len : s.size, got = have;
                    try (InputStream in = c.getInputStream(); RandomAccessFile out = new RandomAccessFile(part, "rw")) {
                        out.setLength(have);
                        out.seek(have);
                        byte[] buf = new byte[65536];
                        int n, shown = -1;
                        while ((n = in.read(buf)) > 0) {
                            out.write(buf, 0, n);
                            got += n;
                            int pc = total > 0 ? (int) Math.min(99, got * 100 / total) : 0;
                            if (pc != shown && progress != null) progress.on(shown = pc);
                        }
                    }
                    if (len > 0 && got < total) throw new IOException("incomplete");   // .part می‌ماند برای ادامه
                }
            } finally { c.disconnect(); }
        }
        if (!sha256(part).equals(s.sha256)) { part.delete(); throw new IOException("SHA-256 mismatch: " + s.name); }
        if (!part.renameTo(file(s))) throw new IOException("rename " + s.name);
    }

    static String sha256(File f) throws IOException {
        try (InputStream in = new FileInputStream(f)) {
            MessageDigest d = MessageDigest.getInstance("SHA-256");
            byte[] buf = new byte[65536];
            int n;
            while ((n = in.read(buf)) > 0) d.update(buf, 0, n);
            StringBuilder b = new StringBuilder();
            for (byte x : d.digest()) b.append(String.format(java.util.Locale.ROOT, "%02x", x));
            return b.toString();
        } catch (java.security.NoSuchAlgorithmException e) { throw new IOException(e); }
    }
}
