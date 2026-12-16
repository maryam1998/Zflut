package com.linglearn.app.overlay;

import android.util.Log;

import java.io.BufferedReader;
import java.io.File;
import java.io.FileInputStream;
import java.io.InputStreamReader;
import java.text.Normalizer;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Set;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/**
 * متنِ کوردیِ سورانی → رشته‌ای که مستقیم به Sherpa (frontend=characters) داده می‌شود.
 *
 * مدل Vekol (Piper/VITS، phoneme_type = "text") با خودِ حروف آموزش دیده؛ یعنی بدون espeak-ng و بدون G2P،
 * هر حرف یک token است. این کلاس فقط متن را به همان شکلی درمی‌آورد که مدل دیده:
 *   NFC → یکسان‌سازی حروف (ك→ک، ي/ى→ی، ھ→ه، ة→ە) → حذف اعراب/کشیده → اعداد به حروف (سورانی)
 *   → NFD (مثلاً «ئ» = «ي» + «ٔ» مثل داده‌ی آموزش) → «^ p _ p _ … $» فقط با نمادهای موجود در tokens.txt.
 */
final class KurdishText {
    private static final String TAG = "KurdishText";
    private static final String BOS = "^", EOS = "$", PAD = "_";

    private KurdishText() {}

    private static volatile Set<Integer> tokenSet = new HashSet<>();

    /** TtsEngine.create() صدا می‌زند (tokens.txt از phoneme_id_map ی مدل ساخته شده). */
    static void configure(File tokensFile) {
        Set<Integer> set = new HashSet<>();
        try (BufferedReader r = new BufferedReader(
                new InputStreamReader(new FileInputStream(tokensFile), "UTF-8"))) {
            String line;
            while ((line = r.readLine()) != null) {
                if (line.isEmpty()) continue;
                int sp = line.lastIndexOf(' ');
                if (sp < 0) continue;
                String sym = line.substring(0, sp);
                if (sym.codePointCount(0, sym.length()) == 1) set.add(sym.codePointAt(0));
            }
        } catch (Throwable e) {
            Log.e(TAG, "cannot read tokens", e);
        }
        if (!set.isEmpty()) tokenSet = set;
    }

    // ======================= API اصلی =======================
    static String toModelInput(String text) {
        if (text == null) return "";
        Set<Integer> ts = tokenSet;
        if (ts.isEmpty()) return text;   // configure صدا زده نشده؛ بهتر از رشته‌ی خالی

        String s = Normalizer.normalize(text, Normalizer.Form.NFC);
        s = mapChars(s);
        s = numbersToWords(s);
        s = Normalizer.normalize(s, Normalizer.Form.NFD);

        StringBuilder body = new StringBuilder();
        boolean hasLetter = false;
        for (int i = 0; i < s.length(); ) {
            int cp = s.codePointAt(i);
            i += Character.charCount(cp);
            boolean isPunct = cp == '.' || cp == '!' || cp == ':' || cp == '-'
                    || cp == '\u060C' || cp == '\u061B' || cp == '\u061F';
            if (Character.isWhitespace(cp) || !ts.contains(cp)) {
                // فاصله (یا نمادِ ناشناخته) → یک فاصله‌ی تکی
                if (body.length() > 0 && body.charAt(body.length() - 1) != ' ') body.append(' ');
                continue;
            }
            if (cp == ' ') {
                if (body.length() > 0 && body.charAt(body.length() - 1) != ' ') body.append(' ');
                continue;
            }
            if (isPunct && body.length() > 0 && body.charAt(body.length() - 1) == ' ') {
                body.setLength(body.length() - 1);   // «کەس .» → «کەس.»
            }
            if (!isPunct && cp != '"' && cp != '_' && cp != '^' && cp != '$') hasLetter = true;
            body.appendCodePoint(cp);
        }
        if (!hasLetter) return "";
        while (body.length() > 0 && body.charAt(body.length() - 1) == ' ') body.setLength(body.length() - 1);
        if (body.length() == 0) return "";
        char last = body.charAt(body.length() - 1);
        if (last != '.' && last != '!' && last != '\u061F' && last != '\u060C'
                && last != '\u061B' && last != ':' && ts.contains((int) '.')) {
            body.append('.');   // پایانِ جمله — مدل با نقطه طبیعی‌تر تمام می‌کند
        }

        boolean pad = ts.contains((int) PAD.charAt(0));
        StringBuilder sb = new StringBuilder(body.length() * 2 + 4);
        if (ts.contains((int) BOS.charAt(0))) sb.append(BOS);
        for (int i = 0; i < body.length(); ) {
            int cp = body.codePointAt(i);
            i += Character.charCount(cp);
            sb.appendCodePoint(cp);
            if (pad) sb.append(PAD);
        }
        if (ts.contains((int) EOS.charAt(0))) sb.append(EOS);
        return sb.toString();
    }

