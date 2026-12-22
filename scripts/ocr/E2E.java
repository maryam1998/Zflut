import com.linglearn.app.overlay.ocr.ModelStore;
import com.linglearn.app.overlay.ocr.OcrCore;

import javax.imageio.ImageIO;
import java.awt.image.BufferedImage;
import java.io.File;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.util.Arrays;
import java.util.List;

/** fetch <dir> = دانلود و تأییدِ SHA-256 با همان کدِ اپ | eval <models> <images> = CER و سرعت با مدلِ واقعی. */
public class E2E {
    public static void main(String[] args) throws Exception {
        ModelStore store = new ModelStore(new File(args[1]), "");
        if (args[0].equals("fetch")) {
            for (ModelStore.Group g : ModelStore.Group.values()) {
                store.download(g, null);
                System.out.println("OK " + g);
            }
            return;
        }
        System.out.println("| image | CER | ms | output |\n|---|---|---|---|");
        for (ModelStore.Group g : ModelStore.Group.values()) {
            try (OcrCore core = new OcrCore(store.file(g.files[0]), store.file(g.files[1]), store.file(g.files[2]))) {
                File[] files = new File(args[2]).listFiles((d, n) -> n.matches("(?i).*\\.(png|jpe?g)"));
                Arrays.sort(files);
                double sum = 0;
                int count = 0, special = 0, specialOk = 0;
                for (File f : files) {
                    String lang = f.getName().split("-")[0];
                    if (ModelStore.Group.of(lang) != g) continue;
                    BufferedImage im = ImageIO.read(f);
                    int w = im.getWidth(), h = im.getHeight();
                    int[] px = im.getRGB(0, 0, w, h, null, 0, w);
                    long t = System.nanoTime();
                    List<OcrCore.Line> lines = core.read(px, w, h);
                    long ms = (System.nanoTime() - t) / 1_000_000;
                    StringBuilder got = new StringBuilder();
                    for (OcrCore.Line l : lines) got.append(l.text()).append(' ');
                    File txt = new File(f.getPath().replaceAll("\\.[^.]+$", ".txt"));
                    String truth = new String(Files.readAllBytes(txt.toPath()), StandardCharsets.UTF_8);
                    double cer = Cer.cer(truth, got.toString());
                    sum += cer;
                    count++;
                    if (lang.equals("ckb")) for (char c : "ڕڵێۆەڤ".toCharArray()) {
                        int want = count(truth, c);
                        special += want;
                        specialOk += Math.min(want, count(got.toString(), c));
                    }
                    System.out.printf("| %s | %.1f%% | %d | %s |%n", f.getName(), 100 * cer, ms, got.toString().trim().replace("|", "\\|"));
                }
                if (count > 0) System.out.printf("| **%s mean (%d)** | **%.1f%%** | | |%n", g, count, 100 * sum / count);
                if (special > 0) System.out.printf("| **Sorani letters ڕڵێۆەڤ found** | %d / %d | | |%n", specialOk, special);
            }
        }
    }

    static int count(String s, char c) {
        int n = 0;
        for (int i = 0; i < s.length(); i++) if (s.charAt(i) == c) n++;
        return n;
    }
}
