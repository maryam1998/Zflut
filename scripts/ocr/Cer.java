import java.text.Normalizer;

/** CER واقعی = فاصله‌ی ویرایشیِ Levenshtein (روی code point) ÷ طولِ متنِ درست. فاصله و نشانه‌ها هم حساب‌اند. */
final class Cer {
    static double cer(String truth, String got) {
        int[] a = norm(truth), b = norm(got);
        if (a.length == 0) return b.length == 0 ? 0 : 1;
        int[] row = new int[b.length + 1];
        for (int j = 0; j <= b.length; j++) row[j] = j;
        for (int i = 1; i <= a.length; i++) {
            int diag = row[0];
            row[0] = i;
            for (int j = 1; j <= b.length; j++) {
                int old = row[j];
                row[j] = Math.min(Math.min(row[j] + 1, row[j - 1] + 1), diag + (a[i - 1] == b[j - 1] ? 0 : 1));
                diag = old;
            }
        }
        return (double) row[b.length] / a.length;
    }

    private static int[] norm(String s) {
        return Normalizer.normalize(s, Normalizer.Form.NFC).trim().replaceAll("\\s+", " ").codePoints().toArray();
    }
}