    // ======================= یکسان‌سازی حروف =======================
    private static String mapChars(String s) {
        StringBuilder sb = new StringBuilder(s.length() + 8);
        for (int i = 0; i < s.length(); i++) {
            char c = s.charAt(i);
            if (c >= '\u0660' && c <= '\u0669') { sb.append((char) ('0' + (c - '\u0660'))); continue; }
            if (c >= '\u06F0' && c <= '\u06F9') { sb.append((char) ('0' + (c - '\u06F0'))); continue; }
            if (c >= '\u064B' && c <= '\u065F') continue;   // اعراب (حتی «ٔ»؛ بعد از NFD دوباره برای «ئ» ساخته می‌شود)
            switch (c) {
                case '\u0670': case '\u0640': break;                        // الفِ خنجری، کشیده
                case '\u200C': case '\u200D': case '\u200E': case '\u200F': break;
                case '\u0643': sb.append('\u06A9'); break;                  // ك → ک
                case '\u0649': case '\u064A': sb.append('\u06CC'); break;   // ى ي → ی
                case '\u06BE': case '\u06C1': sb.append('\u0647'); break;   // ھ ہ → ه
                case '\u0629': case '\u06C0': sb.append('\u06D5'); break;   // ة ۀ → ە
                case ',': sb.append('\u060C'); break;
                case ';': sb.append('\u061B'); break;
                case '?': sb.append('\u061F'); break;
                case '\u2026': sb.append('.'); break;
                case '%': case '\u066A': sb.append(" \u0644\u06D5 \u0633\u06D5\u062F "); break;   // % → «لە سەد»
                case '\u066B': sb.append('.'); break;
                case '\u066C': break;                                       // جداکننده‌ی هزارگان
                default: sb.append(c);
            }
        }
        return sb.toString();
    }

    // ======================= اعداد → حروف (سورانی) =======================
    private static final Pattern NUM = Pattern.compile("(\\d+)(?:\\.(\\d+))?");

    private static final String[] ONES = {
            "\u0633\u0641\u0631", "\u06CC\u06D5\u06A9", "\u062F\u0648\u0648", "\u0633\u06CE",
            "\u0686\u0648\u0627\u0631", "\u067E\u06CE\u0646\u062C", "\u0634\u06D5\u0634",
            "\u062D\u06D5\u0648\u062A", "\u0647\u06D5\u0634\u062A", "\u0646\u06C6",
            "\u062F\u06D5", "\u06CC\u0627\u0632\u062F\u06D5", "\u062F\u0648\u0627\u0632\u062F\u06D5",
            "\u0633\u06CC\u0627\u0632\u062F\u06D5", "\u0686\u0648\u0627\u0631\u062F\u06D5",
            "\u067E\u0627\u0632\u062F\u06D5", "\u0634\u0627\u0632\u062F\u06D5",
            "\u062D\u06D5\u06A4\u062F\u06D5", "\u0647\u06D5\u0698\u062F\u06D5", "\u0646\u06C6\u0632\u062F\u06D5"
    };
    private static final String[] TENS = {
            "", "", "\u0628\u06CC\u0633\u062A", "\u0633\u06CC", "\u0686\u06D5\u0644",
            "\u067E\u06D5\u0646\u062C\u0627", "\u0634\u06D5\u0633\u062A",
            "\u062D\u06D5\u0641\u062A\u0627", "\u0647\u06D5\u0634\u062A\u0627", "\u0646\u06D5\u0648\u06D5\u062F"
    };
    private static final String SAD = "\u0633\u06D5\u062F";                       // سەد
    private static final String HEZAR = "\u0647\u06D5\u0632\u0627\u0631";         // هەزار
    private static final String MILYON = "\u0645\u0644\u06CC\u06C6\u0646";        // ملیۆن
    private static final String MILYAR = "\u0645\u0644\u06CC\u0627\u0631";        // ملیار
    private static final String AND = " \u0648 ";                                 // « و »
    private static final String POINT = " \u062E\u0627\u06B5 ";                   // «خاڵ»

    private static String numbersToWords(String s) {
        Matcher m = NUM.matcher(s);
        StringBuffer out = new StringBuffer();
        while (m.find()) {
            String ip = m.group(1), fp = m.group(2);
            StringBuilder w = new StringBuilder(intWords(ip));
            if (fp != null) {
                w.append(POINT.trim());
                for (int i = 0; i < fp.length(); i++) w.append(' ').append(ONES[fp.charAt(i) - '0']);
            }
            m.appendReplacement(out, Matcher.quoteReplacement(" " + w + " "));
        }
        m.appendTail(out);
        return out.toString();
    }

    private static String intWords(String d) {
        if (d.length() > 12 || (d.length() > 1 && d.charAt(0) == '0')) return digitByDigit(d);
        try {
            return longWords(Long.parseLong(d));
        } catch (Throwable t) {
            return digitByDigit(d);
        }
    }

    private static String digitByDigit(String d) {
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < d.length(); i++) {
            if (i > 0) sb.append(' ');
            sb.append(ONES[d.charAt(i) - '0']);
        }
        return sb.toString();
    }

    private static String below1000(int n) {
        List<String> p = new ArrayList<>();
        int h = n / 100, r = n % 100;
        if (h > 0) p.add(h == 1 ? SAD : ONES[h] + SAD);
        if (r > 0) {
            if (r < 20) p.add(ONES[r]);
            else if (r % 10 == 0) p.add(TENS[r / 10]);
            else p.add(TENS[r / 10] + AND + ONES[r % 10]);
        }
        return join(p);
    }

    private static String longWords(long n) {
        if (n == 0) return ONES[0];
        List<String> p = new ArrayList<>();
        long bil = n / 1_000_000_000L; n %= 1_000_000_000L;
        long mil = n / 1_000_000L;     n %= 1_000_000L;
        long th = n / 1000L;
        long rest = n % 1000L;
        if (bil > 0) p.add(below1000((int) bil) + " " + MILYAR);
        if (mil > 0) p.add(below1000((int) mil) + " " + MILYON);
        if (th > 0) p.add(th == 1 ? HEZAR : below1000((int) th) + " " + HEZAR);
        if (rest > 0) p.add(below1000((int) rest));
        return join(p);
    }

    private static String join(List<String> p) {
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < p.size(); i++) {
            if (i > 0) sb.append(AND);
            sb.append(p.get(i));
        }
        return sb.toString();
    }
}
