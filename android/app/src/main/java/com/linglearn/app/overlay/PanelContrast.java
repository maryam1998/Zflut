package com.linglearn.app.overlay;

import android.graphics.Color;
import android.graphics.drawable.ColorDrawable;
import android.graphics.drawable.Drawable;
import android.graphics.drawable.GradientDrawable;
import android.view.View;
import android.view.ViewGroup;
import android.view.ViewParent;
import android.view.ViewTreeObserver;
import android.widget.TextView;

import java.util.WeakHashMap;
import java.util.function.IntSupplier;

/**
 * 🎨 کادرِ شناورِ «روشن»: متن و آیکون‌های روشن (سفید/طلایی) تیره می‌شوند تا خوانا بمانند؛
 * رنگِ انتخابیِ کاربر دست نمی‌خورد. با برگشت به رنگِ تیره، رنگ‌های اصلی برمی‌گردند.
 */
final class PanelContrast {

    private static final int INK = 0x16202F;

    /** هر View: {رنگِ اصلی، رنگی که ما گذاشتیم}. */
    private static final WeakHashMap<TextView, int[]> TEXT = new WeakHashMap<>();
    private static final WeakHashMap<TextView, int[]> HINT = new WeakHashMap<>();

    private PanelContrast() {}

    static void watch(final View root, final IntSupplier panelRgb) {
        root.addOnAttachStateChangeListener(new View.OnAttachStateChangeListener() {
            private final ViewTreeObserver.OnPreDrawListener l = () -> {
                walk(root, root, lum(panelRgb.getAsInt()) > 0.5f);
                return true;
            };
            @Override public void onViewAttachedToWindow(View v) { v.getViewTreeObserver().addOnPreDrawListener(l); }
            @Override public void onViewDetachedFromWindow(View v) { v.getViewTreeObserver().removeOnPreDrawListener(l); }
        });
    }

    private static float lum(int c) {
        return (0.2126f * Color.red(c) + 0.7152f * Color.green(c) + 0.0722f * Color.blue(c)) / 255f;
    }

    private static void walk(View v, View root, boolean light) {
        if (v instanceof TextView) {
            TextView t = (TextView) v;
            boolean adapt = light && !onDarkFill(t, root);
            int cur = t.getCurrentTextColor();
            int next = pick(TEXT, t, cur, adapt);
            if (next != cur) t.setTextColor(next);
            int hint = t.getCurrentHintTextColor();
            int nextHint = pick(HINT, t, hint, adapt);
            if (nextHint != hint) t.setHintTextColor(nextHint);
        }
        if (v instanceof ViewGroup) {
            ViewGroup g = (ViewGroup) v;
            for (int i = 0; i < g.getChildCount(); i++) walk(g.getChildAt(i), root, light);
        }
    }

    private static int pick(WeakHashMap<TextView, int[]> map, TextView t, int cur, boolean adapt) {
        int[] s = map.get(t);
        if (s != null && s[1] != cur) { map.remove(t); s = null; }     // خودِ برنامه رنگ را عوض کرده
        int orig = s != null ? s[0] : cur;
        if (!adapt || lum(orig) <= 0.45f) {
            map.remove(t);
            return orig;
        }
        int dark = darken(orig);
        map.put(t, new int[]{orig, dark});
        return dark;
    }

    /** سفید/خاکستری ← جوهری؛ رنگی (طلایی و…) ← همان رنگ، تیره‌تر. شفافیت حفظ می‌شود. */
    private static int darken(int c) {
        float[] hsv = new float[3];
        Color.colorToHSV(c, hsv);
        int a = Color.alpha(c);
        if (hsv[1] < 0.3f) return (a << 24) | INK;
        float k = 0.3f / lum(c);
        return Color.argb(a, Math.round(Color.red(c) * k), Math.round(Color.green(c) * k), Math.round(Color.blue(c) * k));
    }

    /** دکمه‌ای که خودش زمینه‌ی تیره‌ی پررنگ دارد، متنِ سفیدش می‌ماند. */
    private static boolean onDarkFill(View v, View root) {
        while (v != null && v != root) {
            Drawable d = v.getBackground();
            Integer fill = null;
            if (d instanceof ColorDrawable) fill = ((ColorDrawable) d).getColor();
            else if (d instanceof GradientDrawable && ((GradientDrawable) d).getColor() != null)
                fill = ((GradientDrawable) d).getColor().getDefaultColor();
            if (fill != null && Color.alpha(fill) >= 150) return lum(fill) < 0.45f;
            ViewParent p = v.getParent();
            v = p instanceof View ? (View) p : null;
        }
        return false;
    }
}
