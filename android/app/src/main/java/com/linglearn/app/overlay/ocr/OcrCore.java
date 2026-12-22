package com.linglearn.app.overlay.ocr;

import java.io.File;
import java.io.IOException;
import java.nio.FloatBuffer;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;

import ai.onnxruntime.OnnxTensor;
import ai.onnxruntime.OrtEnvironment;
import ai.onnxruntime.OrtException;
import ai.onnxruntime.OrtSession;

/** PP-OCR روی ONNX Runtime. هم روی اندروید و هم JVM دسکتاپ (تستِ CI) اجرا می‌شود. */
public final class OcrCore implements AutoCloseable {

    public static final class Word {
        public final int[] box; public final String text;
        Word(int[] box, String text) { this.box = box; this.text = text; }
    }

    public static final class Line {
        public int[] box;
        public final List<Word> words = new ArrayList<>();
        public float score;
        public boolean rtl;
        public String text() {
            StringBuilder b = new StringBuilder();
            for (Word w : words) { if (b.length() > 0) b.append(' '); b.append(w.text); }
            return b.toString();
        }
    }

    private static final int MAX_SIDE = 1280, MAX_BOXES = 40, REC_H = 48;

    private final OrtEnvironment env = OrtEnvironment.getEnvironment();
    private final OrtSession det, rec;
    private final List<String> dict;

    public OcrCore(File detModel, File recModel, File recYml) throws OrtException, IOException {
        dict = OcrMath.parseDict(new String(Files.readAllBytes(recYml.toPath()), StandardCharsets.UTF_8));
        if (dict.size() < 100) throw new IOException("dictionary: " + dict.size());
        OrtSession.SessionOptions o = new OrtSession.SessionOptions();
        o.setIntraOpNumThreads(Math.max(1, Math.min(4, Runtime.getRuntime().availableProcessors() / 2)));
        det = env.createSession(detModel.getPath(), o);
        rec = env.createSession(recModel.getPath(), o);
    }

    /** خط‌های تصویر، از بالا به پایین. */
    public List<Line> read(int[] argb, int w, int h) throws OrtException {
        List<OcrMath.Quad> quads = detect(argb, w, h);
        Collections.sort(quads, (a, b) -> Float.compare(a.cy, b.cy));
        if (quads.size() > MAX_BOXES) quads = quads.subList(0, MAX_BOXES);
        List<Line> pieces = new ArrayList<>();
        for (OcrMath.Quad q : quads) {
            Line l = recognize(argb, w, h, q);
            if (l != null) pieces.add(l);
        }
        return rows(pieces);
    }

    private List<OcrMath.Quad> detect(int[] argb, int w, int h) throws OrtException {
        float k = Math.min(1f, MAX_SIDE / (float) Math.max(w, h));
        int dw = Math.max(32, Math.round(w * k / 32) * 32), dh = Math.max(32, Math.round(h * k / 32) * 32);
        int[] small = dw == w && dh == h ? argb
                : OcrMath.warp(argb, w, h, new OcrMath.Quad(w / 2f, h / 2f, 1, 0, w, h), dw, dh);
        try (OnnxTensor in = tensor(small, dw, dh, dw, new float[]{0.485f, 0.456f, 0.406f}, new float[]{0.229f, 0.224f, 0.225f});
             OrtSession.Result r = det.run(Collections.singletonMap(det.getInputNames().iterator().next(), in))) {
            float[][] p = ((float[][][][]) r.get(0).getValue())[0][0];
            return OcrMath.boxes(p, w / (float) p[0].length, h / (float) p.length);
        }
    }

    private Line recognize(int[] argb, int w, int h, OcrMath.Quad q) throws OrtException {
        int cw = Math.max(16, Math.min(2400, (int) Math.ceil(REC_H * q.w / q.h)));
        int[] crop = OcrMath.warp(argb, w, h, q, cw, REC_H);
        int padded = Math.max(320, cw);                       // مثلِ PaddleOCR: کمبودِ پهنا با صفر پر می‌شود
        float[] half = {0.5f, 0.5f, 0.5f};
        try (OnnxTensor in = tensor(crop, cw, REC_H, padded, half, half);
             OrtSession.Result r = rec.run(Collections.singletonMap(rec.getInputNames().iterator().next(), in))) {
            float[][] steps = ((float[][][]) r.get(0).getValue())[0];
            int extra = steps[0].length - dict.size();           // خالی + (فاصله)
            if (extra < 1 || extra > 2) throw new OrtException("dictionary does not match model: " + steps[0].length + "/" + dict.size());
            List<OcrMath.Ch> visual = OcrMath.ctc(steps, dict);
            if (visual.isEmpty()) return null;
            float sum = 0;
            for (OcrMath.Ch c : visual) sum += c.p;
            Line line = new Line();
            line.score = sum / visual.size();
            if (line.score < 0.5f) return null;
            line.rtl = OcrMath.isRtl(visual);
            line.box = q.bounds();
            words(line, OcrMath.toLogical(visual), padded / (float) cw, q.h / q.w);
            return line.words.isEmpty() ? null : line;
        }
    }

