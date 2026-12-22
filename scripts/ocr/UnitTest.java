import com.linglearn.app.overlay.ocr.ModelStore;
import com.linglearn.app.overlay.ocr.OcrMath;
import com.sun.net.httpserver.HttpServer;

import java.io.File;
import java.net.InetSocketAddress;
import java.nio.file.Files;
import java.security.MessageDigest;
import java.util.ArrayList;
import java.util.List;

public class UnitTest {
    static int failed, passed;
    static void eq(String name, Object want, Object got) {
        if (want.equals(got)) passed++;
        else { failed++; System.out.println("FAIL " + name + "\n  want: " + want + "\n  got:  " + got); }
    }

    static List<OcrMath.Ch> chars(String visual) {
        List<OcrMath.Ch> l = new ArrayList<>();
        int[] cp = visual.codePoints().toArray();
        for (int i = 0; i < cp.length; i++) l.add(new OcrMath.Ch(new String(Character.toChars(cp[i])), (i + .5f) / cp.length, 1));
        return l;
    }

    static String rev(String s) { return new StringBuilder(s).reverse().toString(); }

    static void bidi(String name, String logical, String visual) {
        eq(name, logical, OcrMath.text(OcrMath.toLogical(chars(visual))));
    }

    public static void main(String[] args) throws Exception {
        // ورودی = ترتیبِ دیده‌شده روی صفحه (چپ‌به‌راست)
        bidi("fa", "سلام دنیا", rev("سلام دنیا"));
        bidi("ckb", "ڕۆژ باش ڵێرە", rev("ڕۆژ باش ڵێرە"));
        bidi("fa+en", "من با WhatsApp کار می‌کنم", rev("کار می‌کنم") + " WhatsApp " + rev("من با"));
        bidi("fa+two en words", "گوشی Galaxy S24 خریدم", rev("خریدم") + " Galaxy S24 " + rev("گوشی"));
        bidi("fa digits", "ساعت ۱۸:۳۰ بیا", rev("بیا") + " ۱۸:۳۰ " + rev("ساعت"));
        bidi("percent", "تخفیف 50% امروز", rev("امروز") + " 50% " + rev("تخفیف"));
        bidi("parens", "متن (آزمایشی) است", rev("است") + " (" + rev("آزمایشی") + ") " + rev("متن"));
        bidi("en", "Hello world 123", "Hello world 123");
        bidi("en+fa", "The word سلام means hello", "The word " + rev("سلام") + " means hello");
        bidi("cjk", "今日は良い天気", "今日は良い天気");

        eq("dict", java.util.Arrays.asList("!", "'", "a", "\\"), OcrMath.parseDict(
                "PostProcess:\n  name: CTCLabelDecode\n  character_dict:\n  - '!'\n  - ''''\n  - a\n  - \\\n"));

        float[][] steps = {{9, 0, 0, 0}, {0, 9, 0, 0}, {0, 9, 0, 0}, {9, 0, 0, 0}, {0, 9, 0, 0}, {0, 0, 0, 9}, {0, 0, 9, 0}};
        eq("ctc", "aa b", OcrMath.text(OcrMath.ctc(steps, java.util.Arrays.asList("a", "b"))));

        float[][] map = new float[100][200];
        for (int y = 40; y < 60; y++) for (int x = 20; x < 180; x++) map[y][x] = 0.9f;
        List<OcrMath.Quad> q = OcrMath.boxes(map, 1, 1);
        eq("one box", 1, q.size());
        int[] b = q.get(0).bounds();
        eq("box unclipped", true, b[0] < 20 && b[2] > 180 && b[1] < 40 && b[3] > 60);

        float[][] tilted = new float[300][300];
        double ang = Math.toRadians(10);
        for (int y = 0; y < 300; y++) for (int x = 0; x < 300; x++) {
            double u = (x - 150) * Math.cos(ang) + (y - 150) * Math.sin(ang), v = -(x - 150) * Math.sin(ang) + (y - 150) * Math.cos(ang);
            if (Math.abs(u) < 100 && Math.abs(v) < 12) tilted[y][x] = 0.9f;
        }
        OcrMath.Quad t = OcrMath.boxes(tilted, 1, 1).get(0);
        eq("tilt angle", 10L, Math.round(Math.toDegrees(Math.atan2(t.uy, t.ux))));
        eq("tilt is horizontal", true, t.w > 3 * t.h);

        int[] img = {0x102030, 0x405060, 0x708090, 0xa0b0c0};
        eq("warp identity", java.util.Arrays.toString(img),
                java.util.Arrays.toString(OcrMath.warp(img, 2, 2, new OcrMath.Quad(1, 1, 1, 0, 2, 2), 2, 2)));

        eq("cer equal", 0.0, Cer.cer("سلام دنیا", "سلام دنیا"));
        eq("cer one of four", 0.25, Cer.cer("abcd", "abxd"));
        eq("cer can exceed 1", 2.0, Cer.cer("ab", "abcdef"));
        eq("cer reversed is bad", true, Cer.cer("سلام", rev("سلام")) > 0.4);

        download();
        System.out.println(passed + " passed, " + failed + " failed");
        if (failed > 0) System.exit(1);
    }

