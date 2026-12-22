package com.linglearn.app.overlay.ocr;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.List;

/** محاسباتِ خالصِ OCR (بدونِ وابستگی به اندروید): پس‌پردازشِ DB، برشِ خط، CTC، ترتیبِ دوسویه. */
public final class OcrMath {
    private OcrMath() {}

    /** کادرِ چرخیده: مرکز، محورِ افقی (ux,uy)، پهنا و بلندا. */
    public static final class Quad {
        public final float cx, cy, ux, uy, w, h;
        public Quad(float cx, float cy, float ux, float uy, float w, float h) {
            this.cx = cx; this.cy = cy; this.ux = ux; this.uy = uy; this.w = w; this.h = h;
        }
        /** مستطیلِ محیطی: left, top, right, bottom. */
        public int[] bounds() {
            float ex = (Math.abs(ux) * w + Math.abs(uy) * h) / 2, ey = (Math.abs(uy) * w + Math.abs(ux) * h) / 2;
            return new int[]{Math.round(cx - ex), Math.round(cy - ey), Math.round(cx + ex), Math.round(cy + ey)};
        }
    }

    /** نویسه‌ی خوانده‌شده؛ pos = جای افقی روی خط (۰ تا ۱). */
    public static final class Ch {
        public final String c; public final float pos, p;
        public Ch(String c, float pos, float p) { this.c = c; this.pos = pos; this.p = p; }
    }

    // ───── دیکشنری از inference.yml ─────
    public static List<String> parseDict(String yml) {
        List<String> out = new ArrayList<>();
        boolean in = false;
        for (String raw : yml.split("\n")) {
            String line = raw.endsWith("\r") ? raw.substring(0, raw.length() - 1) : raw;
            String t = line.trim();
            if (!in) { in = t.equals("character_dict:"); continue; }
            int dash = line.indexOf('-');
            if (dash < 0 || !line.substring(0, dash).trim().isEmpty()) break;
            String v = line.substring(Math.min(line.length(), dash + 2));
            if (v.length() >= 2 && v.startsWith("'") && v.endsWith("'")) v = v.substring(1, v.length() - 1).replace("''", "'");
            else if (v.length() >= 2 && v.startsWith("\"") && v.endsWith("\"")) v = unescape(v.substring(1, v.length() - 1));
            out.add(v);
        }
        return out;
    }

    private static String unescape(String s) {
        StringBuilder b = new StringBuilder();
        for (int i = 0; i < s.length(); i++) {
            char c = s.charAt(i);
            if (c != '\\' || i + 1 >= s.length()) { b.append(c); continue; }
            char n = s.charAt(++i);
            int len = n == 'x' ? 2 : n == 'u' ? 4 : n == 'U' ? 8 : 0;
            if (len > 0 && i + len < s.length()) {
                b.appendCodePoint(Integer.parseInt(s.substring(i + 1, i + 1 + len), 16));
                i += len;
            } else b.append(n == 't' ? '\t' : n == 'n' ? '\n' : n);
        }
        return b.toString();
    }

    // ───── DB: از نقشه‌ی احتمال به کادر (thresh=0.3، box_thresh=0.6، unclip=1.5) ─────
    public static List<Quad> boxes(float[][] p, float scaleX, float scaleY) {
        int h = p.length, w = p[0].length;
        boolean[] seen = new boolean[w * h];
        int[] stack = new int[w * h];
        List<Quad> out = new ArrayList<>();
        for (int s = 0; s < w * h; s++) {
            if (seen[s] || p[s / w][s % w] <= 0.3f) continue;
            int top = 0, n = 0;
            double sum = 0;
            ArrayList<float[]> edge = new ArrayList<>();
            stack[top++] = s; seen[s] = true;
            while (top > 0) {
                int i = stack[--top], x = i % w, y = i / w;
                n++; sum += p[y][x];
                boolean border = false;
                for (int dy = -1; dy <= 1; dy++) for (int dx = -1; dx <= 1; dx++) {
                    int nx = x + dx, ny = y + dy;
                    if (nx < 0 || ny < 0 || nx >= w || ny >= h || p[ny][nx] <= 0.3f) { border = true; continue; }
                    int j = ny * w + nx;
                    if (!seen[j]) { seen[j] = true; stack[top++] = j; }
                }
                if (border) {
                    edge.add(new float[]{x * scaleX, y * scaleY});
                    edge.add(new float[]{(x + 1) * scaleX, y * scaleY});
                    edge.add(new float[]{x * scaleX, (y + 1) * scaleY});
                    edge.add(new float[]{(x + 1) * scaleX, (y + 1) * scaleY});
                }
            }
            if (n < 9 || sum / n < 0.6) continue;
            Quad q = minRect(hull(edge));
            if (q == null || q.w < 3 || q.h < 3) continue;
            float d = q.w * q.h * 1.5f / (2 * (q.w + q.h));
            out.add(new Quad(q.cx, q.cy, q.ux, q.uy, q.w + 2 * d, q.h + 2 * d));
        }
        return out;
    }