    /** تقسیم به کلمه با فاصله‌ها؛ کادرِ هر کلمه از جای CTC تخمین زده می‌شود. چینی/ژاپنی = یک تکه. */
    private static void words(Line line, List<OcrMath.Ch> chars, float posScale, float aspect) {
        int[] b = line.box;
        float width = b[2] - b[0], half = Math.min(0.5f, aspect * 0.45f);
        StringBuilder s = new StringBuilder();
        float lo = 1, hi = 0;
        for (int i = 0; i <= chars.size(); i++) {
            if (i == chars.size() || chars.get(i).c.trim().isEmpty()) {
                if (s.length() > 0) {
                    int x0 = b[0] + Math.round(width * Math.max(0, lo - half));
                    int x1 = b[0] + Math.round(width * Math.min(1, hi + half));
                    line.words.add(new Word(new int[]{x0, b[1], Math.max(x0 + 1, x1), b[3]}, s.toString()));
                }
                s.setLength(0); lo = 1; hi = 0;
                continue;
            }
            OcrMath.Ch c = chars.get(i);
            float pos = Math.min(1, c.pos * posScale);
            s.append(c.c);
            lo = Math.min(lo, pos); hi = Math.max(hi, pos);
        }
    }

    /** تکه‌های هم‌ردیف و نزدیک یک خط می‌شوند (ترتیب طبقِ جهتِ متن). */
    static List<Line> rows(List<Line> pieces) {
        List<List<Line>> rows = new ArrayList<>();
        for (Line p : pieces) {
            List<Line> target = null;
            for (List<Line> row : rows) {
                for (Line o : row) {
                    int ph = p.box[3] - p.box[1], oh = o.box[3] - o.box[1];
                    int overlap = Math.min(p.box[3], o.box[3]) - Math.max(p.box[1], o.box[1]);
                    int gap = Math.max(p.box[0], o.box[0]) - Math.min(p.box[2], o.box[2]);
                    if (overlap > 0.6f * Math.min(ph, oh) && gap < 1.5f * Math.max(ph, oh)) { target = row; break; }
                }
                if (target != null) break;
            }
            if (target == null) { target = new ArrayList<>(); rows.add(target); }
            target.add(p);
        }
        List<Line> out = new ArrayList<>();
        for (List<Line> row : rows) {
            int rtl = 0;
            for (Line l : row) rtl += l.rtl ? l.words.size() : -l.words.size();
            final boolean r = rtl >= 0 && row.stream().anyMatch(l -> l.rtl);
            Collections.sort(row, (a, b) -> r ? Integer.compare(b.box[2], a.box[2]) : Integer.compare(a.box[0], b.box[0]));
            Line m = new Line();
            m.rtl = r;
            for (Line l : row) {
                m.words.addAll(l.words);
                m.box = OcrMath.union(m.box, l.box);
                m.score += l.score / row.size();
            }
            out.add(m);
        }
        Collections.sort(out, (a, b) -> Integer.compare(a.box[1], b.box[1]));
        return out;
    }

    /** NCHW با ترتیبِ BGR؛ ستون‌های اضافه (padded > w) صفر می‌مانند. */
    private OnnxTensor tensor(int[] px, int w, int h, int padded, float[] mean, float[] std) throws OrtException {
        float[] data = new float[3 * padded * h];
        for (int y = 0; y < h; y++) for (int x = 0; x < w; x++) {
            int v = px[y * w + x];
            for (int c = 0; c < 3; c++)
                data[c * padded * h + y * padded + x] = (((v >> (8 * c)) & 255) / 255f - mean[c]) / std[c];
        }
        return OnnxTensor.createTensor(env, FloatBuffer.wrap(data), new long[]{1, 3, h, padded});
    }

    @Override
    public void close() {
        try { det.close(); } catch (Exception ignored) { }
        try { rec.close(); } catch (Exception ignored) { }
    }
}