    static void download() throws Exception {
        byte[] data = new byte[300_000];
        new java.util.Random(1).nextBytes(data);
        StringBuilder sha = new StringBuilder();
        for (byte x : MessageDigest.getInstance("SHA-256").digest(data)) sha.append(String.format("%02x", x));
        final List<String> ranges = new ArrayList<>();
        HttpServer s = HttpServer.create(new InetSocketAddress("127.0.0.1", 0), 0);
        s.createContext("/", e -> {
            String range = e.getRequestHeaders().getFirst("Range");
            ranges.add(String.valueOf(range));
            String path = e.getRequestURI().getPath();
            int from = range == null ? 0 : Integer.parseInt(range.substring(6, range.length() - 1));
            if (path.startsWith("/missing")) { e.sendResponseHeaders(404, -1); e.close(); return; }
            byte[] body = data.clone();
            if (path.startsWith("/bad")) body[5] ^= 1;
            e.sendResponseHeaders(range == null ? 200 : 206, body.length - from);
            int n = path.startsWith("/cut") ? 100_000 : body.length - from;
            try { e.getResponseBody().write(body, from, n); e.getResponseBody().flush(); } catch (Exception ignored) { }
            e.close();
        });
        s.start();
        String base = "http://127.0.0.1:" + s.getAddress().getPort();
        File dir = Files.createTempDirectory("m").toFile();
        ModelStore.Spec spec = new ModelStore.Spec("m.bin", sha.toString(), data.length, "");
        java.lang.reflect.Method fetch = ModelStore.class.getDeclaredMethod("fetch", String.class, ModelStore.Spec.class, ModelStore.Progress.class);
        fetch.setAccessible(true);
        ModelStore store = new ModelStore(dir, "");
        eq("cut download fails", true, fails(fetch, store, base + "/cut", spec));
        eq("partial kept", true, new File(dir, "m.bin.part").length() > 0 && !new File(dir, "m.bin").exists());
        fetch.invoke(store, base + "/ok", spec, null);
        eq("resumed with Range", true, ranges.get(ranges.size() - 1).startsWith("bytes="));
        eq("final file", (long) data.length, new File(dir, "m.bin").length());
        new File(dir, "m.bin").delete();
        eq("bad sha rejected", true, fails(fetch, store, base + "/bad", spec));
        eq("bad sha removed", false, new File(dir, "m.bin").exists() || new File(dir, "m.bin.part").exists());
        eq("404", true, fails(fetch, store, base + "/missing", spec));
        s.stop(0);
    }

    static boolean fails(java.lang.reflect.Method m, Object o, String url, ModelStore.Spec s) throws Exception {
        try { m.invoke(o, url, s, null); return false; }
        catch (java.lang.reflect.InvocationTargetException e) { return e.getCause() instanceof java.io.IOException; }
    }
}