    private static List<float[]> hull(List<float[]> pts) {
        Collections.sort(pts, (a, b) -> a[0] != b[0] ? Float.compare(a[0], b[0]) : Float.compare(a[1], b[1]));
        List<float[]> h = new ArrayList<>();
        for (int pass = 0; pass < 2; pass++) {
            int base = h.size();
            for (int k = 0; k < pts.size(); k++) {
                float[] c = pts.get(pass == 0 ? k : pts.size() - 1 - k);
                while (h.size() >= base + 2) {
                    float[] a = h.get(h.size() - 2), b = h.get(h.size() - 1);
                    if ((b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0]) > 0) break;
                    h.remove(h.size() - 1);
                }
                h.add(c);
            }
            h.remove(h.size() - 1);
        }
        return h;
    }

    private static Quad minRect(List<float[]> h) {
        Quad best = null;
        float area = Float.MAX_VALUE;
        for (int i = 0; i < h.size(); i++) {
            float[] a = h.get(i), b = h.get((i + 1) % h.size());
            float ux = b[0] - a[0], uy = b[1] - a[1], len = (float) Math.hypot(ux, uy);
            if (len < 1e-3f) continue;
            ux /= len; uy /= len;
            // محورِ «افقی»: زاویه در بازه‌ی ±۴۵ درجه
            if (Math.abs(uy) > Math.abs(ux)) { float t = ux; ux = -uy; uy = t; }
            if (ux < 0) { ux = -ux; uy = -uy; }
            float u0 = Float.MAX_VALUE, u1 = -Float.MAX_VALUE, v0 = Float.MAX_VALUE, v1 = -Float.MAX_VALUE;
            for (float[] c : h) {
                float u = c[0] * ux + c[1] * uy, v = -c[0] * uy + c[1] * ux;
                u0 = Math.min(u0, u); u1 = Math.max(u1, u); v0 = Math.min(v0, v); v1 = Math.max(v1, v);
            }
            float ar = (u1 - u0) * (v1 - v0);
            if (ar < area) {
                area = ar;
                float mu = (u0 + u1) / 2, mv = (v0 + v1) / 2;
                best = new Quad(mu * ux - mv * uy, mu * uy + mv * ux, ux, uy, u1 - u0, v1 - v0);
            }
        }
        return best;
    }

    /** برشِ صاف‌شده‌ی یک کادر (دوخطی) به اندازه‌ی dw×dh. */
    public static int[] warp(int[] src, int sw, int sh, Quad q, int dw, int dh) {
        int[] out = new int[dw * dh];
        for (int y = 0; y < dh; y++) {
            float v = ((y + 0.5f) / dh - 0.5f) * q.h;
            for (int x = 0; x < dw; x++) {
                float u = ((x + 0.5f) / dw - 0.5f) * q.w;
                float fx = Math.max(0, Math.min(sw - 1, q.cx + u * q.ux - v * q.uy - 0.5f));
                float fy = Math.max(0, Math.min(sh - 1, q.cy + u * q.uy + v * q.ux - 0.5f));
                int x0 = (int) fx, y0 = (int) fy, x1 = Math.min(sw - 1, x0 + 1), y1 = Math.min(sh - 1, y0 + 1);
                float ax = fx - x0, ay = fy - y0;
                int a = src[y0 * sw + x0], b = src[y0 * sw + x1], c = src[y1 * sw + x0], d = src[y1 * sw + x1], px = 0;
                for (int s = 0; s <= 16; s += 8) {
                    float t = ((a >> s) & 255) * (1 - ax) + ((b >> s) & 255) * ax;
                    float l = ((c >> s) & 255) * (1 - ax) + ((d >> s) & 255) * ax;
                    px |= Math.round(t * (1 - ay) + l * ay) << s;
                }
                out[y * dw + x] = px;
            }
        }
        return out;
    }

    // ───── CTC: کلاسِ ۰ = خالی، سپس دیکشنری، سپس فاصله ─────
    public static List<Ch> ctc(float[][] steps, List<String> dict) {
        List<Ch> out = new ArrayList<>();
        int prev = 0, T = steps.length;
        for (int t = 0; t < T; t++) {
            float[] s = steps[t];
            int best = 0;
            for (int i = 1; i < s.length; i++) if (s[i] > s[best]) best = i;
            if (best != 0 && best != prev) out.add(new Ch(best - 1 < dict.size() ? dict.get(best - 1) : " ", (t + 0.5f) / T, s[best]));
            prev = best;
        }
        return out;
    }

    // ───── ترتیبِ دوسویه: خروجیِ مدل «نمایشی» (چپ‌به‌راست) است ─────
    private static final int NEUTRAL = 0, LTR = 1, RTL = 2, NUM = 3;

    static int kind(String s) {
        if (s.isEmpty()) return NEUTRAL;
        int c = s.codePointAt(0);
        if (Character.isDigit(c)) return NUM;                       // شاملِ ۰-۹ فارسی و عربی
        boolean arabic = c >= 0x0590 && c <= 0x08FF || c >= 0xFB1D && c <= 0xFEFF;
        if (arabic) return Character.isLetter(c) || Character.getType(c) == Character.NON_SPACING_MARK ? RTL : NEUTRAL;
        return Character.isLetter(c) ? LTR : NEUTRAL;
    }

    /** جهتِ پایه: راست‌به‌چپ اگر تعدادِ کلمه‌های عربی‌خط از لاتین کمتر نباشد. */
    public static boolean isRtl(List<Ch> line) {
        int r = 0, l = 0, last = NEUTRAL;
        for (Ch ch : line) {
            int k = kind(ch.c);
            if (ch.c.equals(" ")) { last = NEUTRAL; continue; }
            if (k == RTL && last != RTL) r++;
            if (k == LTR && last != LTR) l++;
            if (k == RTL || k == LTR) last = k;
        }
        return r > 0 && r >= l;
    }

    public static List<Ch> toLogical(List<Ch> visual) {
        boolean base = isRtl(visual);
        List<Ch> a = new ArrayList<>(visual);
        if (base) Collections.reverse(a);
        // درونِ متنِ RTL تکه‌های لاتین/عدد برمی‌گردند؛ درونِ متنِ LTR تکه‌های RTL
        for (int i = 0; i < a.size(); ) {
            if (!foreign(a.get(i).c, base)) { i++; continue; }
            int end = i;
            for (int j = i + 1; j < a.size(); j++) {
                int k = kind(a.get(j).c);
                if (foreign(a.get(j).c, base)) end = j;
                else if (k != NEUTRAL) break;
            }
            int s = i, e = end;
            if (base) {   // نشانه‌های چسبیده به عدد (٪ $ +) همراهِ آن می‌مانند
                if (s > 0 && affix(a.get(s - 1).c)) s--;
                if (e + 1 < a.size() && affix(a.get(e + 1).c)) e++;
            }
            Collections.reverse(a.subList(s, e + 1));
            i = e + 1;
        }
        if (base) {
            for (int i = 0; i < a.size(); i++) {
                Ch ch = a.get(i);
                int m = "()[]{}<>«»".indexOf(ch.c);
                if (ch.c.length() == 1 && m >= 0 && !insideLtr(a, i))
                    a.set(i, new Ch(String.valueOf(")(][}{><»«".charAt(m)), ch.pos, ch.p));
            }
        }
        return a;
    }

    private static boolean foreign(String c, boolean rtlBase) {
        int k = kind(c);
        return rtlBase ? k == LTR || k == NUM : k == RTL;
    }

    private static boolean affix(String c) { return c.length() == 1 && "%$€£+-٪".indexOf(c) >= 0; }

    private static boolean insideLtr(List<Ch> a, int i) {
        return i > 0 && i + 1 < a.size() && kind(a.get(i - 1).c) == LTR && kind(a.get(i + 1).c) == LTR;
    }

    public static String text(List<Ch> l) {
        StringBuilder b = new StringBuilder();
        for (Ch c : l) b.append(c.c);
        return b.toString();
    }

    public static int[] union(int[] a, int[] b) {
        if (a == null) return Arrays.copyOf(b, 4);
        return new int[]{Math.min(a[0], b[0]), Math.min(a[1], b[1]), Math.max(a[2], b[2]), Math.max(a[3], b[3])};
    }
}
