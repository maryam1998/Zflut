package com.linglearn.app.overlay;

import android.animation.ValueAnimator;
import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.app.Service;
import android.content.ClipData;
import android.content.ClipboardManager;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.content.pm.ServiceInfo;
import android.content.res.Configuration;
import android.graphics.Bitmap;
import android.graphics.Canvas;
import android.graphics.Color;
import android.graphics.Paint;
import android.graphics.Path;
import android.graphics.PixelFormat;
import android.graphics.Rect;
import android.graphics.RectF;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.graphics.drawable.Icon;
import android.hardware.display.DisplayManager;
import android.hardware.display.VirtualDisplay;
import android.media.Image;
import android.media.ImageReader;
import android.media.projection.MediaProjection;
import android.media.projection.MediaProjectionManager;
import android.os.Build;
import android.os.Handler;
import android.os.IBinder;
import android.os.Looper;
import android.provider.Settings;
import android.text.Editable;
import android.text.InputType;
import android.text.TextWatcher;
import android.text.Layout;
import android.text.Spannable;
import android.text.SpannableString;
import android.text.style.BackgroundColorSpan;
import android.text.Spanned;
import android.text.TextUtils;
import android.util.DisplayMetrics;
import android.util.Log;
import android.util.TypedValue;
import android.widget.EditText;
import android.view.Display;
import android.view.Gravity;
import android.view.ContextThemeWrapper;
import android.view.KeyEvent;
import android.view.inputmethod.InputMethodManager;
import android.view.HapticFeedbackConstants;
import android.view.MotionEvent;
import android.view.View;
import android.view.ViewConfiguration;
import android.view.ViewGroup;
import android.view.WindowManager;
import android.widget.FrameLayout;
import android.widget.HorizontalScrollView;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.SeekBar;
import android.widget.TextView;
import android.widget.Toast;

import com.google.mlkit.vision.text.TextRecognition;
import com.google.mlkit.vision.text.TextRecognizer;
import com.google.mlkit.vision.text.devanagari.DevanagariTextRecognizerOptions;
import com.google.mlkit.vision.text.latin.TextRecognizerOptions;

import org.json.JSONObject;

import java.nio.ByteBuffer;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.HashSet;
import java.util.List;
import java.util.Locale;
import java.util.Set;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.TimeUnit;

import okhttp3.OkHttpClient;

/**
 * 🔍 حبابِ ذره‌بین: یک ذره‌بینِ حلقه‌ای که کاربر روی متنِ هر اپی می‌کشد و رها می‌کند.
 * رها که شد: از صفحه عکس گرفته می‌شود (MediaProjection)، متنِ زیرِ ذره‌بین با ML Kit خوانده (OCR)،
 * هایلایت می‌شود و ترجمه‌اش به همه‌ی زبان‌های انتخابی در یک کادر می‌آید.
 * ضربه روی یک لغت (یا کشیدنِ انگشت روی چند لغت) کادرِ «ذخیره برای داستان بعدی / گرامر / لایتنر» را باز می‌کند.
 * خروج: ذره‌بین را بکش روی ✕ی پایینِ صفحه (مثلِ حبابِ ترجمه‌ی زنده) یا «بستن» در اعلان.
 *
 * کادرِ ترجمه مثلِ کادرِ ترجمه‌ی زنده: 🌐 تغییرِ زبان · Aa نوعِ فونت · A−/A+ اندازه‌ی متن ·
 * نوارِ دستگیره (کشیدنِ عمودی = ارتفاع، افقی = جابه‌جایی) · کشیدنِ سربرگ = جابه‌جایی (رها روی ✕ = بستنِ کادر).
 *
 * زبان‌ها از همان SharedPreferencesِ حبابِ ترجمه‌ی زنده خوانده می‌شود
 * (source = «زبان صدا»، targets = زبان‌های مقصد).
 */
public class MagnifierService extends Service {

    private static final String TAG = "MagnifierService";
    public static final String ACTION_START = "com.linglearn.app.overlay.MAG_START";
    public static final String ACTION_STOP = "com.linglearn.app.overlay.MAG_STOP";
    public static final String EXTRA_RESULT_CODE = "resultCode";
    public static final String EXTRA_DATA = "data";
    /** true = از مجوزِ ضبطِ مشترک با ترجمه‌ی زنده (ProjectionHolder) استفاده کن؛ پنجره‌ی اندروید لازم نیست. */
    public static final String EXTRA_REUSE = "reuse";

    static volatile boolean running = false;

    /** ✂️ نمایشِ کادر برای متنِ انتخاب‌شده (بدونِ ذره‌بین و بدونِ مجوزِ ضبطِ صفحه). */
    static final String ACTION_SHOW_TEXT = "com.linglearn.app.overlay.MAG_SHOW_TEXT";
    static final String EXTRA_TEXT = "text";
    static final String EXTRA_SRC = "src";

    private static final String PREFS = "bubble_prefs";   // همان فایلِ تنظیماتِ BubbleService
    private static final String CHANNEL_ID = "magnifier_channel";
    private static final int NOTIF_ID = 4720;
    private static final int COLOR_INK = Color.parseColor("#1C2541");
    private static final int COLOR_GOLD = Color.parseColor("#C9A227");
    private static final int COLOR_REC = Color.parseColor("#E53935");
    private static final Set<String> LATIN = new HashSet<>(Arrays.asList(
            "en", "de", "fr", "es", "it", "pt", "nl", "tr"));

    // اندازه‌ی ذره‌بین (dp): هم‌اندازه‌ی حبابِ ترجمه‌ی زنده (60)؛ مرکزِ شیشه در (26,26) با شعاعِ 20
    private static final float LENS_SIZE = 60f, LENS_C = 26f, LENS_R = 14f;

    private final Handler main = new Handler(Looper.getMainLooper());
    private final ExecutorService worker = Executors.newSingleThreadExecutor();
    private final OkHttpClient http = new OkHttpClient.Builder()
            .connectTimeout(8, TimeUnit.SECONDS)
            .readTimeout(12, TimeUnit.SECONDS)
            .build();

    private WindowManager wm;
    private MediaProjection projection;
    private boolean projectionRetained = false;
    private boolean projectionLost = false;
    private final Runnable projectionStopListener = () -> main.post(() -> onProjectionLost());
    private VirtualDisplay vd;
    private ImageReader reader;
    private int capW, capH, dpiVal;
    private final Object frameLock = new Object();
    private Image lastImage;

    private LensView lens;
    private WindowManager.LayoutParams lensLp;
    private CloseTargetView closeView;
    private boolean overTarget = false;
    private boolean lensMode = false;      // true = حلقه‌ی شفاف (موقعِ کشیدن/رها)؛ false = حبابِ کنارِ صفحه
    private boolean docked = true;
    private ValueAnimator dockAnim;
    private final Runnable dockRun = () -> dockLens();
    private boolean busy = false;

    private TextRecognizer latinRec, devaRec;
    private PaddleOcr paddle;

    private PaddleOcr paddle() {
        if (paddle == null) paddle = new PaddleOcr(this);
        return paddle;
    }

    // انتخابِ فعلی
    private static final class ElemInfo {
        final Rect r; String t;
        ElemInfo(Rect r, String t) { this.r = r; this.t = t; }
    }
    private SelView selView;
    private WindowManager.LayoutParams selLp;
    private LinearLayout popup;
    private WindowManager.LayoutParams popupLp;
    private RectF selBox;
    private String selSrc = "en", selOrig = "", cardLang = "en";

    // ↧ گسترشِ انتخاب: از ابتدای متنِ انتخاب‌شده تا هرجا که ذره‌بین را رها کنی (کادرِ زرد + ترجمه‌ی کلِ محدوده)
    // (خودکار: ذره‌بین را روی ابتدای متن نگه دار؛ بعد بدونِ بلند کردنِ انگشت تا انتها بکش)
    private boolean extendMode = false;
    private Rect extendAnchor;
    private Rect dwellRect;                     // متنِ زیرِ ذره‌بین که چند لحظه ثابت مانده
    private long dwellSince = 0;
    private volatile boolean previewA11y = false;
    private static final long DWELL_MS = 600;
    private boolean extendA11y = false;         // انتخابِ اول از متنِ دسترس‌پذیری (فارسی/عربی) آمده بود
    private boolean selFromA11y = false, pendingA11y = false;

    // کادرِ سورمه‌ای (هم‌سبکِ پنلِ حبابِ ترجمه‌ی زنده)
    private static final int REPEAT_INF = -1;                 // همان مقدارِ حبابِ ترجمه‌ی زنده
    private LinearLayout rowsBox, wordCard, wordRows, opacityRow;
    private LinearLayout langRow, fontRow;
    private ReadLangChips readChips;
    private TextView tvLangPill, tvFontBtn;
    private SeekBar opacityBar;
    private MaxHScroll bodyScroll;
    private OverlayFonts fonts;
    private final ArrayList<TextView> langChips = new ArrayList<>();
    private final ArrayList<TextView> appFontChips = new ArrayList<>();
    private float popupHFrac = POPUP_H_DEFAULT;      // ارتفاعِ بخشِ متن (کسری از ارتفاعِ صفحه)
    private boolean popupFree = false;               // کاربر کادر را جابه‌جا کرده → دیگر چسبیده به متن نیست
    private int popupFreeX = 0, popupFreeY = 0;
    private boolean popupHot = false;                // کادر الان روی ✕ی بستن است
    private int langSeq = 0;
    private WindowManager.LayoutParams closeLp;
    private static final float POPUP_H_MIN = 0.12f, POPUP_H_MAX = 0.85f, POPUP_H_DEFAULT = 0.35f;
    private TextView cardTerm, termSpeak, wordTerm, wordSpeak, tvRepeat;
    private TextView cardBtnStory, cardBtnGrammar, cardBtnLeitner;
    private GradientDrawable popupBg;
    private float panelAlpha = 1f;
    private String cardWord = "", cardMeaning = "", cardMeaningLang = "fa";
    private boolean cardStoryDone, cardGrammarDone, cardLeitnerDone;
    private int cardSeq = 0;
    private final ArrayList<String[]> wholeResults = new ArrayList<>();   // ترجمه‌ی کلِ متن: {کدِ زبان، متن}
    private TextView speakingBtn;
    private int speakTok = 0;

    // ───────────────────────── چرخه‌ی عمر ─────────────────────────

    @Override public IBinder onBind(Intent intent) { return null; }

    @Override
    public int onStartCommand(Intent intent, int flags, int startId) {
        String action = intent != null ? intent.getAction() : null;
        if (ACTION_SHOW_TEXT.equals(action)) {
            showText(intent.getStringExtra(EXTRA_TEXT), intent.getStringExtra(EXTRA_SRC));
            return START_NOT_STICKY;
        }
        if (ACTION_STOP.equals(action) || !ACTION_START.equals(action)) {
            stopSelf();
            return START_NOT_STICKY;
        }
        try {
            // ⚠ حتماً قبل از هر return: اندروید بعد از startForegroundService انتظار دارد در چند ثانیه startForeground صدا زده شود،
            // وگرنه برنامه کرش می‌کند و ذره‌بین ناگهان از صفحه می‌پرد (مثلاً وقتی سرویس از قبل روشن بود).
            startForeground(NOTIF_ID, buildNotification(), ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PROJECTION);
        } catch (SecurityException se) {
            // مجوزِ ضبطِ مشترک دیگر معتبر نیست → یک بار پنجره‌ی اندروید را نشان بده
            Log.w(TAG, "projection FGS refused, asking again", se);
            askProjectionAgain();
            return START_NOT_STICKY;
        }
        if (running) {
            // ذره‌بین از قبل روی صفحه است. اگر مجوزِ ضبط قطع شده بود و کاربر دوباره اجازه داد، همان‌جا وصل می‌شود.
            if (projectionLost) {
                try {
                    setupProjection(intent);
                    projectionLost = false;
                    toast(msg("ذره‌بین دوباره آماده است", "Magnifier is ready again"));
                } catch (Exception e) {
                    Log.w(TAG, "re-attach failed", e);
                }
            }
            return START_NOT_STICKY;
        }
        if (!Settings.canDrawOverlays(this)) {
            toast(msg("مجوز نمایش روی برنامه‌های دیگر داده نشده", "Overlay permission is not granted"));
            stopSelf();
            return START_NOT_STICKY;
        }
        try {
            wm = (WindowManager) getSystemService(WINDOW_SERVICE);
            setupProjection(intent);
            addLens();
            running = true;
            toast(msg("ذره‌بین را روی متن بکشید و رها کنید",
                    "Drag the magnifier over a text and release"));
        } catch (Exception e) {
            Log.e(TAG, "start failed", e);
            if (!"projection expired".equals(e.getMessage())) toast("⚠ " + e.getMessage());
            stopSelf();
        }
        return START_NOT_STICKY;
    }

    private void showText(String text, String src) {
        if (!running) {                                          // فقط کادر: سرویس بدونِ ضبطِ صفحه
            try {
                if (Build.VERSION.SDK_INT >= 34) {
                    startForeground(NOTIF_ID, buildNotification(), ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE);
                } else {
                    startForeground(NOTIF_ID, buildNotification());
                }
            } catch (Exception e) {
                Log.w(TAG, "panel-only start failed", e);
                stopSelf();
                return;
            }
            wm = (WindowManager) getSystemService(WINDOW_SERVICE);
            DisplayMetrics dm = realMetrics();
            capW = dm.widthPixels; capH = dm.heightPixels; dpiVal = dm.densityDpi;
            createCloseTarget();
        }
        if (text == null || text.trim().isEmpty() || src == null) { stopIfIdle(); return; }
        closeCompose();
        ArrayList<String[]> wait = new ArrayList<>();
        for (String t : targets(src)) wait.add(new String[]{t, "\u2026"});
        RectF anchor = new RectF(capW / 2f - 1, capH * 0.18f, capW / 2f + 1, capH * 0.18f);
        showSelection(anchor, null, text, src, wait);
        retranslateAll();
    }

    /** حالتِ «فقط کادر»: وقتی کادر و نوشتن هر دو بسته شدند، سرویس خاموش شود. */
    private void stopIfIdle() {
        main.post(() -> { if (!running && popup == null && composeBox == null) stopSelf(); });
    }

    @Override
    public void onDestroy() {
        running = false;
        main.removeCallbacksAndMessages(null);
        if (dockAnim != null) dockAnim.cancel();
        closeCompose();
        clearSelection();
        hideHilite();
        try { if (closeView != null) wm.removeViewImmediate(closeView); } catch (Exception ignored) {}
        closeView = null;
        try { if (lens != null) wm.removeViewImmediate(lens); } catch (Exception ignored) {}
        lens = null;
        synchronized (frameLock) {
            if (lastImage != null) { try { lastImage.close(); } catch (Exception ignored) {} lastImage = null; }
        }
        // VirtualDisplay و مجوزِ ضبط با ترجمه‌ی زنده مشترک‌اند: فقط خروجی‌اش را قطع می‌کنیم و سهمِ خودمان را برمی‌گردانیم
        // (آخرین مصرف‌کننده که برود، مجوز و VirtualDisplay خودکار آزاد می‌شوند).
        try { if (vd != null) vd.setSurface(null); } catch (Exception ignored) {}
        try { if (reader != null) reader.close(); } catch (Exception ignored) {}
        ProjectionHolder.removeStopListener(projectionStopListener);
        if (projectionRetained) { projectionRetained = false; ProjectionHolder.release(); }
        try { if (latinRec != null) latinRec.close(); } catch (Exception ignored) {}
        try { if (devaRec != null) devaRec.close(); } catch (Exception ignored) {}
        if (paddle != null) paddle.close();
        worker.shutdownNow();
        trPool.shutdownNow();
        super.onDestroy();
    }

    @Override
    public void onConfigurationChanged(Configuration newConfig) {
        super.onConfigurationChanged(newConfig);
        if (vd == null) {
            DisplayMetrics m = realMetrics();
            capW = m.widthPixels; capH = m.heightPixels;
            return;
        }
        try {
            DisplayMetrics dm = realMetrics();
            if (dm.widthPixels == capW && dm.heightPixels == capH) return;
            closeCompose();
            clearSelection();
            synchronized (frameLock) {
                if (lastImage != null) { try { lastImage.close(); } catch (Exception ignored) {} lastImage = null; }
            }
            ImageReader old = reader;
            capW = dm.widthPixels; capH = dm.heightPixels; dpiVal = dm.densityDpi;
            reader = newReader(capW, capH);
            vd.resize(capW, capH, dpiVal);
            vd.setSurface(reader.getSurface());
            if (old != null) old.close();
            clampLens();
        } catch (Exception e) {
            Log.e(TAG, "rotate failed", e);
        }
    }

    private Notification buildNotification() {
        NotificationManager nm = getSystemService(NotificationManager.class);
        if (nm.getNotificationChannel(CHANNEL_ID) == null) {
            nm.createNotificationChannel(new NotificationChannel(
                    CHANNEL_ID, "Magnifier bubble", NotificationManager.IMPORTANCE_LOW));
        }
        Intent stop = new Intent(this, MagnifierService.class).setAction(ACTION_STOP);
        PendingIntent pi = PendingIntent.getService(this, 1, stop,
                PendingIntent.FLAG_IMMUTABLE | PendingIntent.FLAG_UPDATE_CURRENT);
        Notification.Action close = new Notification.Action.Builder(
                Icon.createWithResource(this, android.R.drawable.ic_menu_close_clear_cancel),
                msg("بستن", "Close"), pi).build();
        return new Notification.Builder(this, CHANNEL_ID)
                .setSmallIcon(android.R.drawable.ic_menu_search)
                .setContentTitle("AllLingOne")
                .setContentText(msg("ذره‌بین فعال است", "Magnifier is active"))
                .setOngoing(true)
                .addAction(close)
                .build();
    }

    // ───────────────────────── عکس‌گرفتن از صفحه ─────────────────────────

    @SuppressWarnings("deprecation")
    private DisplayMetrics realMetrics() {
        DisplayMetrics dm = new DisplayMetrics();
        DisplayManager dmg = (DisplayManager) getSystemService(DISPLAY_SERVICE);
        Display d = dmg.getDisplay(Display.DEFAULT_DISPLAY);
        d.getRealMetrics(dm);
        return dm;
    }

    /**
     * مجوزِ ضبطِ صفحه از بیرون قطع شد (قفل‌شدنِ صفحه، دکمه‌ی توقفِ نوارِ وضعیت، سیستم…).
     * قبلاً همین‌جا سرویس بسته می‌شد و ذره‌بین «ناگهان» غیب می‌شد. حالا ذره‌بین روی صفحه می‌ماند و
     * وقتی کاربر دوباره آن را رها کرد، یک بار اجازه گرفته می‌شود.
     */
    private void onProjectionLost() {
        if (projectionLost || !running) return;
        projectionLost = true;
        projectionRetained = false;                     // ProjectionHolder خودش شمارنده را صفر کرده
        ProjectionHolder.removeStopListener(projectionStopListener);
        busy = false;
        if (lens != null) lens.setBusy(false);
        clearSelection();
        synchronized (frameLock) {
            if (lastImage != null) { try { lastImage.close(); } catch (Exception ignored) {} lastImage = null; }
        }
        try { if (reader != null) reader.close(); } catch (Exception ignored) {}
        reader = null; vd = null; projection = null;
        toast(msg("دسترسی ضبط صفحه قطع شد؛ ذره‌بین را رها کنید تا دوباره اجازه بگیرد",
                "Screen access ended — release the magnifier to allow it again"));
    }

    private void requestProjectionAgain() {
        try {
            startActivity(new Intent(this, ProjectionActivity.class)
                    .putExtra(ProjectionActivity.EXTRA_MAGNIFIER, true)
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK));
        } catch (Exception e) { Log.e(TAG, "cannot launch ProjectionActivity", e); }
    }

    private void askProjectionAgain() {
        try {
            startActivity(new Intent(this, ProjectionActivity.class)
                    .putExtra(ProjectionActivity.EXTRA_MAGNIFIER, true)
                    .putExtra(ProjectionActivity.EXTRA_FORCE, true)
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK));
        } catch (Exception e) { Log.e(TAG, "cannot launch ProjectionActivity", e); }
        stopSelf();
    }

    @SuppressWarnings("deprecation")
    private void setupProjection(Intent intent) {
        int rc = intent.getIntExtra(EXTRA_RESULT_CODE, 0);
        Intent data = intent.getBooleanExtra(EXTRA_REUSE, false) ? null
                : (Build.VERSION.SDK_INT >= 33
                    ? intent.getParcelableExtra(EXTRA_DATA, Intent.class)
                    : (Intent) intent.getParcelableExtra(EXTRA_DATA));
        // مجوزِ مشترک با ترجمه‌ی زنده: اگر زنده است همان، وگرنه از نتیجه‌ی پنجره‌ی اندروید
        projection = ProjectionHolder.obtain(this, rc, data);
        if (projection == null) {
            if (data == null) { askProjectionAgain(); throw new IllegalStateException("projection expired"); }
            throw new IllegalStateException("projection unavailable");
        }
        ProjectionHolder.retain();
        projectionRetained = true;
        ProjectionHolder.addStopListener(projectionStopListener);
        DisplayMetrics dm = realMetrics();
        capW = dm.widthPixels; capH = dm.heightPixels; dpiVal = dm.densityDpi;
        reader = newReader(capW, capH);
        vd = ProjectionHolder.display();
        if (vd == null) {
            vd = projection.createVirtualDisplay("lingo-magnifier", capW, capH, dpiVal,
                    DisplayManager.VIRTUAL_DISPLAY_FLAG_AUTO_MIRROR, reader.getSurface(), null, main);
            ProjectionHolder.setDisplay(vd);
        } else {
            // اندروید ۱۴+: برای هر مجوز فقط یک VirtualDisplay؛ همان را با اندازه/خروجیِ تازه دوباره استفاده می‌کنیم
            vd.resize(capW, capH, dpiVal);
            vd.setSurface(reader.getSurface());
        }
    }

    private ImageReader newReader(int w, int h) {
        ImageReader r = ImageReader.newInstance(w, h, PixelFormat.RGBA_8888, 3);
        r.setOnImageAvailableListener(rd -> {
            Image im = null;
            try { im = rd.acquireLatestImage(); } catch (Exception ignored) {}
            if (im == null) return;
            synchronized (frameLock) {
                if (lastImage != null) { try { lastImage.close(); } catch (Exception ignored) {} }
                lastImage = im;
            }
        }, main);
        return r;
    }

    /** آخرین فریمِ صفحه به‌شکل Bitmap (null اگه هنوز فریمی نیومده). */
    private Bitmap frameBitmap() {
        synchronized (frameLock) {
            if (lastImage == null) return null;
            try {
                Image.Plane p = lastImage.getPlanes()[0];
                ByteBuffer buf = p.getBuffer();
                int ps = p.getPixelStride(), rs = p.getRowStride();
                int w = lastImage.getWidth(), h = lastImage.getHeight();
                Bitmap full = Bitmap.createBitmap(rs / ps, h, Bitmap.Config.ARGB_8888);
                buf.rewind();
                full.copyPixelsFromBuffer(buf);
                if (full.getWidth() == w) return full;
                Bitmap crop = Bitmap.createBitmap(full, 0, 0, w, h);
                full.recycle();
                return crop;
            } catch (Throwable e) {
                Log.e(TAG, "frame failed", e);
                return null;
            }
        }
    }

    // ───────────────────────── ذره‌بین (کشیدن / رها کردن) ─────────────────────────

    private void addLens() {
        createCloseTarget();
        lens = new LensView(this);
        int size = dp(LENS_SIZE);
        lensLp = new WindowManager.LayoutParams(size, size,
                WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY,
                WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE | WindowManager.LayoutParams.FLAG_LAYOUT_NO_LIMITS
                        | WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
                PixelFormat.TRANSLUCENT);
        lensLp.gravity = Gravity.TOP | Gravity.START;
        // شروع: کنارِ راستِ صفحه، نیمه‌پنهان (مثلِ حبابِ ترجمه‌ی زنده)
        lensLp.x = capW - (int) (size * 0.58f);
        lensLp.y = (int) (capH * 0.42f);
        lens.setAlpha(0.62f);
        docked = true;
        lens.setOnTouchListener(new View.OnTouchListener() {
            float dx, dy, startX, startY; boolean moved; boolean wasDocked;
            boolean held;
            final Runnable hold = () -> { held = true; translateCopied(); };
            @Override public boolean onTouch(View v, MotionEvent e) {
                switch (e.getActionMasked()) {
                    case MotionEvent.ACTION_DOWN:
                        main.removeCallbacks(dockRun);
                        if (dockAnim != null) dockAnim.cancel();
                        startX = e.getRawX(); startY = e.getRawY();
                        dx = lensLp.x - startX; dy = lensLp.y - startY;
                        moved = false; wasDocked = docked;
                        held = false;
                        main.postDelayed(hold, ViewConfiguration.getLongPressTimeout());
                        extendMode = false; extendAnchor = null; dwellRect = null;
                        lens.setAlpha(1f);
                        return true;
                    case MotionEvent.ACTION_MOVE:
                        if (held) return true;
                        if (!moved && Math.hypot(e.getRawX() - startX, e.getRawY() - startY) > dp(8)) {
                            main.removeCallbacks(hold);
                            moved = true;
                            docked = false;
                            setLensMode(true);
                            showCloseTarget();
                        }
                        if (moved) {
                            lensLp.x = (int) (e.getRawX() + dx);
                            lensLp.y = (int) (e.getRawY() + dy);
                            clampLens();
                            updateOverTarget();
                            dragging = true;
                            maybePreview();
                        }
                        return true;
                    case MotionEvent.ACTION_UP:
                    case MotionEvent.ACTION_CANCEL:
                        main.removeCallbacks(hold);
                        if (held) { scheduleDock(600); return true; }
                        boolean up = e.getActionMasked() == MotionEvent.ACTION_UP;
                        boolean onX = overTarget;
                        hideCloseTarget();
                        dragging = false;
                        previewSeq++;                                 // نتیجه‌های نیمه‌راهِ پیش‌نمایش نادیده گرفته شوند
                        if (!(up && moved && !onX)) hideHilite();     // رها شدن روی متن: هایلایت تا آمدنِ ترجمه می‌ماند
                        if (!up) { scheduleDock(600); return true; }
                        if (moved && onX) {
                            toast(msg("ذره‌بین بسته شد", "Magnifier closed"));
                            stopSelf();
                        } else if (moved) {
                            onLensDropped();
                        } else if (wasDocked) {
                            // ضربه روی حبابِ کنارِ صفحه: بیاید داخلِ صفحه و به ذره‌بین تبدیل شود
                            docked = false;
                            setLensMode(true);
                            lensLp.x = capW - lensLp.width - dp(24);
                            clampLens();
                            toast(msg("ذره‌بین را روی متن بکشید و رها کنید", "Drag the magnifier over a text and release"));
                            scheduleDock(6000);
                        } else {
                            onLensDropped();          // ضربه روی ذره‌بین: دوباره بخوان
                        }
                        return true;
                }
                return false;
            }
        });
        wm.addView(lens, lensLp);
    }

    /** نگه‌داشتنِ ذره‌بین: متنِ کپی‌شده (مثلاً از تلگرام) در کادر ترجمه شود. */
    private void translateCopied() {
        if (lens != null) lens.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS);
        try {
            ProcessTextActivity.clipboardAskedAt = android.os.SystemClock.elapsedRealtime();
            startActivity(new Intent(this, ProcessTextActivity.class)
                    .setAction(ProcessTextActivity.ACTION_CLIPBOARD)
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK));
        } catch (Throwable e) {
            toast(msg("باز نشد", "Could not open"));
        }
    }

    private void setLensMode(boolean on) {
        lensMode = on;
        if (lens != null) lens.invalidate();
    }

    /** چند لحظه بعد، ذره‌بین به کنارِ نزدیک‌ترین لبه برمی‌گردد (مثلِ حبابِ ترجمه‌ی زنده). */
    private void scheduleDock(long ms) {
        main.removeCallbacks(dockRun);
        main.postDelayed(dockRun, ms);
    }

    private void dockLens() {
        if (lens == null || lensLp == null || busy) return;
        if (dockAnim != null) dockAnim.cancel();
        final boolean left = lensLp.x + lensLp.width / 2 < capW / 2;
        final int target = left ? -(int) (lensLp.width * 0.42f) : capW - (int) (lensLp.width * 0.58f);
        setLensMode(false);
        dockAnim = ValueAnimator.ofInt(lensLp.x, target);
        dockAnim.setDuration(220);
        dockAnim.addUpdateListener(a -> {
            if (lens == null) return;
            lensLp.x = (Integer) a.getAnimatedValue();
            try { wm.updateViewLayout(lens, lensLp); } catch (Exception ignored) {}
        });
        dockAnim.start();
        docked = true;
        lens.setAlpha(0.62f);
    }

    private void clampLens() {
        if (lens == null || lensLp == null) return;
        lensLp.x = Math.max(0, Math.min(capW - lensLp.width, lensLp.x));
        lensLp.y = Math.max(0, Math.min(capH - lensLp.height, lensLp.y));
        try { wm.updateViewLayout(lens, lensLp); } catch (Exception ignored) {}
    }

    private void bringLensToFront() {
        if (lens == null) return;
        try {
            wm.removeViewImmediate(lens);
            wm.addView(lens, lensLp);
        } catch (Exception ignored) {}
    }

    // ✕ی خروج: یک بار (نامرئی) قبل از ذره‌بین ساخته می‌شود تا زیرِ آن بماند؛ هنگامِ کشیدن ظاهر می‌شود.
    private void createCloseTarget() {
        if (closeView != null) return;
        int sz = dp(84);
        closeView = new CloseTargetView(this);
        WindowManager.LayoutParams lp = closeLp = new WindowManager.LayoutParams(sz, sz,
                WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY,
                WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE
                        | WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE
                        | WindowManager.LayoutParams.FLAG_LAYOUT_NO_LIMITS
                        | WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
                PixelFormat.TRANSLUCENT);
        lp.gravity = Gravity.TOP | Gravity.START;
        lp.x = capW / 2 - sz / 2;
        lp.y = capH - dp(120) - sz / 2;
        closeView.setVisibility(View.INVISIBLE);
        try { wm.addView(closeView, lp); } catch (Exception ex) { closeView = null; }
    }

    private void showCloseTarget() {
        if (closeView != null) closeView.setVisibility(View.VISIBLE);
    }

    private void hideCloseTarget() {
        overTarget = false;
        if (closeView == null) return;
        closeView.setHot(false);
        closeView.setVisibility(View.INVISIBLE);
    }

    private void updateOverTarget() {
        if (closeView == null) return;
        double cx = lensLp.x + dp(LENS_C), cy = lensLp.y + dp(LENS_C);
        double tx = capW / 2.0, ty = capH - dp(120);
        boolean hot = Math.hypot(cx - tx, cy - ty) < dp(60);
        if (hot != overTarget) { overTarget = hot; closeView.setHot(hot); }
    }

    // ───────────────────────── 🟨 هایلایتِ زنده هنگامِ کشیدنِ ذره‌بین ─────────────────────────
    // وقتی ذره‌بین را می‌کشی، همان قسمتی از متن که با رها کردن ترجمه می‌شود از همان لحظه هایلایت می‌شود.

    private HiliteView hiView;
    private WindowManager.LayoutParams hiLp;
    private long lastPreviewAt = 0;
    private boolean previewBusy = false, dragging = false;
    private int previewSeq = 0;

    private final class HiliteView extends View {
        private final Paint fill = new Paint(Paint.ANTI_ALIAS_FLAG);
        private final Paint stroke = new Paint(Paint.ANTI_ALIAS_FLAG);
        HiliteView(Context c) {
            super(c);
            fill.setColor(Color.parseColor("#40C9A227"));
            stroke.setStyle(Paint.Style.STROKE);
            stroke.setStrokeWidth(dp(2));
            stroke.setColor(COLOR_GOLD);
        }
        @Override protected void onDraw(Canvas cv) {
            RectF r = new RectF(dp(1), dp(1), getWidth() - dp(1), getHeight() - dp(1));
            cv.drawRoundRect(r, dp(8), dp(8), fill);
            cv.drawRoundRect(r, dp(8), dp(8), stroke);
        }
    }

    private void showHilite(Rect r) {
        if (r == null || r.width() <= 0 || r.height() <= 0) { hideHilite(); return; }
        int pad = dp(4);
        try {
            if (hiView == null) {
                hiView = new HiliteView(this);
                hiLp = new WindowManager.LayoutParams(r.width() + 2 * pad, r.height() + 2 * pad,
                        WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY,
                        WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE | WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE
                                | WindowManager.LayoutParams.FLAG_LAYOUT_NO_LIMITS | WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
                        PixelFormat.TRANSLUCENT);
                hiLp.gravity = Gravity.TOP | Gravity.START;
                hiLp.x = r.left - pad;
                hiLp.y = r.top - pad;
                wm.addView(hiView, hiLp);
            } else {
                hiLp.width = r.width() + 2 * pad;
                hiLp.height = r.height() + 2 * pad;
                hiLp.x = r.left - pad;
                hiLp.y = r.top - pad;
                wm.updateViewLayout(hiView, hiLp);
                hiView.invalidate();
            }
        } catch (Exception e) {
            hiView = null;
        }
    }

    private void hideHilite() {
        if (hiView == null) return;
        try { wm.removeViewImmediate(hiView); } catch (Exception ignored) {}
        hiView = null;
    }

    private void endPreview(final int tok, final Rect r) { endPreview(tok, r, null); }

    /** wordR != null: ذره‌بین روی یک لغت است → فقط همان لغت هایلایت می‌شود؛ نگه‌داشتن (extendMode) کلِ بلوک را نشان می‌دهد. */
    private void endPreview(final int tok, final Rect r, final Rect wordR) {
        main.post(() -> {
            previewBusy = false;
            if (tok != previewSeq || !dragging || busy) return;
            if (!extendMode && r != null) {          // ذره‌بین چند لحظه روی یک متن ثابت ماند → ابتدای محدوده؛ بعد از آن حرکت = گسترش
                long t = android.os.SystemClock.uptimeMillis();
                if (dwellRect != null && Rect.intersects(dwellRect, r)
                        && Math.abs(dwellRect.top - r.top) < dp(6) && Math.abs(dwellRect.bottom - r.bottom) < dp(6)) {
                    if (t - dwellSince >= DWELL_MS) { extendMode = true; extendAnchor = new Rect(r); extendA11y = previewA11y; }
                } else { dwellRect = new Rect(r); dwellSince = t; }
            }
            showHilite(!extendMode && wordR != null ? wordR : r);
        });
    }

    /** هر ~۳۰۰ms یک‌بار متنِ زیرِ ذره‌بین را (با همان منطقِ رها کردن) پیدا می‌کند و هایلایت می‌کند. */
    private void maybePreview() {
        if (busy || reader == null || projectionLost || lens == null || lensLp == null) return;
        final long now = android.os.SystemClock.uptimeMillis();
        if (previewBusy || now - lastPreviewAt < 300) return;
        lastPreviewAt = now;
        previewBusy = true;
        final int tok = previewSeq;
        final float cx = lensLp.x + dp(LENS_C), cy = lensLp.y + dp(LENS_C);
        final boolean ext = extendMode && extendAnchor != null;
        final Rect extA = ext ? new Rect(extendAnchor) : null;
        final boolean extA11 = extendA11y;
        try {
            worker.execute(() -> {
                try {
                    if (ext) {          // ↧ حالتِ گسترش: کادرِ زرد از ابتدای انتخاب تا زیرِ ذره‌بین
                        Bitmap eb = frameBitmap();
                        if (eb == null) { endPreview(tok, extA); return; }
                        TextRecognizer er = recognizerFor(sourceLang());
                        if (er == null) er = recognizerFor("en");
                        final TextRecognizer erf = er;
                        main.post(() -> paddle().read(eb, sourceLang(), erf, cx, cy,
                                (int) Math.min(extA.top, cy) - dp(40), (int) Math.max(extA.bottom, cy) + dp(40),
                                text -> runSafe(() -> {
                                    RangeSel rs = computeRange(text, extA11, extA, cx, cy);
                                    Rect u = new Rect(extA);
                                    if (rs != null && rs.box != null) u.union(rs.box);
                                    endPreview(tok, u);
                                })));
                        return;
                    }
                    final SpeedAccessibilityService.ScreenText a = pickScreenText(cx, cy);
                    final Rect ar = a != null ? new Rect(a.r) : null;
                    final boolean aRtl = a != null && hasArabicScript(cleanScreenText(a.t));
                    Bitmap bmp = frameBitmap();
                    if (bmp == null) { endPreview(tok, ar); return; }
                    TextRecognizer rec = recognizerFor(sourceLang());
                    if (rec == null) rec = recognizerFor("en");
                    final TextRecognizer prec = rec;
                    main.post(() -> paddle().read(bmp, sourceLang(), prec, cx, cy, (int) cy - dp(80), (int) cy + dp(80),
                            text -> {
                                if (text == null) { endPreview(tok, ar); return; }
                                Rect box = null; double bd = Double.MAX_VALUE;
                                Text.TextBlock boxBlk = null;
                                for (Text.TextBlock b : text.getTextBlocks()) {
                                    Rect r = b.getBoundingBox();
                                    if (r == null) continue;
                                    double d = dist(r, cx, cy);
                                    if (d < bd) { bd = d; box = r; boxBlk = b; }
                                }
                                if (box != null && bd > dp(40)) box = null;
                                Rect pick;
                                if (ar != null && (box == null || aRtl || !Rect.intersects(box, ar))) { pick = ar; previewA11y = true; }
                                else { pick = box != null ? new Rect(box) : null; previewA11y = false; }
                                // 🔤 لغت‌اول: ذره‌بین روی یک لغتِ OCR است → فقط همان لغت (نگه‌داشتن = کلِ بلوک)
                                Rect wordR = (pick != null && !previewA11y && boxBlk != null) ? wordRectIn(boxBlk, cx, cy, dp(12)) : null;
                                endPreview(tok, pick, wordR);
                            }));
                } catch (Throwable t) {
                    endPreview(tok, null);
                }
            });
        } catch (Exception e) {
            previewBusy = false;
        }
    }

    /** نزدیک‌ترین لغتِ OCR در بلوک به نقطه‌ی (x,y)؛ اگر دورتر از tol باشد null (= کلِ بلوک). */
    private static Rect wordRectIn(Text.TextBlock b, float x, float y, double tol) {
        Rect best = null; double bd = Double.MAX_VALUE;
        for (Text.Line l : b.getLines()) {
            for (Text.Element e : l.getElements()) {
                Rect r = e.getBoundingBox();
                if (r == null || e.getText().trim().isEmpty()) continue;
                double d = dist(r, x, y);
                if (d < bd) { bd = d; best = r; }
            }
        }
        return (best != null && bd <= tol) ? new Rect(best) : null;
    }

    // ───────────────────────── رها شدنِ ذره‌بین روی متن ─────────────────────────

    private void onLensDropped() {
        if (busy) return;
        if (projectionLost || reader == null) {
            requestProjectionAgain();                 // مجوز قطع شده؛ بعد از اجازه‌ی کاربر خودکار وصل می‌شود
            scheduleDock(6000);
            return;
        }
        busy = true;
        main.removeCallbacks(dockRun);
        setLensMode(true);
        clearSelection();                         // هایلایت و کادرِ قبلی از فریم محو شود
        // 🎯 هایلایتِ زرد و حلقه‌ی ذره‌بین خودشان داخلِ عکسِ صفحه می‌افتادند و OCR لغت را غلط می‌خواند
        // («I'm bullsh!» → «I'ADIsh»). تا گرفتنِ فریم هر دو پنهان می‌شوند و بعد ذره‌بین برمی‌گردد.
        hideHilite();
        if (lens != null) { lens.setBusy(true); lens.setVisibility(View.INVISIBLE); }
        main.postDelayed(() -> {
            Bitmap bmp = frameBitmap();
            if (lens != null) lens.setVisibility(View.VISIBLE);
            if (bmp == null) {
                finish(msg("هنوز تصویری از صفحه نیست؛ دوباره رها کنید", "No screen image yet, try again"));
                return;
            }
            final float cx = lensLp.x + dp(LENS_C), cy = lensLp.y + dp(LENS_C);
            final Bitmap b = bmp;
            runSafe(() -> process(b, cx, cy));
        }, 260);
    }

    private SharedPreferences prefs() { return getSharedPreferences(PREFS, MODE_PRIVATE); }

    // زبانِ متن‌های ذره‌بین = «زبان نرم‌افزار» در تنظیماتِ اپ (نه زبانِ مقصدِ ترجمه)
    private boolean uiFa() { return BubbleService.uiLangIsFa(this); }

    private String msg(String fa, String en) { return NativeI18n.tr(NativeI18n.lang(this), fa, en); }

    private String sourceLang() {
        String s = prefs().getString("source", "en");
        return (s == null || s.isEmpty() || "auto".equals(s)) ? "en" : s;
    }

    private List<String> targets(String src) {
        ArrayList<String> out = new ArrayList<>();
        String csv = prefs().getString("targets", "");
        if (csv != null) {
            for (String t : csv.split(",")) {
                t = t.trim().toLowerCase(Locale.ROOT);
                if (!t.isEmpty() && !out.contains(t)) out.add(t);
            }
        }
        if (out.isEmpty()) {
            String t = prefs().getString("target", "fa");
            if (t != null && !t.isEmpty()) out.add(t);
        }
        out.remove(src);                       // زبانِ خودِ متن دوباره نشان داده نشود
        if (out.isEmpty()) {
            // هیچ زبانِ مقصدی (غیر از زبانِ خودِ متن) نمانده → زبانِ رابطِ اپ، وگرنه انگلیسی
            String ui = prefs().getString("uiLang", null);
            if (ui == null || ui.isEmpty() || ui.equals(src)) ui = "en".equals(src) ? "fa" : "en";
            out.add(ui);
        }
        return out;
    }

    private TextRecognizer recognizerFor(String src) {
        if ("hi".equals(src)) {
            if (devaRec == null) devaRec = TextRecognition.getClient(new DevanagariTextRecognizerOptions.Builder().build());
            return devaRec;
        }
        if (LATIN.contains(src)) {
            if (latinRec == null) latinRec = TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS);
            return latinRec;
        }
        return null;
    }

    /** کارِ پس‌زمینه بدونِ خطرِ کرشِ کلِ برنامه: استثنا (مثلاً کمبودِ حافظه) فقط یک پیام می‌دهد، ذره‌بین نمی‌پرد. */
    private void runSafe(final Runnable r) {
        try {
            worker.execute(() -> {
                try { r.run(); }
                catch (Throwable t) {
                    Log.e(TAG, "worker task failed", t);
                    main.post(() -> finish(msg("خطایی رخ داد؛ دوباره رها کنید", "Something went wrong — try again")));
                }
            });
        } catch (Exception ignored) { /* سرویس در حال بسته شدن است */ }
    }

    private void process(final Bitmap bmp, final float x, final float y) {
        final String src = sourceLang();
        TextRecognizer rec0 = recognizerFor(src);
        if (rec0 == null) rec0 = recognizerFor("en");   // زبانِ ذخیره‌شده OCR ندارد (مثلاً فارسی): با OCR لاتین بخوان و زبانِ واقعیِ متن را خودکار تشخیص بده
        final TextRecognizer rec = rec0;
        final boolean ext = extendMode && extendAnchor != null && !extendAnchor.contains((int) x, (int) y);
        // 🔤 لغت‌اول: رها کردن روی یک لغت = فقط همان لغت؛ اگر ذره‌بین نگه داشته شده بود (extendMode) و جابه‌جا نشد = کلِ بلوک
        final boolean wordFirst = !(extendMode && extendAnchor != null);
        final int top = ext ? (int) Math.min(extendAnchor.top, y) - dp(40) : (int) y - dp(180);
        final int bottom = ext ? (int) Math.max(extendAnchor.bottom, y) + dp(40) : (int) y + dp(180);
        main.post(() -> paddle().read(bmp, src, rec, x, y, top, bottom,
                text -> runSafe(() -> { if (ext) handleRange(text, src, x, y); else handleText(text, src, x, y, wordFirst); })));
    }

    // ───────────────────────── ↧ گسترشِ انتخاب (محدوده‌ی چندخطی/چندپاراگرافی) ─────────────────────────

    private static final class RangeSel {
        Rect box;
        final ArrayList<ElemInfo> elems = new ArrayList<>();
        String orig = "";
    }

    /** خط‌های (OCR) یا گره‌های (دسترس‌پذیری) بینِ ابتدای انتخابِ اول و نقطه‌ی (x,y) را به‌ترتیبِ خواندن برمی‌گرداند. */
    private RangeSel computeRange(Text text, boolean a11y, Rect A, float x, float y) {
        final int lo = (int) Math.min(A.top, y), hi = (int) Math.max(A.bottom, y);
        final int colL = A.left - dp(8), colR = A.right + dp(8);
        final RangeSel rs = new RangeSel();

        // خط‌های OCR داخلِ محدوده (ستونِ همان متن)
        final ArrayList<Text.Line> lns = new ArrayList<>();
        if (text != null) {
            for (Text.TextBlock b : text.getTextBlocks()) {
                for (Text.Line l : b.getLines()) {
                    Rect r = l.getBoundingBox();
                    if (r == null) continue;
                    if (r.centerY() < lo - dp(2) || r.top > hi) continue;
                    if (r.right < colL || r.left > colR) continue;
                    lns.add(l);
                }
            }
            java.util.Collections.sort(lns, (p, q) -> {
                Rect a = p.getBoundingBox(), b = q.getBoundingBox();
                int dy = Math.abs(a.centerY() - b.centerY()) < Math.min(a.height(), b.height()) / 2 ? 0 : Integer.compare(a.top, b.top);
                return dy != 0 ? dy : Integer.compare(a.left, b.left);
            });
        }

        if (a11y) {
            List<SpeedAccessibilityService.ScreenText> all;
            try { all = SpeedAccessibilityService.readScreenText(this); }
            catch (Throwable e) { all = new ArrayList<>(); }
            ArrayList<SpeedAccessibilityService.ScreenText> pick = new ArrayList<>();
            for (SpeedAccessibilityService.ScreenText n : all) {
                if (n.r.width() >= capW * 0.98 && n.r.height() >= capH * 0.5) continue;      // کانتینرِ کلِ صفحه
                String ct = cleanScreenText(n.t);
                if (!hasLetterChar(ct) || ct.length() > 3000) continue;
                if (n.r.centerY() < lo - dp(2) || n.r.top > hi) continue;
                if (n.r.right < colL || n.r.left > colR) continue;
                pick.add(n);
            }
            // گره‌ی تو در تو (والد و فرزند با یک متن) دوبار شمرده نشود
            ArrayList<SpeedAccessibilityService.ScreenText> uniq = new ArrayList<>();
            for (SpeedAccessibilityService.ScreenText n : pick) {
                boolean dup = false;
                for (SpeedAccessibilityService.ScreenText m : pick) {
                    if (m == n) continue;
                    if (m.r.contains(n.r) && m.t.contains(n.t) && (m.t.length() > n.t.length() || (m.t.length() == n.t.length() && pick.indexOf(m) < pick.indexOf(n)))) { dup = true; break; }
                }
                if (!dup) uniq.add(n);
            }
            if (!uniq.isEmpty()) {
                java.util.Collections.sort(uniq, (p, q) -> p.r.top != q.r.top ? Integer.compare(p.r.top, q.r.top) : Integer.compare(p.r.left, q.r.left));
                StringBuilder sb = new StringBuilder();
                Rect ub = null;
                ArrayList<Rect> rects = new ArrayList<>();
                for (SpeedAccessibilityService.ScreenText n : uniq) {
                    if (sb.length() > 0) sb.append(' ');
                    sb.append(cleanScreenText(n.t));
                    if (ub == null) ub = new Rect(n.r); else ub.union(n.r);
                    rects.add(new Rect(n.r));
                }
                String o = sb.toString().trim();
                boolean rtl = hasArabicScript(o);
                ArrayList<Rect> lineRects = new ArrayList<>();
                for (Text.Line l : lns) lineRects.add(new Rect(l.getBoundingBox()));
                rs.elems.addAll(splitWords(o, lineRects.isEmpty() ? rects : lineRects, rtl, ub));
                rs.orig = o;
                rs.box = ub;
                if (!rs.elems.isEmpty()) return rs;
                rs.orig = ""; rs.box = null;
            }
        }

        // مسیرِ OCR (لاتین و بقیه)
        for (Text.Line l : lns) {
            for (Text.Element e : l.getElements()) {
                Rect er = e.getBoundingBox();
                if (er != null && !e.getText().trim().isEmpty()) rs.elems.add(new ElemInfo(new Rect(er), e.getText()));
            }
        }
        cleanElems(rs.elems);
        StringBuilder osb = new StringBuilder();
        Rect ub = null;
        for (ElemInfo ei : rs.elems) {
            if (osb.length() > 0) osb.append(' ');
            osb.append(ei.t);
            if (ub == null) ub = new Rect(ei.r); else ub.union(ei.r);
        }
        rs.orig = osb.toString().trim();
        rs.box = ub;
        return rs;
    }

    private void handleRange(Text text, String src, float x, float y) {
        final Rect A = extendAnchor;
        final boolean a11y = extendA11y;
        extendMode = false;
        extendAnchor = null;
        RangeSel rs = A == null ? null : computeRange(text, a11y, A, x, y);
        if (rs == null || rs.box == null || rs.elems.isEmpty() || rs.orig.isEmpty()) {
            finish(msg("در این محدوده متنی پیدا نشد", "No text found in this range"));
            return;
        }
        rs.box.union(A);
        // سقفِ طول (برای ترجمه): از انتهای محدوده کوتاه می‌شود
        while (rs.orig.length() > 3500 && rs.elems.size() > 1) {
            rs.elems.remove(rs.elems.size() - 1);
            StringBuilder osb = new StringBuilder();
            Rect ub = null;
            for (ElemInfo ei : rs.elems) {
                if (osb.length() > 0) osb.append(' ');
                osb.append(ei.t);
                if (ub == null) ub = new Rect(ei.r); else ub.union(ei.r);
            }
            rs.orig = osb.toString().trim();
            if (ub != null) { rs.box = ub; rs.box.union(A); }
        }
        final String orig = rs.orig;
        try {
            String arSrc = arabicScriptLang(orig, src);
            if (arSrc != null) src = arSrc;
            else {
                String det = LangDetect.detect(orig);
                if (det != null && !det.equals(src)) src = det;
            }
        } catch (Throwable ignored) { }
        final ArrayList<String[]> results = translateRows(orig, src, targets(src), null);
        final String fsrc = src;
        final RectF rf = new RectF(rs.box);
        final ArrayList<ElemInfo> elems = rs.elems;
        main.post(() -> {
            busy = false;
            if (lens != null) lens.setBusy(false);
            selFromA11y = a11y;
            showSelection(rf, elems, orig, fsrc, results);
            scheduleDock(2500);
        });
    }

    private void handleText(Text text, String src, float x, float y, boolean wordFirst) {
        pendingA11y = false;
        Text.TextBlock best = null;
        double bestD = Double.MAX_VALUE;
        if (text != null) {
            for (Text.TextBlock b : text.getTextBlocks()) {
                Rect r = b.getBoundingBox();
                if (r == null) continue;
                double d = dist(r, x, y);
                if (d < bestD) { bestD = d; best = b; }
            }
        }
        final ArrayList<ElemInfo> elems = new ArrayList<>();
        Rect box = null;
        String orig = "";
        if (best != null && bestD <= dp(40)) {
            List<Text.Line> lines = best.getLines();
            Rect bb = best.getBoundingBox();
            if (best.getText().length() > 500) {          // بلوکِ خیلی بلند: فقط خطِ نزدیک
                Text.Line bl = null; double bd = Double.MAX_VALUE;
                for (Text.Line l : best.getLines()) {
                    Rect lr = l.getBoundingBox();
                    if (lr == null) continue;
                    double d = dist(lr, x, y);
                    if (d < bd) { bd = d; bl = l; }
                }
                if (bl != null) { lines = new ArrayList<>(); lines.add(bl); }
            }
            // ساعتِ پیام (13:22)، تیک‌ها، ایموجی و خرده‌نویسه‌های OCR حذف می‌شوند
            for (Text.Line l : lines) {
                for (Text.Element e : l.getElements()) {
                    Rect er = e.getBoundingBox();
                    if (er != null && !e.getText().trim().isEmpty()) elems.add(new ElemInfo(new Rect(er), e.getText()));
                }
            }
            cleanElems(elems);
            StringBuilder osb = new StringBuilder();
            Rect ub = null;
            for (ElemInfo ei : elems) {
                if (osb.length() > 0) osb.append(' ');
                osb.append(ei.t);
                if (ub == null) ub = new Rect(ei.r); else ub.union(ei.r);
            }
            orig = osb.toString().trim();
            box = ub != null ? ub : bb;
        }

        // 🔍 متنِ دقیقِ صفحه از دسترس‌پذیری: فارسی/عربی (که OCR نمی‌خواند) و اصلاحِ غلط‌خوانیِ OCR
        final SpeedAccessibilityService.ScreenText a = pickScreenText(x, y);
        if (a != null) {
            String at = cleanScreenText(a.t);
            if (!at.isEmpty() && at.length() <= 500) {
                boolean rtl = hasArabicScript(at);
                boolean overlap = box != null && Rect.intersects(box, a.r);
                if (!elems.isEmpty() && overlap && !rtl) {
                    String[] w = at.split("\\s+");
                    if (w.length == elems.size()) {          // هم‌تعداد: هر لغتِ OCR با لغتِ دقیق عوض می‌شود
                        for (int i = 0; i < w.length; i++) elems.get(i).t = w[i];
                        orig = at;
                    }
                } else if (elems.isEmpty() || rtl || !overlap) {
                    pendingA11y = true;
                    elems.clear();
                    // متنِ دسترس‌پذیری یک تکه است؛ برای انتخابِ لغت/محدوده آن را روی خط‌های OCR به لغت‌ها تقسیم می‌کنیم
                    ArrayList<Rect> lns = new ArrayList<>();
                    if (best != null) {
                        for (Text.Line l : best.getLines()) {
                            Rect lr = l.getBoundingBox();
                            if (lr != null && Rect.intersects(lr, a.r)) lns.add(lr);
                        }
                    }
                    elems.addAll(splitWords(at, lns, rtl, a.r));
                    if (elems.isEmpty()) elems.add(new ElemInfo(new Rect(a.r), at));
                    orig = at;
                    box = new Rect(a.r);
                }
            }
        }
        // OCR فقط ساعتِ پیام («19:03») را خوانده و متنِ فارسی/عربیِ کنارش را نه: ترجمه‌ی ساعت بی‌معنی است
        // Latin-OCR روی متنِ فارسی/عربی خرده‌نویسه‌ی بی‌معنی می‌دهد («jyoJoai ög»)؛ اگر دسترس‌پذیری متنِ دقیق را نداد، آن را ترجمه نکن
        boolean ocrGarbage = a == null && best != null && ocrLooksGarbage(best, orig);
        boolean ocrOnlyClock = !orig.isEmpty() && TIME_TOK.matcher(orig.trim()).matches() && !hasLetterChar(orig);
        if (elems.isEmpty() || box == null || orig.isEmpty() || ocrGarbage || (ocrOnlyClock && (a == null || !hasLetterChar(cleanScreenText(a.t))))) {
            if (PaddleOcr.pending(src)) {
                finish(msg("مدلِ خواندنِ متن هنوز در حال دانلود است؛ کمی بعد دوباره رها کنید",
                        "The text-reading model is still downloading — try again shortly"));
            } else if (!SpeedAccessibilityService.isEnabled(this)) {
                final boolean noA11y = !SpeedAccessibilityService.isAvailable(this);   // این نسخه سرویسِ دسترسی‌پذیری ندارد
                if (ocrGarbage) {
                    // OCR چیزِ بی‌معنی خواند → احتمالاً فارسی/عربی است
                    if (noA11y) {
                        finish(msg("متنِ فارسی/عربی را انتخاب کنید و از منوی انتخاب «ترجمه با AllLingOne» را بزنید",
                                "For Persian/Arabic: select the text and tap “Translate with AllLingOne” in the selection menu"));
                    } else {
                        if (!prefs().getBoolean("a11yAsked", false)) {
                            prefs().edit().putBoolean("a11yAsked", true).apply();
                            SpeedAccessibilityService.openSettings(this);
                        }
                        finish(msg("برای خواندنِ متنِ فارسی/عربی، سرویسِ «دسترسی‌پذیری» این برنامه را روشن کنید",
                                "To read Persian/Arabic text, turn on this app's Accessibility service"));
                    }
                } else if (noA11y) {
                    finish(msg("زیرِ ذره‌بین متنی پیدا نشد؛ ذره‌بین را دقیقاً روی متن رها کنید (برای فارسی/عربی متن را انتخاب و «ترجمه با AllLingOne» را بزنید)",
                            "No text found under the magnifier — release it right on the text (for Persian/Arabic select the text and tap “Translate with AllLingOne”)"));
                } else {
                    // OCR متنی پیدا نکرد (ذره‌بین روی متن نیست، یا متن خیلی کوچک/کم‌رنگ است)
                    finish(msg("زیرِ ذره‌بین متنی پیدا نشد؛ ذره‌بین را دقیقاً روی متن رها کنید (برای فارسی/عربی «دسترسی‌پذیری» لازم است)",
                            "No text found under the magnifier — release it right on the text (Persian/Arabic need the Accessibility service)"));
                }
            } else {
                finish(msg("زیرِ ذره‌بین متنی پیدا نشد", "No text found under the magnifier"));
            }
            return;
        }

        // زبانِ واقعیِ همین متن (نه فقط زبانِ ذخیره‌شده): «Este sonido…» با مبدأ en غلط ترجمه می‌شد
        try {
            String arSrc = arabicScriptLang(orig, src);          // فارسی/عربی/اردو (حتی وقتی با لاتین قاطی است)
            if (arSrc != null) {
                src = arSrc;
            } else {
                String det = LangDetect.detect(orig);
                if (det == null && best != null) {
                    // متنِ کوتاه («Me alegro que te haya gustado.»): تشخیصِ آفلاین نامطمئن بود → زبانی که خودِ ML Kit برای بلوک داده
                    try {
                        String rl = best.getRecognizedLanguage();
                        if (rl != null && !rl.isEmpty() && !"und".equals(rl)) {
                            det = rl.split("-")[0].toLowerCase(Locale.ROOT);
                        }
                    } catch (Throwable ignored) { }
                }
                if (det != null && !det.equals(src)) src = det;
            }
        } catch (Throwable ignored) { }

        // 🔤 لغت‌اول: ذره‌بین روی یک لغتِ (OCR دقیق) رها شد → فقط همان لغت انتخاب و ترجمه می‌شود
        // (زبان بالا از کلِ بلوک تشخیص داده شد، چون تشخیصِ زبانِ یک لغت نامطمئن است).
        if (wordFirst && !pendingA11y && elems.size() > 1) {
            int wi = -1; double wd = Double.MAX_VALUE;
            for (int i = 0; i < elems.size(); i++) {
                double d = dist(elems.get(i).r, x, y);
                if (d < wd) { wd = d; wi = i; }
            }
            if (wi >= 0 && wd <= dp(12)) {
                ElemInfo we = elems.get(wi);
                String wt = we.t.trim().replaceAll("^[\\p{Punct}\\u2018\\u2019\\u201C\\u201D]+|[\\p{Punct}\\u2018\\u2019\\u201C\\u201D]+$", "");
                if (!wt.isEmpty() && hasLetterChar(wt)) {
                    ElemInfo one = new ElemInfo(new Rect(we.r), wt);
                    elems.clear();
                    elems.add(one);
                    orig = wt;
                    box = new Rect(we.r);
                }
            }
        }

        final ArrayList<String[]> results = translateRows(orig, src, targets(src), null);
        final String fo = orig, fsrc = src;
        final RectF rf = new RectF(box);
        final boolean fA11y = pendingA11y;
        main.post(() -> {
            busy = false;
            if (lens != null) lens.setBusy(false);
            selFromA11y = fA11y;
            showSelection(rf, elems, fo, fsrc, results);
            scheduleDock(2500);
        });
    }

    /** متنِ یک‌تکه را روی خط‌ها پخش می‌کند تا هر لغت مستطیلِ خودش را داشته باشد (RTL: از راست به چپ). */
    private ArrayList<ElemInfo> splitWords(String text, List<Rect> lines, boolean rtl, Rect whole) {
        ArrayList<ElemInfo> out = new ArrayList<>();
        String[] w = text.trim().split("\\s+");
        if (w.length == 0 || w[0].isEmpty() || whole.width() <= 0 || whole.height() <= 0) return out;
        ArrayList<Rect> ls = new ArrayList<>();
        for (Rect r : lines) ls.add(new Rect(r));
        if (ls.isEmpty()) {
            int n = Math.max(1, Math.round(whole.height() / (float) dp(24)));
            int h = Math.max(1, whole.height() / n);
            for (int i = 0; i < n; i++) ls.add(new Rect(whole.left, whole.top + i * h, whole.right, whole.top + (i + 1) * h));
        } else {
            java.util.Collections.sort(ls, (p1, p2) -> Integer.compare(p1.top, p2.top));
        }
        double totalW = 0; int totalC = 0;
        for (Rect r : ls) totalW += Math.max(1, r.width());
        for (String x : w) totalC += x.length() + 1;
        int wi = 0, cumC = 0; double cumW = 0;
        for (int li = 0; li < ls.size() && wi < w.length; li++) {
            Rect lr = ls.get(li);
            cumW += Math.max(1, lr.width());
            boolean last = li == ls.size() - 1;
            double quota = totalC * (cumW / totalW);
            int start = wi, lineC = 0;
            while (wi < w.length && (last || cumC + (w[wi].length() + 1) / 2.0 <= quota)) {
                lineC += w[wi].length() + 1; cumC += w[wi].length() + 1; wi++;
            }
            if (wi == start) continue;
            int acc = 0;
            for (int k = start; k < wi; k++) {
                int c = w[k].length() + 1;
                float f0 = acc / (float) lineC, f1 = (acc + c - 1) / (float) lineC;
                acc += c;
                int x0, x1;
                if (rtl) { x1 = Math.round(lr.right - lr.width() * f0); x0 = Math.round(lr.right - lr.width() * f1); }
                else { x0 = Math.round(lr.left + lr.width() * f0); x1 = Math.round(lr.left + lr.width() * f1); }
                if (x1 <= x0) x1 = x0 + 1;
                out.add(new ElemInfo(new Rect(x0, lr.top, x1, lr.bottom), w[k]));
            }
        }
        return out;
    }

    private static final java.util.regex.Pattern CAMEL_JUNK = java.util.regex.Pattern.compile("^\\p{Ll}{2,}\\p{Lu}");

    /** نشانه‌های خوانشِ اشتباهِ OCR لاتین از اسکریپتِ دیگر: زبانِ «und» یا لغتِ نیمه‌کوچک/نیمه‌بزرگ مثلِ jyoJoai. */
    private static boolean ocrLooksGarbage(Text.TextBlock b, String orig) {
        int letters = 0;
        for (int i = 0; i < orig.length(); i++) if (Character.isLetter(orig.charAt(i))) letters++;
        if (letters < 6) return false;
        String lang = null;
        try { lang = b.getRecognizedLanguage(); } catch (Throwable ignored) { }
        boolean und = lang == null || lang.isEmpty() || "und".equals(lang);
        boolean camel = false;
        for (String tok : orig.split("\\s+")) if (CAMEL_JUNK.matcher(tok).find()) { camel = true; break; }
        boolean odd = false;                                   // حرفِ لاتینِ دارای نشانه (ö, ğ …) در متنی که زبانش شناخته نشد
        for (int i = 0; i < orig.length(); i++) { char c = orig.charAt(i); if (Character.isLetter(c) && c > 0x7F) { odd = true; break; } }
        if (odd) {
            // حرف‌های دارای نشانه (á é ñ ü ç …) در اسپانیایی/فرانسوی/آلمانی/… عادی‌اند؛ اگر تشخیصِ آفلاین متن را لاتین دید، خرده‌نویسه نیست
            try {
                String det = LangDetect.detect(orig);
                if (det != null && !"fa".equals(det) && !"ar".equals(det) && !"ur".equals(det)) odd = false;
            } catch (Throwable ignored) { }
        }
        return camel || (und && letters >= 10 && odd);
    }

    /**
     * اگر بخشِ قابلِ‌توجهی از متن عربی‌خط است (فارسی/عربی/اردو) زبانِ آن را برمی‌گرداند، وگرنه null.
     * متنِ قاطی (فارسی + انگلیسی، مثلِ «روزت مبارک … Sent at») قبلاً «en» تشخیص داده می‌شد و ترجمه نمی‌شد.
     */
    static String arabicScriptLang(String t, String saved) {
        if (t.matches("(?s).*[\\u0695\\u06B5\\u06CE\\u06C6].*")) return "ckb";   // حرف‌های ویژه‌ی سورانی: ڕ ڵ ێ ۆ
        int ar = 0, other = 0;
        StringBuilder arOnly = new StringBuilder();
        for (int i = 0; i < t.length(); ) {
            int cp = t.codePointAt(i);
            i += Character.charCount(cp);
            if (!Character.isLetter(cp)) { if (arOnly.length() > 0 && arOnly.charAt(arOnly.length() - 1) != ' ') arOnly.append(' '); continue; }
            if (cp >= 0x0600 && cp <= 0x06FF || cp >= 0x0750 && cp <= 0x077F || cp >= 0xFB50 && cp <= 0xFDFF || cp >= 0xFE70 && cp <= 0xFEFF) {
                ar++; arOnly.appendCodePoint(cp);
            } else other++;
        }
        if (ar == 0 || ar * 10 < (ar + other) * 3) return null;   // کمتر از ۳۰٪ عربی‌خط
        String d = LangDetect.detect(arOnly.toString().trim());
        if ("fa".equals(d) || "ar".equals(d) || "ur".equals(d)) return d;
        if ("fa".equals(saved) || "ar".equals(saved) || "ur".equals(saved)) return saved;
        return "fa";
    }

    private static boolean hasArabicScript(String t) {
        for (int i = 0; i < t.length(); ) {
            int cp = t.codePointAt(i);
            i += Character.charCount(cp);
            if (Character.isLetter(cp) && (cp >= 0x0600 && cp <= 0x06FF || cp >= 0x0750 && cp <= 0x077F)) return true;
        }
        return false;
    }

    /** ساعت (۱۳:۲۲ / 13:22)، ایموجی و فاصله‌های اضافه از متنِ دسترس‌پذیری پاک می‌شود. */
    private static String cleanScreenText(String t) {
        if (t == null) return "";
        t = EMOJI_RUN.matcher(t).replaceAll(" ");
        t = t.replaceAll("[,،]?\\s*[\\d\\u06F0-\\u06F9\\u0660-\\u0669]{1,2}[:.][\\d\\u06F0-\\u06F9\\u0660-\\u0669]{2}\\s*([AaPp][Mm])?", " ");
        return t.replaceAll("\\s+", " ").trim();
    }

    /** گرهٔ متنیِ کوچک‌ترِ شامل نقطه‌ی ذره‌بین که بعد از پاک‌کردنِ ساعت/ایموجی هنوز حرف دارد؛ وگرنه نزدیک‌ترین (تا ۴۰dp). */
    private SpeedAccessibilityService.ScreenText pickScreenText(float x, float y) {
        List<SpeedAccessibilityService.ScreenText> all;
        try { all = SpeedAccessibilityService.readScreenText(this); }
        catch (Throwable e) { return null; }
        SpeedAccessibilityService.ScreenText inside = null, near = null;
        long bestArea = Long.MAX_VALUE;
        double bestD = Double.MAX_VALUE;
        for (SpeedAccessibilityService.ScreenText n : all) {
            if (n.r.width() >= capW * 0.98 && n.r.height() >= capH * 0.5) continue;     // کانتینرِ کلِ صفحه
            if (!hasLetterChar(cleanScreenText(n.t))) continue;                          // فقط ساعت/عدد (مثلاً «۱۹:۰۳») نه
            long area = (long) n.r.width() * n.r.height();
            if (n.r.contains((int) x, (int) y)) {
                if (area < bestArea) { bestArea = area; inside = n; }
            } else {
                double d = dist(n.r, x, y);
                if (d <= dp(40) && d < bestD) { bestD = d; near = n; }
            }
        }
        return inside != null ? inside : near;
    }

    private static boolean hasLetterChar(String t) {
        if (t == null) return false;
        for (int i = 0; i < t.length(); i++) if (Character.isLetter(t.charAt(i))) return true;
        return false;
    }

    private static final java.util.regex.Pattern TIME_TOK = java.util.regex.Pattern.compile("^\\d{1,2}[:.]\\d{2}(am|pm|AM|PM)?$");
    private static final java.util.regex.Pattern EMOJI_RUN = java.util.regex.Pattern.compile(
            "[\\x{1F000}-\\x{1FAFF}\\x{2600}-\\x{27BF}\\x{FE0F}\\x{200D}\\x{2B00}-\\x{2BFF}]+");

    /** ساعت/تیکِ پیام‌رسان، ایموجی و خرده‌ی بی‌معنیِ انتهای متن را از المنت‌ها پاک می‌کند. */
    private static void cleanElems(ArrayList<ElemInfo> el) {
        for (ElemInfo e : el) {
            String t = EMOJI_RUN.matcher(e.t).replaceAll("").trim();
            t = t.replaceAll("(?<=\\p{L})(\\d)\\1{2,}$", "");          // ایموجی که OCR «999» خوانده
            e.t = t;
        }
        for (int i = el.size() - 1; i >= 0; i--) if (el.get(i).t.isEmpty()) el.remove(i);
        // انتها: ساعت (13:22 یا 322)، تیک و نمادِ تنها؛ فقط وقتی پیش از آن کلمه‌ی حرف‌دار هست
        while (el.size() > 1) {
            String t = el.get(el.size() - 1).t;
            boolean hasLetter = false;
            for (int k = 0; k < t.length(); k++) if (Character.isLetter(t.charAt(k))) { hasLetter = true; break; }
            boolean junk = !hasLetter && (TIME_TOK.matcher(t).matches() || t.matches("\\d{3,4}")
                    || t.matches("[\\p{Punct}\\s✓✔vV/|\\\\]{1,4}"));
            if (!junk) break;
            el.remove(el.size() - 1);
        }
        // «|» تنها در ابتدا معمولاً «I» است
        if (!el.isEmpty() && el.get(0).t.equals("|")) el.get(0).t = "I";
    }

    /**
     * هم‌زبان (مبدأ = مقصد): همان متنِ پاک‌شده؛ وگرنه 🎯 «AI مستقیم» (مثلِ تب مکالمه):
     * کشِ گوشی ← کشِ مشترکِ سرور ← یک‌راست AI؛ مترجمِ رایگان فقط اگر AI جواب نداد.
     * ctx = جمله‌ی اطرافِ لغت (برای لغتِ کادر)؛ با ctx کش/کشِ مشترک استفاده نمی‌شود چون معنی وابسته به جمله است.
     */
    private String translateOne(String text, String from, String to) throws Exception {
        return translateOne(text, from, to, null);
    }

    private String translateOne(String text, String from, String to, String ctx) throws Exception {
        if (from != null && from.equals(to)) return text;
        final String t = text == null ? "" : text.trim();
        if (t.isEmpty()) return "";
        final String f = (from == null || from.isEmpty()) ? "auto" : from;
        final TransCache cache = TransCache.get(this);
        if (ctx == null) {
            String hit = cache.get(f, to, t);
            if (hit != null) {
                if (!LiveTranslator.looksLikelyMistranslated(t, hit, to, f)) return hit;
                cache.remove(f, to, t);
            }
            String shared = SharedTr.get(t, f, to);
            if (shared != null && !LiveTranslator.isReasoningLeak(shared)
                    && !LiveTranslator.looksLikelyMistranslated(t, shared, to, f)) {
                cache.put(f, to, t, shared);
                return shared;
            }
        }
        try {
            String out = cleanAiOut(ctx != null ? BubbleService.aiTranslateCtxStatic(t, from, to, ctx)
                                                : BubbleService.aiTranslateStatic(t, from, to));
            if (out != null && !LiveTranslator.isReasoningLeak(out)
                    && !LiveTranslator.looksLikelyMistranslated(t, out, to, f)) {
                if (ctx == null) { cache.put(f, to, t, out); SharedTr.put(t, f, to, out); }
                return out;
            }
        } catch (Throwable ignored) { /* AI جواب نداد → پشتیبانِ رایگان */ }
        try { return FreeTranslator.translate(http, text, from, to); }
        catch (Exception first) { return FreeTranslator.translate(http, text, from, to); }
    }

    private final ExecutorService trPool = Executors.newCachedThreadPool(r -> {
        Thread th = new Thread(r, "magnifier-tr");
        th.setDaemon(true);
        return th;
    });

    /**
     * ترجمه‌ی یک متن به همه‌ی مقصدها (AI مستقیم). شکست = «—». ترتیبِ ردیف‌ها = ترتیبِ مقصدها.
     * 💰 «یک» درخواستِ AI برای همه‌ی مقصدها (به‌جای N درخواست)؛ زبانِ جامانده با translateOne (AI تک‌زبانه ← رایگان).
     * لغت با جمله‌ی اطراف (ctx) کش/ذخیره‌ی مشترک ندارد (معنی وابسته به جمله است) — مثلِ قبل.
     */
    private ArrayList<String[]> translateRows(final String text, final String from, final List<String> tgts, final String ctx) {
        final int n = tgts.size();
        LiveTranslator.Multi mr = null;
        try {
            mr = LiveTranslator.translateAiMulti(this, http, text, from, new ArrayList<>(tgts),
                    ls -> ctx != null ? BubbleService.aiTranslateMultiCtxStatic(text, from, ls, ctx)
                                      : BubbleService.aiTranslateMultiStatic(text, from, ls),
                    lang -> translateOne(text, from, lang, ctx),
                    ctx == null);
        } catch (Throwable ignored) { mr = null; }
        final ArrayList<String[]> rows = new ArrayList<>();
        for (int i = 0; i < n; i++) {
            String r = mr == null ? null : mr.out.get(tgts.get(i));
            rows.add(new String[]{tgts.get(i), (r == null || r.trim().isEmpty()) ? "—" : r.trim()});
        }
        return rows;
    }

    // ───────── 🔎 بازبینیِ AI (ترجمه‌ی رایگان فوراً نشان داده می‌شود؛ اصلاحِ AI که برسد جایش را می‌گیرد) ─────────
    private final ExecutorService aiPool = Executors.newFixedThreadPool(3);
    private volatile int reviewSeq;
    private volatile int wordReviewSeq;

    private interface RowFix { void apply(String lang, String text); }

    private void reviewAi(final java.util.function.IntSupplier cur, final int token, final String text,
                          final String from, final List<String[]> rows, final RowFix fix) {
        reviewAi(cur, token, text, from, rows, fix, null);
    }

    /** ctx = جمله‌ی اطرافِ لغت (برای لغت‌های کادر)؛ بدونش AI فقط یک لغتِ تنها می‌بیند و «شود» را «Be» تأیید می‌کند. */
    private void reviewAi(final java.util.function.IntSupplier cur, final int token, final String text,
                          final String from, final List<String[]> rows, final RowFix fix, final String ctx) {
        for (final String[] r : new ArrayList<>(rows)) {
            final String tgt = r[0], draft = r[1];
            if (tgt == null || tgt.isEmpty() || tgt.equals(from)) continue;
            try {
                aiPool.execute(() -> {
                    if (token != cur.getAsInt()) return;
                    String better = null;
                    try {
                        boolean failed = draft == null || draft.isEmpty() || "—".equals(draft) || "…".equals(draft);
                        // 💰 ترجمه‌ی رایگانِ سالم → هیچ درخواستی به AI نمی‌رود؛ فقط خالی/مشکوک بازبینی می‌شود
                        if (!failed && !LiveTranslator.looksLikelyMistranslated(text, draft, tgt, from)) return;
                        // 🗄️ کشِ مشترکِ همه‌ی کاربرها (فقط برای متنِ بدونِ جمله‌ی اطراف): اگر قبلاً درست ترجمه شده، AI صدا زده نمی‌شود
                        final String sharedHit = ctx == null ? SharedTr.get(text, from, tgt) : null;
                        String out = sharedHit != null ? sharedHit
                                : ctx != null
                                ? (failed ? BubbleService.aiTranslateCtxStatic(text, from, tgt, ctx)
                                          : BubbleService.aiVerifyCtxStatic(text, from, tgt, draft, ctx))
                                : (failed ? BubbleService.aiTranslateStatic(text, from, tgt)
                                          : BubbleService.aiVerifyStatic(text, from, tgt, draft));
                        if (out != null) {
                            out = out.trim().replaceAll("^[\"'“”«»]+|[\"'“”«»]+$", "").trim();
                            boolean ok = out.equalsIgnoreCase("OK") || out.equalsIgnoreCase("OK.");
                            if (!out.isEmpty() && !ok && !out.equals(draft)
                                    && !LiveTranslator.isReasoningLeak(out)
                                    && !LiveTranslator.looksLikelyMistranslated(text, out, tgt, from)) {
                                better = out;
                                if (sharedHit == null && ctx == null) SharedTr.put(text, from, tgt, out);   // برای بقیه هم ذخیره شود
                            }
                        }
                    } catch (Throwable ignored) { }
                    if (better == null) return;
                    final String fb = better;
                    // ردیفی که در این فاصله با ↻ عوض شده دست نمی‌خورد
                    main.post(() -> { if (token == cur.getAsInt() && java.util.Objects.equals(r[1], draft)) fix.apply(tgt, fb); });
                });
            } catch (Exception ignored) { /* سرویس در حال بسته شدن است */ }
        }
    }

    private void startWholeReview(List<String[]> rows) {
        final int token = ++reviewSeq;
        reviewAi(() -> reviewSeq, token, selOrig, selSrc, rows, (lang, t) -> {
            if (popup == null || rowsBox == null) return;
            for (String[] r : wholeResults) if (r[0].equals(lang)) r[1] = t;
            fillRows(rowsBox, wholeResults);
            if (wordCard != null && wordCard.getVisibility() == View.VISIBLE && wordRows != null
                    && cardWord != null && cardWord.equals(selOrig)) {
                fillRows(wordRows, wholeResults);
                adoptMeaning(wholeResults);
            }
            placePopup();
        });
    }

    private void startWordReview(final int cardToken, final String word, final ArrayList<String[]> rows) {
        final int token = ++wordReviewSeq;
        reviewAi(() -> cardSeq == cardToken ? wordReviewSeq : -1, token, word, cardLang, rows, (lang, t) -> {
            if (wordRows == null || cardSeq != cardToken) return;
            for (String[] r : rows) if (r[0].equals(lang)) r[1] = t;
            fillRows(wordRows, rows);
            adoptMeaning(rows);
            placePopup();
        }, contextFor(cardLang, word));
    }

    private void finish(final String message) {
        main.post(() -> {
            hideHilite();
            busy = false;
            if (lens != null) lens.setBusy(false);
            toast(message);
            scheduleDock(2000);
        });
    }

    private static double dist(Rect r, float x, float y) {
        double dx = Math.max(Math.max(r.left - x, 0), x - r.right);
        double dy = Math.max(Math.max(r.top - y, 0), y - r.bottom);
        return Math.hypot(dx, dy);
    }

    // ───────────────────────── هایلایت + کادرِ ترجمه ─────────────────────────

    private void clearSelection() {
        main.removeCallbacks(cardTick);
        main.removeCallbacks(popupTick);
        popupBar = null;
        tvPin = null;
        reviewSeq++;
        cardSeq++;
        stopSpeech();
        if (selView != null) { try { wm.removeViewImmediate(selView); } catch (Exception ignored) {} selView = null; }
        langSeq++;
        popupHot = false;
        if (popup != null) {
            popup.animate().cancel();
            try { wm.removeViewImmediate(popup); } catch (Exception ignored) {}
            popup = null;
        }
        hideCloseTarget();
        rowsBox = null; wordCard = null; wordRows = null; opacityRow = null;
        langRow = null; fontRow = null; tvLangPill = null; tvFontBtn = null; opacityBar = null; bodyScroll = null;
        langChips.clear(); appFontChips.clear(); readChips = null;
        cardTerm = null; termSpeak = null; wordTerm = null; wordSpeak = null; tvRepeat = null; popupBg = null;
        stopIfIdle();
    }

    private void showSelection(RectF box, ArrayList<ElemInfo> elems, String orig, String src, List<String[]> results) {
        hideHilite();
        clearSelection();
        selBox = box;
        selSrc = src;
        cardLang = src;
        selOrig = orig;
        wholeResults.clear();
        wholeResults.addAll(results);

        // پنجره‌ی هایلایت: فقط به‌اندازه‌ی متن، تا بقیه‌ی صفحه لمس‌پذیر بماند
        int pad = dp(6);
        if (elems != null) {                       // متنِ انتخاب‌شده هایلایتی روی صفحه ندارد
        selView = new SelView(this, elems, (int) box.left - pad, (int) box.top - pad);
        selLp = new WindowManager.LayoutParams(
                (int) box.width() + 2 * pad, (int) box.height() + 2 * pad,
                WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY,
                WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE | WindowManager.LayoutParams.FLAG_LAYOUT_NO_LIMITS
                        | WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
                PixelFormat.TRANSLUCENT);
        selLp.gravity = Gravity.TOP | Gravity.START;
        selLp.x = (int) box.left - pad;
        selLp.y = (int) box.top - pad;
        try { wm.addView(selView, selLp); } catch (Exception ex) { selView = null; }
        }

        popupFree = false;
        buildPopup();
        int w = Math.min(capW - dp(16), dp(640));
        popupLp = new WindowManager.LayoutParams(w, ViewGroup.LayoutParams.WRAP_CONTENT,
                WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY,
                WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE | WindowManager.LayoutParams.FLAG_LAYOUT_NO_LIMITS
                        | WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL | WindowManager.LayoutParams.FLAG_WATCH_OUTSIDE_TOUCH
                        | WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
                PixelFormat.TRANSLUCENT);
        popupLp.gravity = Gravity.TOP | Gravity.START;
        try {
            wm.addView(popup, popupLp);
            placePopup();
        } catch (Exception ex) { popup = null; }
        bringLensToFront();
        armPopupTimer();
        if (elems != null) startWholeReview(results);
        // کادرِ «ذخیره برای داستان بعدی / گرامر / لایتنر» فقط وقتی باز می‌شود که کاربر روی لغت یا محدوده بزند (یا 📄)
    }

    private void placePopup() {
        if (popup == null || popupLp == null || selBox == null) return;
        int w = popupLp.width;
        int pad = dp(6), gap = dp(8);
        applyScrollMax();                                  // سقفِ ارتفاعِ بدنه را به پیش‌فرض برگردان؛ پایین‌تر در صورتِ نیاز کم می‌شود
        popup.measure(View.MeasureSpec.makeMeasureSpec(w, View.MeasureSpec.EXACTLY),
                View.MeasureSpec.makeMeasureSpec(0, View.MeasureSpec.UNSPECIFIED));
        int h = popup.getMeasuredHeight();
        int left, top;
        if (popupFree) {                                   // جای دلخواهِ کاربر
            left = Math.max(0, Math.min(capW - w, popupFreeX));
            top = Math.max(0, Math.min(capH - h, popupFreeY));
        } else {
            left = Math.max(dp(12), Math.min(capW - w - dp(12), (int) (selBox.centerX() - w / 2f)));
            final int topMin = dp(36), botMax = capH - dp(24);
            final int belowStart = (int) selBox.bottom + pad + gap;
            final int aboveEnd = (int) selBox.top - pad - gap;
            final int spaceBelow = botMax - belowStart;
            final int spaceAbove = aboveEnd - topMin;
            if (h <= spaceBelow) {
                top = belowStart;
            } else if (h <= spaceAbove) {
                top = aboveEnd - h;
            } else {
                // جا برای کلِ کادر نیست: کادر نباید روی متنِ هایلایت‌شده بیفتد (وگرنه نمی‌شود روی لغت زد)
                // و نباید از صفحه بیرون بزند (وگرنه دکمه‌های «افزودن به داستان / گرامر» دیده نمی‌شوند) ← بدنه‌ی اسکرولی کوتاه می‌شود.
                final boolean useBelow = spaceBelow >= spaceAbove;
                final int room = Math.max(useBelow ? spaceBelow : spaceAbove, dp(120));
                final int extra = h - room;
                if (extra > 0 && bodyScroll != null) {
                    int cur = bodyScroll.getMeasuredHeight();
                    bodyScroll.maxH = Math.max(dp(36), cur - extra);
                    bodyScroll.requestLayout();
                    popup.measure(View.MeasureSpec.makeMeasureSpec(w, View.MeasureSpec.EXACTLY),
                            View.MeasureSpec.makeMeasureSpec(0, View.MeasureSpec.UNSPECIFIED));
                    h = popup.getMeasuredHeight();
                }
                if (useBelow) top = Math.min(belowStart, Math.max(topMin, capH - dp(8) - h));
                else top = Math.max(topMin, aboveEnd - h);
            }
        }
        popupLp.x = left;
        popupLp.y = top;
        try { wm.updateViewLayout(popup, popupLp); } catch (Exception ignored) {}
    }

    /** رنگِ کادر (قابلِ تنظیم در اپ، مشترک با حبابِ ترجمه‌ی زنده)؛ پیش‌فرض سورمه‌ای. */
    private int panelRgb() { return prefs().getInt("panelColor", 0x1C2541) & 0xFFFFFF; }

    /** رنگِ کادرِ لغت: همان منطقِ حبابِ ترجمه‌ی زنده. */
    private int wordCardBgColor() {
        int c = panelRgb();
        if (c == 0x1C2541) return Color.parseColor("#26335F");
        int r = (c >> 16) & 0xFF, g = (c >> 8) & 0xFF, b = c & 0xFF;
        r += Math.round((255 - r) * 0.10f); g += Math.round((255 - g) * 0.10f); b += Math.round((255 - b) * 0.10f);
        return 0xFF000000 | (r << 16) | (g << 8) | b;
    }

    private TextView txt(String s, int color, float sp) {
        TextView t = new TextView(this);
        t.setText(s);
        t.setTextColor(color);
        t.setTextSize(sp);
        t.setTextAlignment(View.TEXT_ALIGNMENT_TEXT_START);
        t.setTextDirection(View.TEXT_DIRECTION_FIRST_STRONG);
        return t;
    }

    // ───────── آیکون‌های خطیِ برداری (همان‌هایی که در کادرِ ترجمه‌ی زنده‌ی BubbleService هست) ─────────
    // کدِ ایموجی با setText داده می‌شود و به آیکونِ برداری نگاشت می‌شود؛ رنگِ آیکون = رنگِ متنِ همان View.
    private static final float ICON_STROKE_DP = 1.7f;

    private final class IconText extends TextView {
        private static final int I_PLAY = 4, I_STOP = 6, I_REPLAY = 8, I_DROP = 10,
                I_SPEAKER = 14, I_DOC = 15, I_CLOSE = 16, I_PAUSE = 3, I_PIN = 11, I_TRASH = 12, I_REFRESH = 13, I_CHAT = 17, I_PLUS = 18, I_COPY = 19;
        private int icon;
        private String suffix;
        private float iconDp = 18f;
        private final Paint sp = new Paint(Paint.ANTI_ALIAS_FLAG);
        private final Paint tp = new Paint(Paint.ANTI_ALIAS_FLAG);
        private final Path p = new Path();
        private final RectF r = new RectF();

        IconText(Context c) {
            super(c);
            sp.setStyle(Paint.Style.STROKE);
            sp.setStrokeCap(Paint.Cap.ROUND);
            sp.setStrokeJoin(Paint.Join.ROUND);
            tp.setStyle(Paint.Style.FILL);
            tp.setTextAlign(Paint.Align.CENTER);
            tp.setTypeface(Typeface.DEFAULT_BOLD);
        }

        void setIconDp(float v) { iconDp = v; requestLayout(); invalidate(); }

        @Override public void setText(CharSequence t, BufferType type) {
            String k = t == null ? "" : t.toString();
            suffix = null;
            icon = iconFor(k);
            super.setText(icon != 0 ? "" : t, type);
            invalidate();
        }

        private int iconFor(String k) {
            if (k.startsWith("\u21BA")) { suffix = k.length() > 1 ? k.substring(1) : null; return I_REPLAY; }
            switch (k) {
                case "\u23F8": return I_PAUSE;
                case "\u25B6": return I_PLAY;
                case "\u23F9": return I_STOP;
                case "\uD83C\uDF13": return I_DROP;
                case "\uD83D\uDD0A": return I_SPEAKER;
                case "\uD83D\uDCC4": return I_DOC;
                case "\u2715": return I_CLOSE;
                case "\uD83D\uDCCC": return I_PIN;
                case "\uD83D\uDDD1": return I_TRASH;
                case "+": return I_PLUS;
                case "\u29C9": return I_COPY;
                case "\u21BB": return I_REFRESH;
                case "\uD83D\uDCAC": return I_CHAT;
                default: return 0;
            }
        }

        @Override protected void onMeasure(int wSpec, int hSpec) {
            if (icon == 0) { super.onMeasure(wSpec, hSpec); return; }
            int box = dp(iconDp);
            int w = Math.max(getMinWidth(), getPaddingLeft() + getPaddingRight() + box);
            int h = Math.max(getMinHeight(), getPaddingTop() + getPaddingBottom() + box);
            setMeasuredDimension(resolveSize(w, wSpec), resolveSize(h, hSpec));
        }

        @Override protected void onDraw(Canvas cv) {
            if (icon == 0) { super.onDraw(cv); return; }
            float box = dp(iconDp);
            float s = box / 24f;
            float cx = (getPaddingLeft() + getWidth() - getPaddingRight()) / 2f;
            float cy = (getPaddingTop() + getHeight() - getPaddingBottom()) / 2f;
            int col = getCurrentTextColor();
            sp.setColor(col);
            sp.setStrokeWidth(dp(ICON_STROKE_DP) / s);
            tp.setColor(col);
            cv.save();
            cv.translate(cx - box / 2f, cy - box / 2f);
            cv.scale(s, s);
            p.reset();
            switch (icon) {
                case I_PLAY:
                    p.moveTo(8f, 5.5f); p.lineTo(18.5f, 12f); p.lineTo(8f, 18.5f); p.close();
                    break;
                case I_PAUSE:
                    p.moveTo(9f, 6f); p.lineTo(9f, 18f);
                    p.moveTo(15f, 6f); p.lineTo(15f, 18f);
                    break;
                case I_STOP:
                    r.set(6.5f, 6.5f, 17.5f, 17.5f);
                    p.addRoundRect(r, 2f, 2f, Path.Direction.CW);
                    break;
                case I_REPLAY:
                    r.set(5f, 6f, 19f, 20f);
                    p.arcTo(r, -100f, 300f, true);
                    p.moveTo(14.66f, 8.48f); p.lineTo(10.79f, 6.11f); p.lineTo(13.62f, 2.56f);
                    break;
                case I_DROP:
                    p.moveTo(12f, 4f);
                    p.cubicTo(9f, 7.5f, 6.5f, 10.5f, 6.5f, 14f);
                    p.cubicTo(6.5f, 17.3f, 9f, 20f, 12f, 20f);
                    p.cubicTo(15f, 20f, 17.5f, 17.3f, 17.5f, 14f);
                    p.cubicTo(17.5f, 10.5f, 15f, 7.5f, 12f, 4f);
                    p.close();
                    p.moveTo(9.6f, 14.6f); p.quadTo(9.6f, 16.6f, 11.6f, 17.2f);
                    break;
                case I_SPEAKER:
                    p.moveTo(4f, 10f); p.lineTo(8f, 10f); p.lineTo(13f, 6f); p.lineTo(13f, 18f);
                    p.lineTo(8f, 14f); p.lineTo(4f, 14f); p.close();
                    r.set(9.5f, 8.5f, 16.5f, 15.5f);
                    p.arcTo(r, -45f, 90f, true);
                    r.set(6f, 5f, 20f, 19f);
                    p.arcTo(r, -45f, 90f, true);
                    break;
                case I_DOC:
                    p.moveTo(7f, 3.5f); p.lineTo(14f, 3.5f); p.lineTo(18.5f, 8f); p.lineTo(18.5f, 20.5f);
                    p.lineTo(7f, 20.5f); p.close();
                    p.moveTo(14f, 3.5f); p.lineTo(14f, 8f); p.lineTo(18.5f, 8f);
                    p.moveTo(9.5f, 12.5f); p.lineTo(16f, 12.5f);
                    p.moveTo(9.5f, 16f); p.lineTo(16f, 16f);
                    break;
                case I_PIN:
                    p.moveTo(9f, 4f); p.lineTo(15f, 4f);
                    p.moveTo(10f, 4f); p.lineTo(10f, 10f); p.lineTo(7.5f, 13f); p.lineTo(16.5f, 13f);
                    p.lineTo(14f, 10f); p.lineTo(14f, 4f);
                    p.moveTo(12f, 13f); p.lineTo(12f, 20f);
                    break;
                case I_TRASH:
                    p.moveTo(5f, 7f); p.lineTo(19f, 7f);
                    p.moveTo(9.5f, 7f); p.lineTo(9.5f, 4.8f); p.lineTo(14.5f, 4.8f); p.lineTo(14.5f, 7f);
                    p.moveTo(6.5f, 7f); p.lineTo(7.5f, 19f); p.lineTo(16.5f, 19f); p.lineTo(17.5f, 7f);
                    p.moveTo(10f, 10.5f); p.lineTo(10f, 16f);
                    p.moveTo(14f, 10.5f); p.lineTo(14f, 16f);
                    break;
                case I_PLUS:
                    p.moveTo(12f, 5f); p.lineTo(12f, 19f);
                    p.moveTo(5f, 12f); p.lineTo(19f, 12f);
                    break;
                case I_COPY:
                    r.set(9f, 9f, 19f, 20f);
                    p.addRoundRect(r, 2f, 2f, Path.Direction.CW);
                    p.moveTo(15f, 5f); p.lineTo(7f, 5f);
                    p.quadTo(5f, 5f, 5f, 7f); p.lineTo(5f, 16f);
                    break;
                case I_REFRESH:
                    r.set(5f, 5f, 19f, 19f);
                    p.arcTo(r, -40f, 275f, true);
                    p.moveTo(5.49f, 4.1f); p.lineTo(10.61f, 4.43f); p.lineTo(9.17f, 9.35f);
                    break;
                case I_CHAT:   // 💬 حبابِ گفتگو (خطی)
                    p.moveTo(7f, 5f); p.lineTo(17f, 5f);
                    p.cubicTo(18.7f, 5f, 20f, 6.3f, 20f, 8f);
                    p.lineTo(20f, 12.5f);
                    p.cubicTo(20f, 14.2f, 18.7f, 15.5f, 17f, 15.5f);
                    p.lineTo(11.5f, 15.5f); p.lineTo(7.5f, 19f); p.lineTo(7.5f, 15.5f);
                    p.lineTo(7f, 15.5f);
                    p.cubicTo(5.3f, 15.5f, 4f, 14.2f, 4f, 12.5f);
                    p.lineTo(4f, 8f);
                    p.cubicTo(4f, 6.3f, 5.3f, 5f, 7f, 5f);
                    p.close();
                    p.moveTo(8.5f, 10.2f); p.lineTo(15.5f, 10.2f);
                    break;
                case I_CLOSE:
                    p.moveTo(6.5f, 6.5f); p.lineTo(17.5f, 17.5f);
                    p.moveTo(17.5f, 6.5f); p.lineTo(6.5f, 17.5f);
                    break;
                default:
                    break;
            }
            cv.drawPath(p, sp);
            if (icon == I_REPLAY && suffix != null) {
                tp.setTextSize("\u221E".equals(suffix) ? 10f : 8.5f);
                cv.drawText(suffix, 12f, "\u221E".equals(suffix) ? 16.4f : 16f, tp);
            }
            cv.restore();
        }
    }

    private TextView headBtn(String s, View.OnClickListener l) {
        // آیکونِ خطیِ برداری (مثلِ کادرِ ترجمه‌ی زنده) — به‌جای ایموجیِ نارنجی
        IconText t = new IconText(this);
        t.setText(s);
        t.setTextColor(Color.WHITE);
        t.setTextSize(17);
        t.setTextAlignment(View.TEXT_ALIGNMENT_TEXT_START);
        t.setTextDirection(View.TEXT_DIRECTION_FIRST_STRONG);
        t.setGravity(Gravity.CENTER);
        t.setMinWidth(dp(40));
        t.setMinHeight(dp(36));
        t.setOnClickListener(l);
        return t;
    }

    private TextView speakBtn() {
        IconText t = (IconText) headBtn("\uD83D\uDD0A", null);
        t.setIconDp(20f);
        return t;
    }

    private LinearLayout.LayoutParams matchWrap(int topDp) {
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        lp.topMargin = dp(topDp);
        return lp;
    }

    private void applyPopupAlpha() {
        if (popupBg == null) return;
        int a = Math.round(Math.max(0f, Math.min(1f, panelAlpha)) * 255f);
        popupBg.setColor((a << 24) | panelRgb());
    }

    private void buildPopup() {
        fonts().load();
        panelAlpha = Math.max(0f, Math.min(1f, prefs().getFloat("panelAlphaV2", 1f)));
        popupHFrac = Math.max(POPUP_H_MIN, Math.min(POPUP_H_MAX, prefs().getFloat("magHFrac", POPUP_H_DEFAULT)));
        popup = new LinearLayout(this) {
            private boolean outDown;
            private int outSeq;
            private float outX, outY;
            @Override public boolean dispatchTouchEvent(MotionEvent ev) {
                int a = ev.getActionMasked();
                if (a == MotionEvent.ACTION_OUTSIDE) {                 // لمس بیرونِ کادر (روی صفحه‌ی برنامه‌ی زیرین)
                    onOutsideTouch(ev);
                    return false;
                }
                if (a == MotionEvent.ACTION_DOWN || a == MotionEvent.ACTION_UP) armPopupTimer();   // هر لمس شمارش را از نو می‌کند
                if (a == MotionEvent.ACTION_DOWN) {
                    // ضربه داخلِ کادرِ ترجمه ولی بیرونِ کادرِ لغت (روی جای غیرِ دکمه) → کادرِ لغت بسته شود
                    outDown = wordCard != null && wordCard.getVisibility() == View.VISIBLE
                            && !rawInside(wordCard, ev) && !hitsClickable(this, ev.getRawX(), ev.getRawY());
                    outSeq = cardSeq; outX = ev.getRawX(); outY = ev.getRawY();
                }
                boolean res = super.dispatchTouchEvent(ev);
                if (a == MotionEvent.ACTION_CANCEL) outDown = false;
                if (a == MotionEvent.ACTION_UP && outDown) {
                    outDown = false;
                    float slop = ViewConfiguration.get(MagnifierService.this).getScaledTouchSlop();
                    if (Math.hypot(ev.getRawX() - outX, ev.getRawY() - outY) <= slop && cardSeq == outSeq
                            && wordCard != null && wordCard.getVisibility() == View.VISIBLE) {
                        main.post(() -> closeWordCard());
                    }
                }
                return res;
            }
        };
        popup.setOrientation(LinearLayout.VERTICAL);
        popupBg = new GradientDrawable();
        popupBg.setCornerRadius(dp(16));
        popupBg.setStroke(dp(1), COLOR_GOLD);
        popup.setBackground(popupBg);
        PanelContrast.watch(popup, this::panelRgb);
        applyPopupAlpha();
        popup.setPadding(dp(12), dp(4), dp(10), dp(12));
        popup.setClipToPadding(false);               // نوارِ دستگیره تا لبه‌ها (بیرون از padding) کشیده می‌شود
        popup.setClipToOutline(true);                // و گوشه‌های گردِ کادر آن را می‌برد
        popup.setElevation(dp(10));

        // نوارِ ابزار: 🔁 تکرار · 🌓 شفافیت · Aa فونت · 🌐 زبان‌ها · ✕ بستن
        // (فضای خالیِ نوار = دستگیره‌ی جابه‌جایی: بکش تا کادر هرجا خواستی برود)
        LinearLayout bar = new LinearLayout(this);
        bar.setOrientation(LinearLayout.HORIZONTAL);
        bar.setGravity(Gravity.CENTER_VERTICAL);
        bar.setLayoutDirection(View.LAYOUT_DIRECTION_LTR);
        // 🔁 تکرار و Aa فونت به نوارِ پایینِ کادر (کنار A−/A+) رفتند — makeGrip()
        tvRepeat = headBtn("\u21BA", v -> cycleRepeat());
        tvFontBtn = buildFontButton();
        bar.addView(headBtn("\uD83C\uDF13", v -> toggleOpacityRow()));

        // 🌐 «▾ FA / ES» = دکمه‌ی انتخابِ زبان‌های ترجمه (بزن → ردیفِ زبان‌ها باز می‌شود)
        tvLangPill = new TextView(this);
        tvLangPill.setTextColor(COLOR_GOLD);
        tvLangPill.setTextSize(TypedValue.COMPLEX_UNIT_SP, 11);
        tvLangPill.setTypeface(Typeface.DEFAULT_BOLD);
        tvLangPill.setSingleLine(true);
        tvLangPill.setEllipsize(TextUtils.TruncateAt.MIDDLE);
        tvLangPill.setGravity(Gravity.CENTER);
        tvLangPill.setPadding(dp(8), dp(8), dp(8), dp(8));
        tvLangPill.setContentDescription(msg("زبان‌های ترجمه — برای تغییر بزنید",
                "Translation languages — tap to change"));
        tvLangPill.setOnClickListener(v -> toggleRow(langRow));
        LinearLayout langWrap = new LinearLayout(this);
        langWrap.setOrientation(LinearLayout.HORIZONTAL);
        langWrap.setLayoutDirection(View.LAYOUT_DIRECTION_LTR);
        langWrap.setGravity(Gravity.CENTER_VERTICAL);
        langWrap.addView(tvLangPill, new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT));
        LinearLayout.LayoutParams wrapLp = new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f);
        wrapLp.setMarginStart(dp(4));
        bar.addView(langWrap, wrapLp);
        TextView chatBtn = headBtn("\uD83D\uDCAC", v -> openChat());   // 💬 گفتگو با AI درباره‌ی این متن
        chatBtn.setContentDescription(msg("گفتگو درباره‌ی این متن", "Chat about this text"));
        bar.addView(chatBtn);
        final TextView lessonBtn = headBtn("\uD83C\uDF93", v -> openLessonBuilder());   // 👑 فقط مدیر
        lessonBtn.setContentDescription(msg("از این موضوع درس بساز", "Build a lesson from this"));
        lessonBtn.setVisibility(View.GONE);
        bar.addView(lessonBtn);
        new Thread(() -> {
            final boolean admin = WorkerAuthNative.isAdmin(http);
            main.post(() -> { if (admin) lessonBtn.setVisibility(View.VISIBLE); });
        }, "lesson-admin").start();
        bar.addView(headBtn("\u2715", v -> clearSelection()));
        bar.setOnTouchListener(new PopupMover());
        popup.addView(bar);
        updateRepeatButton();

        // ردیف‌های بازشونده (فقط یکی باز می‌ماند): زبان‌ها · فونت · شفافیت
        popup.addView(buildLangRow(), matchWrap(0));
        popup.addView(buildFontRow(), matchWrap(0));

        opacityRow = new LinearLayout(this);
        opacityRow.setOrientation(LinearLayout.HORIZONTAL);
        opacityRow.setGravity(Gravity.CENTER_VERTICAL);
        opacityRow.setLayoutDirection(View.LAYOUT_DIRECTION_LTR);
        opacityRow.setVisibility(View.GONE);
        opacityBar = new SeekBar(this);
        opacityBar.setMax(100);
        opacityBar.setProgress(Math.round(panelAlpha * 100f));
        opacityBar.setProgressTintList(android.content.res.ColorStateList.valueOf(COLOR_GOLD));
        opacityBar.setThumbTintList(android.content.res.ColorStateList.valueOf(COLOR_GOLD));
        final TextView pct = txt(Math.round(panelAlpha * 100f) + "%", Color.WHITE, 12);
        pct.setMinWidth(dp(44));
        pct.setGravity(Gravity.CENTER);
        opacityBar.setOnSeekBarChangeListener(new SeekBar.OnSeekBarChangeListener() {
            @Override public void onProgressChanged(SeekBar sb, int progress, boolean fromUser) {
                panelAlpha = progress / 100f;
                pct.setText(progress + "%");
                applyPopupAlpha();
            }
            @Override public void onStartTrackingTouch(SeekBar sb) {}
            @Override public void onStopTrackingTouch(SeekBar sb) {
                prefs().edit().putFloat("panelAlphaV2", panelAlpha).apply();
            }
        });
        opacityRow.addView(opacityBar, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
        opacityRow.addView(pct);
        popup.addView(opacityRow, matchWrap(0));

        // بدنه‌ی قابلِ اسکرول (ارتفاعش با دستگیره‌ی پایین تنظیم می‌شود): متنِ اصلی + 🔊 و ترجمه‌ها
        bodyScroll = new MaxHScroll(this);
        bodyScroll.setOverScrollMode(View.OVER_SCROLL_NEVER);
        bodyScroll.setVerticalScrollBarEnabled(false);
        LinearLayout body = new LinearLayout(this);
        body.setOrientation(LinearLayout.VERTICAL);

        LinearLayout head = new LinearLayout(this);
        head.setOrientation(LinearLayout.HORIZONTAL);
        head.setGravity(Gravity.CENTER_VERTICAL);
        cardTerm = txt(selOrig, Color.WHITE, 16);
        fonts().style(cardTerm, 16, true);
        makePickable(cardTerm, selSrc);
        head.addView(cardTerm, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
        termSpeak = speakBtn();
        termSpeak.setOnClickListener(v -> toggleSpeak(termSpeak, selOrig, selSrc, wholeResults));
        head.addView(termSpeak);
        body.addView(head, matchWrap(2));

        // ترجمه به همه‌ی زبان‌های انتخابی (هر ردیف 🔊 دارد)
        rowsBox = new LinearLayout(this);
        rowsBox.setOrientation(LinearLayout.VERTICAL);
        body.addView(rowsBox, matchWrap(0));
        fillRows(rowsBox, wholeResults);
        bodyScroll.addView(body, new ViewGroup.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));
        popup.addView(bodyScroll, matchWrap(2));

        // کادرِ لغت (اول بسته): لغت/محدوده + ترجمه‌ها + «ذخیره برای داستان بعدی / گرامر / لایتنر»
        buildWordCard();
        popup.addView(wordCard);

        TextView hint = txt(msg("روی یک لغت یا محدوده‌ی هایلایت‌شده بزنید (انگشت را روی چند لغت بکشید)",
                "Tap a word, or drag across several words in the highlighted text"),
                Color.parseColor("#8F98B8"), 11);
        popup.addView(hint, matchWrap(8));

        // 🗑 بستن/پاک‌کردنِ کادر و 📌 «باز بمان» — پایین-راستِ کادر (مثلِ کادرِ ترجمه‌ی زنده)
        magKeepOpen = prefs().getBoolean("magKeepOpen2", true);
        LinearLayout pinRow = new LinearLayout(this);
        pinRow.setOrientation(LinearLayout.HORIZONTAL);
        pinRow.setLayoutDirection(View.LAYOUT_DIRECTION_LTR);
        pinRow.setGravity(Gravity.CENTER_VERTICAL);
        pinRow.addView(new View(this), new LinearLayout.LayoutParams(0, 1, 1f));
        TextView tvCompose = new IconText(this);
        tvCompose.setText("+");
        tvCompose.setTextColor(Color.WHITE);
        tvCompose.setTextSize(TypedValue.COMPLEX_UNIT_SP, 13);
        tvCompose.setGravity(Gravity.CENTER);
        tvCompose.setPadding(dp(8), dp(3), dp(8), dp(3));
        tvCompose.setAlpha(0.8f);
        tvCompose.setContentDescription(msg("نوشتن و ترجمه‌ی پاسخ", "Write a translated reply"));
        tvCompose.setOnClickListener(v -> openCompose());
        pinRow.addView(tvCompose);
        TextView tvClear = new IconText(this);
        tvClear.setText("\uD83D\uDDD1");
        tvClear.setTextColor(Color.WHITE);
        tvClear.setTextSize(TypedValue.COMPLEX_UNIT_SP, 13);
        tvClear.setGravity(Gravity.CENTER);
        tvClear.setPadding(dp(8), dp(3), dp(8), dp(3));
        tvClear.setAlpha(0.8f);
        tvClear.setContentDescription(msg("بستنِ کادر", "Close"));
        tvClear.setOnClickListener(v -> clearSelection());
        pinRow.addView(tvClear);
        TextView tvSave = new IconText(this);
        tvSave.setText("\uD83D\uDD16");
        tvSave.setTextSize(TypedValue.COMPLEX_UNIT_SP, 13);
        tvSave.setGravity(Gravity.CENTER);
        tvSave.setPadding(dp(8), dp(3), dp(8), dp(3));
        tvSave.setContentDescription(msg("ذخیره‌ی متن", "Save text"));
        tvSave.setOnClickListener(v -> saveLensText());
        pinRow.addView(tvSave);
        tvPin = new IconText(this);
        tvPin.setText("\uD83D\uDCCC");
        tvPin.setTextSize(TypedValue.COMPLEX_UNIT_SP, 13);
        tvPin.setGravity(Gravity.CENTER);
        tvPin.setPadding(dp(8), dp(3), dp(8), dp(3));
        tvPin.setContentDescription(msg("باز بماند", "Keep open"));
        tvPin.setOnClickListener(v -> toggleKeepOpen());
        updatePinUi();
        pinRow.addView(tvPin);
        popup.addView(pinRow, matchWrap(2));

        // نوارِ باریکِ طلاییِ شمارشِ بسته‌شدنِ خودکارِ کادر
        popupBar = new View(this);
        GradientDrawable pbg = new GradientDrawable();
        pbg.setColor(COLOR_GOLD);
        pbg.setCornerRadius(dp(2));
        popupBar.setBackground(pbg);
        LinearLayout.LayoutParams pbLp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, dp(2));
        pbLp.topMargin = dp(6);
        popup.addView(popupBar, pbLp);

        // نوارِ دستگیره (پایینِ کادر): کشیدنِ عمودی = ارتفاع ، افقی = جابه‌جایی ، A−/A+ = اندازه‌ی متن
        View grip = makeGrip();
        LinearLayout.LayoutParams gLp = new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, dp(30));
        gLp.setMargins(-dp(12), dp(8), -dp(10), -dp(12));
        popup.addView(grip, gLp);

        applyScrollMax();
        refreshLangPill();
        refreshFontChips();
        paintFontButton();
    }

    private void toggleOpacityRow() { toggleRow(opacityRow); }

    // ───────── ➕ نوشتنِ پاسخ: تایپ ← ترجمه‌ی زنده ← کپی ─────────
    // ترجمه‌ی پیامِ خصوصیِ کاربر هیچ‌وقت در کشِ مشترک (SharedTr) ذخیره نمی‌شود.
    private static final long COMPOSE_DEBOUNCE_MS = 900;
    private LinearLayout composeBox;
    private EditText composeInput;
    private TextView composeOut, composeLang;
    private LinearLayout composeMain, composeExtra;   // کادرِ زبانِ ذره‌بین · بقیه‌ی زبان‌ها (بیرون از کادر)
    private String composeTo = "en", composeDraft = "";
    private String composeSrcText = "", composeResult = "";   // آخرین متنی که ترجمه شد و ترجمه‌اش
    private int composeSeq = 0;
    private boolean composeCopyWaiting = false;
    private final Runnable composeRun = () -> translateCompose();
    private String composeResultLang = "";                     // زبانِ ترجمه‌ی داخلِ کادر (برای 🔊)
    private static final String COMPOSE_SPEAK_TAG = "composeSpeak";

    /** 🔊 کنارِ جمله‌های چتِ ذره‌بین. */
    private TextView composeSpeakBtn(float iconDp) {
        TextView b = speakBtn();
        ((IconText) b).setIconDp(iconDp);
        b.setTag(COMPOSE_SPEAK_TAG);
        b.setContentDescription(msg("خواندن", "Read aloud"));
        return b;
    }

    /** اگر یکی از 🔊های چت در حالِ خواندن است، قطع شود (ردیف عوض یا بسته می‌شود). */
    private void stopComposeSpeech() {
        if (speakingBtn != null && COMPOSE_SPEAK_TAG.equals(speakingBtn.getTag())) stopSpeech();
    }

    private void openCompose() {
        final String screenLang = selSrc;
        // 🔖 متنِ زیرِ ذره‌بین و ترجمه‌هایش پیش از پاک‌شدنِ انتخاب نگه داشته می‌شود
        final String lensText = selOrig == null ? "" : selOrig.replaceAll("\\s+", " ").trim();
        final JSONObject lensTr = new JSONObject();
        for (String[] r : wholeResults) putTr(lensTr, r[0], r[1]);
        clearSelection();
        closeCompose();
        composeLensText = lensText;
        composeLensLang = screenLang;
        composeLensTr = lensTr;
        composeTo = screenLang;                               // پیش‌فرض: زبانِ متنی که روی صفحه خوانده شد
        final Context themed = new ContextThemeWrapper(this, android.R.style.Theme_DeviceDefault);

        composeBox = new LinearLayout(this) {
            @Override public boolean dispatchKeyEvent(KeyEvent e) {
                if (e.getKeyCode() == KeyEvent.KEYCODE_BACK) {
                    if (e.getAction() == KeyEvent.ACTION_UP) closeCompose();
                    return true;
                }
                return super.dispatchKeyEvent(e);
            }
        };
        composeBox.setOrientation(LinearLayout.VERTICAL);
        composeBox.setPadding(dp(10), dp(4), dp(8), dp(6));
        GradientDrawable bg = new GradientDrawable();
        bg.setCornerRadius(dp(14));
        bg.setColor(0xF2000000 | panelRgb());
        bg.setStroke(dp(1), Color.parseColor("#66C9A227"));
        composeBox.setBackground(bg);
        PanelContrast.watch(composeBox, this::panelRgb);

        LinearLayout top = new LinearLayout(this);
        top.setOrientation(LinearLayout.HORIZONTAL);
        top.setLayoutDirection(View.LAYOUT_DIRECTION_LTR);
        top.setGravity(Gravity.CENTER_VERTICAL);
        composeLang = txt("", COLOR_GOLD, 11);
        composeLang.setTypeface(Typeface.DEFAULT_BOLD);
        composeLang.setPadding(dp(4), dp(6), dp(12), dp(6));
        composeLang.setContentDescription(msg("زبانِ ترجمه — برای تغییر بزنید", "Translate to — tap to change"));
        composeLang.setOnClickListener(v -> cycleComposeLang());
        top.addView(composeLang);
        top.addView(new View(this), new LinearLayout.LayoutParams(0, 1, 1f));
        TextView x = headBtn("\u2715", v -> closeCompose());
        ((IconText) x).setIconDp(13f);
        x.setMinHeight(dp(28));
        top.addView(x);
        composeBox.addView(top);

        composeMain = new LinearLayout(this);
        composeMain.setOrientation(LinearLayout.HORIZONTAL);
        composeMain.setLayoutDirection(View.LAYOUT_DIRECTION_LTR);
        composeMain.setGravity(Gravity.CENTER_VERTICAL);
        composeMain.setPadding(dp(8), dp(5), dp(8), dp(5));
        GradientDrawable mbg = new GradientDrawable();
        mbg.setCornerRadius(dp(10));
        mbg.setColor(Color.parseColor("#14FFFFFF"));
        mbg.setStroke(dp(1), Color.parseColor("#66C9A227"));
        composeMain.setBackground(mbg);
        composeOut = txt("", Color.WHITE, 15);
        composeOut.setMaxLines(4);
        composeOut.setMovementMethod(new android.text.method.ScrollingMovementMethod());
        composeMain.addView(composeOut, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
        // کپیِ ترجمه‌ی اصلی، کنارِ خودِ ترجمه (نه کنارِ متنِ تایپ‌شده)
        TextView copy = headBtn("\u29C9", v -> copyCompose());
        ((IconText) copy).setIconDp(17f);
        copy.setTextColor(COLOR_GOLD);
        copy.setContentDescription(msg("کپیِ ترجمه", "Copy translation"));
        composeMain.addView(copy);
        final TextView mainSp = composeSpeakBtn(18f);
        mainSp.setOnClickListener(v -> {
            // فقط وقتی ترجمه‌ی نمایش‌داده‌شده آماده است
            if (composeOut != null && composeResult.contentEquals(composeOut.getText()))
                toggleSpeak(mainSp, composeResult, composeResultLang);
        });
        composeMain.addView(mainSp);
        composeMain.setVisibility(View.GONE);
        composeBox.addView(composeMain, matchWrap(0));

        composeExtra = new LinearLayout(this);
        composeExtra.setOrientation(LinearLayout.VERTICAL);
        composeBox.addView(composeExtra, matchWrap(2));

        LinearLayout line = new LinearLayout(this);
        line.setOrientation(LinearLayout.HORIZONTAL);
        line.setLayoutDirection(View.LAYOUT_DIRECTION_LTR);
        line.setGravity(Gravity.CENTER_VERTICAL);
        composeInput = new EditText(themed);
        composeInput.setHint(msg("پیامت را بنویس…", "Type your message…"));
        composeInput.setTextColor(Color.WHITE);
        composeInput.setHintTextColor(Color.parseColor("#8F98B8"));
        composeInput.setTextSize(TypedValue.COMPLEX_UNIT_SP, 15);
        composeInput.setTextDirection(View.TEXT_DIRECTION_FIRST_STRONG);
        composeInput.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_FLAG_MULTI_LINE
                | InputType.TYPE_TEXT_FLAG_CAP_SENTENCES);
        composeInput.setMaxLines(3);
        composeInput.setBackground(null);
        composeInput.setPadding(dp(4), dp(6), dp(4), dp(6));
        composeInput.setText(composeDraft);
        composeInput.setSelection(composeInput.length());
        composeInput.addTextChangedListener(new TextWatcher() {
            @Override public void beforeTextChanged(CharSequence s, int a, int b, int c) {}
            @Override public void onTextChanged(CharSequence s, int a, int b, int c) {}
            @Override public void afterTextChanged(Editable s) {
                composeDraft = s.toString();
                scheduleCompose(COMPOSE_DEBOUNCE_MS);
            }
        });
        line.addView(composeInput, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
        final TextView inSp = composeSpeakBtn(18f);
        inSp.setOnClickListener(v -> {
            if (composeInput == null) return;
            String typed = composeInput.getText().toString().trim();
            if (typed.isEmpty()) return;
            String lang = arabicScriptLang(typed, sourceLang());
            if (lang == null) lang = LangDetect.detect(typed);
            if (lang == null || lang.isEmpty() || "auto".equals(lang)) lang = composeTo;
            toggleSpeak(inSp, typed, lang);
        });
        line.addView(inSp);
        composeBox.addView(line, matchWrap(0));

        WindowManager.LayoutParams lp = new WindowManager.LayoutParams(
                Math.min(capW - dp(16), dp(560)), ViewGroup.LayoutParams.WRAP_CONTENT,
                WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY,
                WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL,     // فوکوس‌پذیر (کیبورد)، بقیه‌ی صفحه لمس‌پذیر
                PixelFormat.TRANSLUCENT);
        lp.gravity = Gravity.BOTTOM | Gravity.CENTER_HORIZONTAL;
        lp.y = dp(8);
        lp.softInputMode = WindowManager.LayoutParams.SOFT_INPUT_ADJUST_RESIZE
                | WindowManager.LayoutParams.SOFT_INPUT_STATE_VISIBLE;
        try { wm.addView(composeBox, lp); }
        catch (Exception e) { composeBox = null; toast(msg("باز نشد", "Could not open")); return; }

        paintComposeLang();
        final EditText in = composeInput;
        in.requestFocus();
        main.postDelayed(() -> {
            if (in != composeInput) return;
            InputMethodManager imm = (InputMethodManager) getSystemService(Context.INPUT_METHOD_SERVICE);
            if (imm != null) imm.showSoftInput(in, InputMethodManager.SHOW_IMPLICIT);
        }, 200);
        if (!composeDraft.trim().isEmpty()) scheduleCompose(0);
    }

    private String composeLensText = "", composeLensLang = "en";
    private JSONObject composeLensTr = new JSONObject();
    private List<String[]> composeRows;

    private static void putTr(JSONObject o, String lang, String text) {
        String t = text == null ? "" : text.trim();
        if (lang == null || lang.isEmpty() || t.isEmpty() || "—".equals(t) || "…".equals(t)) return;
        try { o.put(lang, t); } catch (Exception ignored) {}
    }

    /** ذخیره‌ی خودکار در «ذخیره‌شده‌ها ← متن»: متنِ ذره‌بین + متنی که کاربر واقعاً تایپ کرده + ترجمه‌ها. */
    private void saveLensReply() {
        if (composeInput == null || composeLensText.isEmpty()) return;
        final String typed = composeInput.getText().toString().replaceAll("\\s+", " ").trim();
        if (typed.isEmpty()) return;
        try {
            JSONObject tr = new JSONObject();
            if (typed.equals(composeSrcText.replaceAll("\\s+", " ").trim()) && composeRows != null)
                for (String[] r : composeRows) putTr(tr, r[0], r[1]);
            String lang = composeLensLang == null || composeLensLang.isEmpty() || "auto".equals(composeLensLang)
                    ? "en" : composeLensLang;
            String sid = Integer.toHexString(composeLensText.hashCode());
            JSONObject item = new JSONObject()
                    .put("key", "lens|" + sid + "|" + Integer.toHexString(typed.hashCode()))
                    .put("lens", true)
                    .put("sid", sid)
                    .put("lang", lang)
                    .put("text", composeLensText)
                    .put("tr", composeLensTr)
                    .put("reply", typed)
                    .put("replyTr", tr)
                    .put("rev", System.currentTimeMillis());
            if (YtSaved.add(this, item)) BubblePlugin.notifyWordQueued();
        } catch (Throwable ignored) {}
    }

    /** 🔖 متنِ ذره‌بین و ترجمه‌هایش → «ذخیره‌شده‌ها ← متن» روی همین گوشی (بدونِ اشتراک‌گذاری). */
    private void saveLensText() {
        final String text = selOrig == null ? "" : selOrig.replaceAll("\\s+", " ").trim();
        boolean ok = false;
        if (!text.isEmpty()) {
            try {
                JSONObject tr = new JSONObject();
                for (String[] r : wholeResults) putTr(tr, r[0], r[1]);
                String sid = Integer.toHexString(text.hashCode());
                ok = YtSaved.add(this, new JSONObject()
                        .put("key", "lens|" + sid + "|save")
                        .put("lens", true)
                        .put("save", true)
                        .put("sid", sid)
                        .put("lang", selSrc == null || selSrc.isEmpty() || "auto".equals(selSrc) ? "en" : selSrc)
                        .put("text", text)
                        .put("tr", tr)
                        .put("rev", System.currentTimeMillis()));
                if (ok) BubblePlugin.notifyWordQueued();
            } catch (Throwable ignored) {}
        }
        toast(ok ? msg("ذخیره شد", "Saved") : msg("ذخیره نشد", "Save failed"));
    }

    private void closeCompose() {
        stopComposeSpeech();
        saveLensReply();
        composeRows = null;
        main.removeCallbacks(composeRun);
        composeSeq++;
        composeCopyWaiting = false;
        composeSrcText = ""; composeResult = "";
        if (composeBox != null) {
            try { wm.removeViewImmediate(composeBox); } catch (Exception ignored) {}
        }
        composeBox = null; composeInput = null; composeOut = null; composeLang = null;
        composeMain = null; composeExtra = null;
        stopIfIdle();
    }

    private void paintComposeLang() {
        if (composeLang != null) composeLang.setText("\u2192 " + composeTo.toUpperCase(Locale.ROOT) + " \u25BE");
    }

    /** ضربه روی «→ EN»: بینِ زبانِ متنِ صفحه و زبان‌های انتخابیِ کاربر می‌چرخد. */
    private void cycleComposeLang() {
        ArrayList<String> list = pickedTargets();
        if (!list.contains(selSrc)) list.add(0, selSrc);
        composeTo = list.get((list.indexOf(composeTo) + 1) % list.size());
        composeSrcText = ""; composeResult = "";
        paintComposeLang();
        scheduleCompose(0);
    }

    private void scheduleCompose(long delay) {
        main.removeCallbacks(composeRun);
        composeSeq++;                       // ترجمه‌ی در راهِ متنِ قبلی دیگر نشان داده نشود
        composeCopyWaiting = false;
        main.postDelayed(composeRun, delay);
    }

    private void translateCompose() {
        main.removeCallbacks(composeRun);
        if (composeInput == null) return;
        final String text = composeInput.getText().toString().trim();
        final int my = ++composeSeq;
        stopComposeSpeech();
        composeExtra.removeAllViews();
        if (text.isEmpty()) {
            composeSrcText = ""; composeResult = "";
            composeMain.setVisibility(View.GONE);
            return;
        }
        final String to = composeTo;
        final ArrayList<String> picked = pickedTargets();
        final String saved = sourceLang();
        composeOut.setText("\u2026");
        composeMain.setVisibility(View.VISIBLE);
        aiPool.execute(() -> {
            String det = arabicScriptLang(text, saved);
            if (det == null) det = LangDetect.detect(text);
            final String from = det == null || det.isEmpty() ? "auto" : det;
            // زبانِ ذره‌بین (داخلِ کادر) + بقیه‌ی زبان‌های انتخابی؛ هر زبان فقط یک بار، زبانِ تایپ‌شده هیچ‌وقت
            String primary = to;
            if (primary.equals(from)) {
                for (String t : picked) if (!t.equals(from)) { primary = t; break; }
            }
            final ArrayList<String> want = new ArrayList<>();
            want.add(primary);
            for (String t : picked) if (!want.contains(t) && !t.equals(from)) want.add(t);
            final ArrayList<String> ask = new ArrayList<>(want);
            ask.remove(from);
            java.util.Map<String, String> ai = new java.util.HashMap<>();
            if (!ask.isEmpty()) {
                try { ai = LiveTranslator.parseMulti(BubbleService.aiReplyStatic(text, from, ask), ask, text, from); }
                catch (Throwable ignored) {}          // Groq و DeepSeek جواب ندادند → MLKit ← رایگان
            }
            final ArrayList<String[]> rows = new ArrayList<>();
            for (String lang : want) {
                String out = lang.equals(from) ? text : ai.get(lang);
                if (out == null || out.trim().isEmpty()) {
                    try { out = FreeTranslator.translate(http, text, from, lang); }   // اول MLKit، بعد رایگانِ آنلاین
                    catch (Throwable ignored) { out = ""; }
                }
                rows.add(new String[]{lang, out == null ? "" : out.trim()});
            }
            main.post(() -> showCompose(my, text, rows));
        });
    }

    private void showCompose(int my, String text, List<String[]> rows) {
        if (my != composeSeq || composeOut == null) return;
        final String res = rows.get(0)[1];
        composeExtra.removeAllViews();
        for (int i = 1; i < rows.size(); i++) {
            final String lang = rows.get(i)[0], t = rows.get(i)[1];
            if (t.isEmpty()) continue;
            LinearLayout row = new LinearLayout(this);
            row.setOrientation(LinearLayout.HORIZONTAL);
            row.setLayoutDirection(View.LAYOUT_DIRECTION_LTR);
            row.setGravity(Gravity.CENTER_VERTICAL);
            TextView code = txt(lang.toUpperCase(Locale.ROOT), COLOR_GOLD, 11);
            code.setPadding(dp(4), 0, dp(8), 0);
            row.addView(code);
            TextView v = txt(t, Color.parseColor("#D5D9EA"), 13);
            v.setMaxLines(2);
            row.addView(v, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
            TextView c = headBtn("\u29C9", x -> copyText(t));
            ((IconText) c).setIconDp(15f);
            c.setMinHeight(dp(30));
            row.addView(c);
            final TextView sp = composeSpeakBtn(16f);
            sp.setMinHeight(dp(30));
            sp.setOnClickListener(x -> toggleSpeak(sp, t, lang));
            row.addView(sp);
            composeExtra.addView(row, matchWrap(0));
        }
        if (res.isEmpty()) {
            composeCopyWaiting = false;
            composeOut.setText(msg("ترجمه نشد؛ اینترنت را بررسی کن و دوباره کپی را بزن",
                    "Translation failed; check your connection and press copy again"));
            return;
        }
        composeSrcText = text; composeResult = res;
        composeResultLang = rows.get(0)[0];
        composeRows = rows;
        composeOut.setText(res);
        if (composeCopyWaiting) { composeCopyWaiting = false; copyText(res); }
    }

    private void copyCompose() {
        if (composeInput == null) return;
        String text = composeInput.getText().toString().trim();
        if (text.isEmpty()) return;
        if (text.equals(composeSrcText) && !composeResult.isEmpty()) { copyText(composeResult); return; }
        translateCompose();                 // ترجمه هنوز آماده نیست → به‌محضِ آماده‌شدن کپی می‌شود
        composeCopyWaiting = true;
    }

    /** کپی و بستنِ کادر تا کادرِ چت در دسترس باشد. */
    private void copyText(String out) {
        try {
            ClipboardManager cm = (ClipboardManager) getSystemService(Context.CLIPBOARD_SERVICE);
            cm.setPrimaryClip(ClipData.newPlainText("translation", out));
        } catch (Throwable e) {
            toast(msg("کپی نشد", "Could not copy"));
            return;
        }
        closeCompose();
        composeDraft = "";
        toast(msg("کپی شد؛ در کادرِ چت «چسباندن» را بزن", "Copied; paste it into the chat"));
    }

    /** 👑 «از این موضوع درس بساز»: متنِ ذره‌بین → صفحه‌ی ساختِ درس در اپ. */
    private void openLessonBuilder() {
        String t = selOrig == null ? "" : selOrig.replaceAll("\\s+", " ").trim();
        if (t.isEmpty()) { toast(msg("هنوز متنی نیست", "No text yet")); return; }
        if (t.length() > 6000) t = t.substring(0, 6000);
        if (PracticeSession.request(this, null, selSrc, t, "lesson")) clearSelection();
        else toast(msg("باز نشد", "Could not open"));
    }

    /** 💬 «گفتگو درباره‌ی این متن»: متنِ خوانده‌شده‌ی ذره‌بین را به اپ می‌دهد تا در تب Talk با AI گفتگو شود. */
    private void openChat() {
        try {
            String t = selOrig == null ? "" : selOrig.replaceAll("\\s+", " ").trim();
            if (t.isEmpty()) {
                Toast.makeText(this, msg("متنی برای گفتگو نیست", "No text to chat about"), Toast.LENGTH_SHORT).show();
                return;
            }
            if (t.length() > 6000) t = t.substring(0, 6000);
            boolean ok = PracticeSession.request(this, null, selSrc, t, "text");
            if (!ok) Toast.makeText(this, msg("باز نشد", "Could not open"), Toast.LENGTH_SHORT).show();
        } catch (Throwable e) {
            try { Toast.makeText(this, msg("باز نشد", "Could not open"), Toast.LENGTH_SHORT).show(); } catch (Throwable ignored) {}
        }
    }

    // 🔁 تکرارِ خوانش: خاموش ← ۲ ← ۳ ← ∞ (همان تنظیمِ حبابِ ترجمه‌ی زنده)
    private int repeatSetting() {
        int v = prefs().getInt("repeatSetting", 0);
        return (v == 2 || v == 3 || v == REPEAT_INF) ? v : 0;
    }

    private void cycleRepeat() {
        int r = repeatSetting();
        r = r == 0 ? 2 : r == 2 ? 3 : r == 3 ? REPEAT_INF : 0;
        prefs().edit().putInt("repeatSetting", r).apply();
        updateRepeatButton();
        toast(r == 0 ? msg("تکرار خاموش", "Repeat off")
                : r == REPEAT_INF ? msg("تکرار ∞ — تا وقتی ⏹ نزنید", "Repeat ∞ — until you press ⏹")
                : msg("هر خوانش " + r + " بار", "Each reading " + r + "×"));
    }

    private void updateRepeatButton() {
        if (tvRepeat == null) return;
        int r = repeatSetting();
        tvRepeat.setText(r == 0 ? "\u21BA" : r == REPEAT_INF ? "\u21BA\u221E" : "\u21BA" + r);
        tvRepeat.setTextColor(r == 0 ? Color.WHITE : COLOR_GOLD);
        tvRepeat.setAlpha(r == 0 ? 0.6f : 1f);
    }

    private TextView cardAction(View.OnClickListener l) {
        TextView b = txt("", Color.WHITE, 12);
        b.setPadding(dp(10), dp(6), dp(10), dp(6));
        b.setOnClickListener(l);
        styleCardAction(b, false);
        return b;
    }

    private void styleCardAction(TextView b, boolean done) {
        GradientDrawable g = new GradientDrawable();
        g.setColor(Color.parseColor("#14FFFFFF"));
        g.setCornerRadius(dp(8));
        g.setStroke(dp(1), done ? COLOR_GOLD : Color.parseColor("#40FFFFFF"));
        b.setBackground(g);
        b.setTextColor(done ? COLOR_GOLD : Color.WHITE);
    }

    // ── ⏳ بستنِ خودکارِ کادرِ لغت: ۱۵ ثانیه بعد از باز شدن؛ اگر یکی از دکمه‌های افزودن زده شد، ۴ ثانیه بعد از آن.
    //    هر لمس داخلِ کادر شمارش را از نو می‌کند. نوارِ باریکِ طلاییِ پایینِ کادر زمانِ باقی‌مانده را نشان می‌دهد.
    private static final long POPUP_IDLE_CLOSE_MS = 15000;
    private View popupBar;
    private TextView tvPin;
    private boolean magKeepOpen = true;
    private long popupDeadline = 0;

    private void toggleKeepOpen() {
        magKeepOpen = !magKeepOpen;
        prefs().edit().putBoolean("magKeepOpen2", magKeepOpen).apply();
        updatePinUi();
        armPopupTimer();
        toast(magKeepOpen ? msg("کادر باز می‌ماند تا خودت ببندی", "Panel stays open until you close it")
                          : msg("بسته‌شدنِ خودکارِ کادر دوباره فعال شد", "Auto-close is back on"));
    }

    private void updatePinUi() {
        if (tvPin == null) return;
        tvPin.setAlpha(magKeepOpen ? 1f : 0.5f);
        tvPin.setTextColor(magKeepOpen ? COLOR_GOLD : Color.WHITE);
        GradientDrawable bg = new GradientDrawable();
        bg.setCornerRadius(dp(10));
        bg.setColor(magKeepOpen ? Color.parseColor("#55F2C14E") : Color.parseColor("#1AFFFFFF"));
        if (magKeepOpen) bg.setStroke(dp(1), COLOR_GOLD);
        tvPin.setBackground(bg);
    }
    private final Runnable popupTick = new Runnable() {
        @Override public void run() {
            main.removeCallbacks(this);
            if (popup == null) return;
            if (magKeepOpen) {                                      // 📌 سنجاق: بسته نشود
                if (popupBar != null) popupBar.setVisibility(View.INVISIBLE);
                return;
            }
            long now = android.os.SystemClock.uptimeMillis();
            // وسطِ خوانشِ 🔊، یا وقتی کادرِ لغت باز است (تایمرِ خودش را دارد)، یا وسطِ کارِ ذره‌بین نبند
            if (speakingBtn != null || busy || (wordCard != null && wordCard.getVisibility() == View.VISIBLE)) {
                popupDeadline = now + POPUP_IDLE_CLOSE_MS;
                if (popupBar != null) {
                    popupBar.setScaleX(1f); popupBar.setAlpha(1f);
                    // وسطِ خوانش (و تکرارها) نوارِ طلایی دیده نمی‌شود؛ بعد از پایانِ تکرار ظاهر می‌شود و شمارش شروع می‌شود
                    popupBar.setVisibility(speakingBtn != null ? View.INVISIBLE : View.VISIBLE);
                }
                main.postDelayed(this, 100);
                return;
            }
            float left = (popupDeadline - now) / (float) POPUP_IDLE_CLOSE_MS;
            if (left <= 0f) { clearSelection(); return; }
            left = Math.min(1f, left);
            if (popupBar != null) {
                if (popupBar.getVisibility() != View.VISIBLE) popupBar.setVisibility(View.VISIBLE);
                popupBar.setPivotX(popupBar.getWidth() / 2f);
                popupBar.setScaleX(left);
                popupBar.setAlpha(0.55f + 0.45f * left);
            }
            main.postDelayed(this, 33);
        }
    };

    private void armPopupTimer() {
        popupDeadline = android.os.SystemClock.uptimeMillis() + POPUP_IDLE_CLOSE_MS;
        main.removeCallbacks(popupTick);
        if (popupBar != null) {
            popupBar.setVisibility(magKeepOpen ? View.INVISIBLE : View.VISIBLE);
            popupBar.setScaleX(1f); popupBar.setAlpha(1f);
        }
        if (popup != null) main.post(popupTick);
    }

    private static final long CARD_IDLE_CLOSE_MS = 15000;
    private static final long CARD_ACTION_CLOSE_MS = 4000;
    private View cardBar;
    private boolean cardActed = false;
    private long cardDeadline = 0, cardSpan = CARD_IDLE_CLOSE_MS;
    private final Runnable cardTick = new Runnable() {
        @Override public void run() {
            main.removeCallbacks(this);
            if (wordCard == null || wordCard.getVisibility() != View.VISIBLE) return;
            long now = android.os.SystemClock.uptimeMillis();
            if (speakingBtn != null) {                              // وسطِ خوانشِ 🔊 کادر نبند؛ بعد از پایانِ خوانش شمارش از نو
                cardDeadline = now + cardSpan;
                if (cardBar != null) { cardBar.setScaleX(1f); cardBar.setAlpha(1f); cardBar.setVisibility(View.INVISIBLE); }
                main.postDelayed(this, 100);
                return;
            }
            float left = (cardDeadline - now) / (float) Math.max(1L, cardSpan);
            if (left <= 0f) { closeWordCard(); return; }
            left = Math.min(1f, left);
            if (cardBar != null) {
                if (cardBar.getVisibility() != View.VISIBLE) cardBar.setVisibility(View.VISIBLE);
                cardBar.setPivotX(cardBar.getWidth() / 2f);
                cardBar.setScaleX(left);
                cardBar.setAlpha(0.55f + 0.45f * left);
            }
            main.postDelayed(this, 33);
        }
    };

    /** شمارشِ بسته‌شدن را از نو شروع می‌کند (۶ ثانیه؛ بعد از زدنِ یکی از دکمه‌های افزودن ۴ ثانیه). */
    private void armCardTimer() {
        cardSpan = cardActed ? CARD_ACTION_CLOSE_MS : CARD_IDLE_CLOSE_MS;
        cardDeadline = android.os.SystemClock.uptimeMillis() + cardSpan;
        main.removeCallbacks(cardTick);
        if (cardBar != null) { cardBar.setScaleX(1f); cardBar.setAlpha(1f); cardBar.setVisibility(speakingBtn != null ? View.INVISIBLE : View.VISIBLE); }
        if (wordCard != null && wordCard.getVisibility() == View.VISIBLE) main.post(cardTick);
    }

    private void markCardActed() { cardActed = true; armCardTimer(); }

    private void buildWordCard() {
        wordCard = new LinearLayout(this) {
            @Override public boolean dispatchTouchEvent(MotionEvent ev) {
                if (ev.getActionMasked() == MotionEvent.ACTION_DOWN) armCardTimer();   // هر لمسِ داخلِ کارت شمارش را از نو می‌کند
                return super.dispatchTouchEvent(ev);
            }
        };
        wordCard.setOrientation(LinearLayout.VERTICAL);
        wordCard.setPadding(dp(10), dp(6), dp(8), dp(10));
        GradientDrawable bg = new GradientDrawable();
        bg.setColor(wordCardBgColor());
        bg.setCornerRadius(dp(12));
        bg.setStroke(dp(1), COLOR_GOLD);
        wordCard.setBackground(bg);
        wordCard.setVisibility(View.GONE);
        wordCard.setLayoutParams(matchWrap(10));

        LinearLayout top = new LinearLayout(this);
        top.setOrientation(LinearLayout.HORIZONTAL);
        top.setGravity(Gravity.CENTER_VERTICAL);
        wordTerm = txt("", Color.WHITE, 17);
        wordTerm.setTypeface(wordTerm.getTypeface(), android.graphics.Typeface.BOLD);
        top.addView(wordTerm, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
        wordSpeak = speakBtn();
        wordSpeak.setOnClickListener(v -> toggleSpeak(wordSpeak, cardWord, cardLang, cardRowsRef));
        top.addView(wordSpeak);
        TextView cardX = headBtn("\u2715", v -> closeWordCard());
        ((IconText) cardX).setIconDp(13f);
        cardX.setTextSize(12);
        cardX.setMinWidth(dp(26));
        cardX.setMinHeight(dp(26));
        GradientDrawable xbg = new GradientDrawable();
        xbg.setShape(GradientDrawable.OVAL);
        xbg.setColor(Color.parseColor("#1AFFFFFF"));
        xbg.setStroke(dp(1), Color.parseColor("#47FFFFFF"));
        cardX.setBackground(xbg);
        LinearLayout.LayoutParams xlp = new LinearLayout.LayoutParams(dp(26), dp(26));
        xlp.leftMargin = dp(4);
        top.addView(cardX, xlp);
        wordCard.addView(top);

        wordRows = new LinearLayout(this);
        wordRows.setOrientation(LinearLayout.VERTICAL);
        wordCard.addView(wordRows, matchWrap(0));

        cardBtnStory = cardAction(v -> onCardStory());
        cardBtnGrammar = cardAction(v -> onCardGrammar());
        cardBtnLeitner = cardAction(v -> onCardLeitner());
        for (TextView b : new TextView[]{cardBtnStory, cardBtnGrammar, cardBtnLeitner}) {
            LinearLayout.LayoutParams lp = matchWrap(6);
            lp.rightMargin = dp(2);
            wordCard.addView(b, lp);
        }
        // نوارِ باریکِ طلاییِ شمارشِ بسته‌شدنِ خودکار
        cardBar = new View(this);
        GradientDrawable cbg = new GradientDrawable();
        cbg.setColor(COLOR_GOLD);
        cbg.setCornerRadius(dp(2));
        cardBar.setBackground(cbg);
        LinearLayout.LayoutParams cbLp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, dp(2));
        cbLp.topMargin = dp(8);
        wordCard.addView(cardBar, cbLp);
    }

    private static boolean rawInside(View v, MotionEvent ev) {
        int[] l = new int[2];
        v.getLocationOnScreen(l);
        float x = ev.getRawX(), y = ev.getRawY();
        return x >= l[0] && x <= l[0] + v.getWidth() && y >= l[1] && y <= l[1] + v.getHeight();
    }

    /** آیا نقطه روی دکمه/آیتمِ قابل‌کلیک است؟ (آن لمس‌ها کادرِ لغت را نمی‌بندند) */
    private static boolean hitsClickable(View root, float rx, float ry) {
        View cur = root;
        while (cur instanceof ViewGroup) {
            ViewGroup g = (ViewGroup) cur;
            View next = null;
            for (int i = g.getChildCount() - 1; i >= 0; i--) {
                View c = g.getChildAt(i);
                if (c.getVisibility() != View.VISIBLE) continue;
                int[] l = new int[2];
                c.getLocationOnScreen(l);
                if (rx >= l[0] && rx <= l[0] + c.getWidth() && ry >= l[1] && ry <= l[1] + c.getHeight()) { next = c; break; }
            }
            if (next == null) break;
            if (next.isClickable()) return true;
            cur = next;
        }
        return false;
    }

    /** لمس بیرونِ کادرِ ترجمه: کادرِ لغتِ بازشده بسته می‌شود (لمس به برنامه‌ی زیرین هم می‌رسد). */
    private void onOutsideTouch(MotionEvent ev) {
        if (popup == null) return;
        if (selView != null && selLp != null) {                       // لمس روی لغت‌های هایلایت‌شده = انتخابِ لغت، نه بستن
            float x = ev.getRawX(), y = ev.getRawY();
            if (x >= selLp.x && x <= selLp.x + selLp.width && y >= selLp.y && y <= selLp.y + selLp.height) return;
        }
        main.post(() -> dismissFromOutside());
    }

    /** لمس بیرونِ کادر: اول کادرِ لغت بسته می‌شود؛ اگر باز نبود، کلِ پنجره‌ی ترجمه + هایلایت (حتی با 📌 سنجاق: سنجاق فقط بستنِ خودکارِ زمانی را خاموش می‌کند). */
    private void dismissFromOutside() {
        if (popup == null || busy) return;
        if (wordCard != null && wordCard.getVisibility() == View.VISIBLE) { closeWordCard(); return; }
        clearSelection();
    }

    /** ✕ی کادرِ لغت: فقط کادرِ «ذخیره برای داستان بعدی / گرامر / لایتنر» را می‌بندد؛ پنجره‌ی ترجمه می‌ماند. */
    private void closeWordCard() {
        main.removeCallbacks(cardTick);
        cardSeq++;
        stopSpeech();
        if (wordCard != null) wordCard.setVisibility(View.GONE);
        applyScrollMax();
        placePopup();
    }

    private void refreshCardButtons() {
        if (cardBtnStory == null) return;
        cardBtnStory.setText(cardStoryDone
                ? msg("\uD83D\uDD16 ذخیره شد برای داستان بعدی", "\uD83D\uDD16 Saved for next story")
                : msg("\uD83D\uDD16 ذخیره برای داستان بعدی", "\uD83D\uDD16 Save for next story"));
        cardBtnGrammar.setText(cardGrammarDone
                ? msg("\uD83E\uDDE9 ذخیره شد در گرامر", "\uD83E\uDDE9 Saved to grammar")
                : msg("\uD83E\uDDE9 افزودن به یادگیری گرامر", "\uD83E\uDDE9 Add to grammar learning"));
        cardBtnLeitner.setText(cardLeitnerDone
                ? msg("به جعبه‌ی لایتنر اضافه شد", "Added to Leitner box")
                : msg("افزودن به جعبه‌ی لایتنر", "Add to Leitner box"));
        styleCardAction(cardBtnStory, cardStoryDone);
        styleCardAction(cardBtnGrammar, cardGrammarDone);
        styleCardAction(cardBtnLeitner, cardLeitnerDone);
    }

    /** ردیف‌های ترجمه: [کدِ زبان، متن]؛ هر ردیف 🔊ِ همان زبان دارد. */
    private void fillRows(LinearLayout box, List<String[]> rows) {
        if (box == null) return;
        if (box == wordRows) cardRowsRef = rows;
        box.removeAllViews();
        for (String[] r : rows) {
            final String skipLang = (box == wordRows) ? cardLang : selSrc;
            if (!r[0].isEmpty() && r[0].equalsIgnoreCase(skipLang)) continue;   // مبدأ = مقصد: ترجمه‌ی هم‌زبان نشان داده نمی‌شود
            LinearLayout row = new LinearLayout(this);
            row.setOrientation(LinearLayout.HORIZONTAL);
            row.setGravity(Gravity.CENTER_VERTICAL);
            final String lg = r[0], tx = r[1];
            if (!lg.isEmpty()) {
                TextView lab = txt(lg.toUpperCase(Locale.ROOT), COLOR_GOLD, 11);
                lab.setTypeface(lab.getTypeface(), android.graphics.Typeface.BOLD);
                lab.setMinWidth(dp(28));
                row.addView(lab);
            }
            TextView t = txt(tx, Color.parseColor("#E8EAF2"), 15);
            fonts().style(t, 15, false);
            if (box == rowsBox && !lg.isEmpty() && !"…".equals(tx) && !"—".equals(tx)) makePickable(t, lg);
            row.addView(t, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
            if (!lg.isEmpty()) {
                // ↻ ترجمه‌ی همین ردیف را دوباره می‌گیرد و AI بازبینی می‌کند
                final TextView rf = headBtn("\u21BB", null);
                ((IconText) rf).setIconDp(18f);
                rf.setMinWidth(dp(34));
                rf.setAlpha(0.85f);
                rf.setContentDescription(msg("ترجمه‌ی دوباره (با بازبینی AI)", "Retranslate (AI review)"));
                final String[] rowRef = r;
                final List<String[]> rowsRef = rows;
                rf.setOnClickListener(v -> refreshRow(box, rowsRef, rowRef));
                row.addView(rf);
                final TextView sp = speakBtn();
                sp.setOnClickListener(v -> toggleSpeak(sp, tx, lg, rowsRef));
                row.addView(sp);
            }
            box.addView(row, matchWrap(4));
        }
    }

    /** جمله‌ای که لغتِ کادر از آن آمده (برای ترجمه‌ی درستِ لغت در متن)؛ برای کلِ متن null. */
    private String contextFor(String lang, String word) {
        String c = null;
        if (lang != null && lang.equalsIgnoreCase(selSrc)) c = selOrig;
        else if (lang != null) {
            for (String[] r : wholeResults) {
                if (r[0].equalsIgnoreCase(lang) && !"…".equals(r[1]) && !"—".equals(r[1])) { c = r[1]; break; }
            }
        }
        if (c == null || c.trim().isEmpty() || word == null || c.trim().equalsIgnoreCase(word.trim())) return null;
        return c.length() > 500 ? c.substring(0, 500) : c;
    }

    private static String cleanAiOut(String out) {
        if (out == null) return null;
        out = out.trim().replaceAll("^[\"'“”«»]+|[\"'“”«»]+$", "").trim();
        if (out.isEmpty() || out.equalsIgnoreCase("OK") || out.equalsIgnoreCase("OK.")) return null;
        return out;
    }

    /** ترجمه‌ی تازه: اول خودِ AI (با جمله‌ی اطرافِ لغت)، اگر نشد مترجمِ رایگان. null = هیچ‌کدام جواب نداد. */
    private String freshTranslation(String text, String from, String tgt, String ctx) {
        try {
            String out = cleanAiOut(ctx != null ? BubbleService.aiTranslateCtxStatic(text, from, tgt, ctx)
                                                : BubbleService.aiTranslateStatic(text, from, tgt));
            if (out != null && !LiveTranslator.isReasoningLeak(out)
                    && !LiveTranslator.looksLikelyMistranslated(text, out, tgt, from)) {
                if (ctx == null) SharedTr.put(text, from, tgt, out);   // ↻: ترجمه‌ی تازه‌ی AI برای همه‌ی کاربرها ذخیره شود
                return out;
            }
        } catch (Throwable ignored) { }
        try {
            String out = cleanAiOut(translateOne(text, from, tgt));
            if (out != null && !LiveTranslator.looksLikelyMistranslated(text, out, tgt, from)) return out;
        } catch (Throwable ignored) { }
        return null;
    }

    private void repaintRows(LinearLayout box, List<String[]> rows) {
        fillRows(box, rows);
        if (rows == wholeResults) {                                  // همان ردیف‌ها در کادرِ لغت هم هست (لغت = کلِ متن)
            boolean cardWhole = wordCard != null && wordCard.getVisibility() == View.VISIBLE && wordRows != null
                    && cardWord != null && cardWord.equals(selOrig) && cardLang.equals(selSrc);
            if (box != rowsBox && rowsBox != null) fillRows(rowsBox, wholeResults);
            if (box != wordRows && cardWhole) fillRows(wordRows, wholeResults);
        }
        placePopup();
    }

    /** ↻ یک ردیفِ ترجمه را دوباره می‌گیرد؛ AI (با جمله‌ی اطرافِ لغت) بازبینی/ترجمه می‌کند. */
    private void refreshRow(final LinearLayout box, final List<String[]> rows, final String[] r) {
        final boolean inCard = box == wordRows;
        if (popup == null || (!inCard && box != rowsBox)) return;
        final String text = inCard ? cardWord : selOrig;
        final String from = inCard ? cardLang : selSrc;
        final String tgt = r[0];
        if (text == null || text.isEmpty() || tgt == null || tgt.isEmpty() || "…".equals(r[1])) return;
        final String ctx = inCard ? contextFor(from, text) : null;
        final String old = r[1];
        final int cs = cardSeq, ls = langSeq;
        r[1] = "…";
        repaintRows(box, rows);
        armPopupTimer();
        if (inCard) armCardTimer();
        try {
            aiPool.execute(() -> {
                final String res = freshTranslation(text, from, tgt, ctx);
                main.post(() -> {
                    r[1] = res != null ? res : old;
                    if (popup == null) return;
                    boolean alive = inCard ? (cardSeq == cs && wordRows == box) : (langSeq == ls && rowsBox == box);
                    if (!alive) return;
                    repaintRows(box, rows);
                    if (res == null) { toast(msg("ترجمه‌ی تازه گرفته نشد", "Could not get a new translation")); return; }
                    if (inCard) {
                        adoptMeaning(rows);
                        if (cardStoryDone) queueWord("story");
                        if (cardLeitnerDone) queueWord("leitner");
                    }
                    armPopupTimer();
                    if (inCard) armCardTimer();
                });
            });
        } catch (Exception ex) {
            r[1] = old;
            repaintRows(box, rows);
        }
    }

    // 🔊 خوانش با همان سیستمِ خوانشِ اپ (Piper اگر بسته‌ی زبان دانلود شده، وگرنه TTS گوشی) — برای هر زبانی؛ با تکرارِ 🔁
    private void stopSpeech() {
        speakTok++;
        clearReadMark();
        if (speakingBtn != null) { speakingBtn.setText("\uD83D\uDD0A"); speakingBtn.setTextColor(Color.WHITE); speakingBtn = null; }
        try { PanelTts.stop(this); } catch (Throwable ignored) {}
        if (popup != null && popupBar != null) armPopupTimer();      // خوانش تمام/قطع شد → نوارِ طلاییِ بسته‌شدنِ خودکار ظاهر شود
        if (wordCard != null && wordCard.getVisibility() == View.VISIBLE && cardBar != null) armCardTimer();
    }

    /** ردیف‌های ترجمه‌ی همین لحظه‌ی کادرِ لغت (برای خوانشِ ترجمه‌ی زبانِ مبدأ بعد از متن). */
    private List<String[]> cardRowsRef = null;
    private List<String[]> speakRows = null;

    /** {زبان، ترجمه}‌ی همه‌ی زبان‌های انتخابی (به‌ترتیب؛ طبقِ چیپ‌های تنظیمات) برای همین متن — اگر گزینه‌ی «خواندن ترجمه‌ها در پس‌زمینه» روشن و ترجمه آماده باشد. */
    private List<String[]> companionFor(String spokenLang, List<String[]> rows) {
        final ArrayList<String[]> out = new ArrayList<>();
        try {
            if (rows == null || !PanelTts.readTransBg(this)) return out;
            final String nat0 = prefs().getString("target", "fa");
            final ArrayList<String> langs = new ArrayList<>();
            final ArrayList<String> picked = pickedTargets();
            if (nat0 != null && !nat0.isEmpty() && !picked.contains(nat0.toLowerCase(Locale.ROOT))) langs.add(nat0.toLowerCase(Locale.ROOT));
            for (String t : picked) if (!langs.contains(t)) langs.add(t);
            final boolean cardRows = rows == cardRowsRef;
            final String sl = cardRows ? cardLang : selSrc;
            final String st = cardRows ? cardWord : selOrig;
            for (String nat : langs) {
                if (nat == null || nat.isEmpty() || nat.equalsIgnoreCase(spokenLang)) continue;
                if (!PanelTts.readLangOn(this, nat)) continue;
                String found = null;
                for (String[] r : new ArrayList<>(rows)) {
                    if (r != null && r.length > 1 && nat.equalsIgnoreCase(r[0])
                            && r[1] != null && !r[1].trim().isEmpty()
                            && !"…".equals(r[1]) && !"—".equals(r[1])) { found = r[1]; break; }
                }
                // این زبان همان زبانِ متنِ اصلی است ← خودِ متنِ اصلی (کادرِ لغت یا نتیجه‌ی انتخاب) خوانده شود
                if (found == null && sl != null && nat.equalsIgnoreCase(sl) && st != null && !st.trim().isEmpty()
                        && !"…".equals(st) && !"—".equals(st)) found = st;
                if (found != null) out.add(new String[]{nat, found});
            }
        } catch (Throwable ignored) {}
        return out;
    }

    private void toggleSpeak(final TextView b, String text, String lang) {
        toggleSpeak(b, text, lang, null);
    }

    private void toggleSpeak(final TextView b, String text, String lang, final List<String[]> rows) {
        if (text == null || text.trim().isEmpty() || "…".equals(text) || "—".equals(text)) return;
        if (speakingBtn == b) { stopSpeech(); return; }
        stopSpeech();
        speakingBtn = b;
        b.setText("\u23F9");
        b.setTextColor(COLOR_GOLD);
        speakRows = rows;
        speakLoop(b, text, lang, ++speakTok, 0, null);
    }

    private void speakLoop(final TextView b, final String text, final String lang, final int token,
                           final int done, final List<String[]> comp) {
        speakFollow(b, text, lang, token, ok -> main.post(() -> {
            if (token != speakTok) return;
            List<String[]> comp0;
            int rep = repeatSetting();
            int cap = rep == 0 ? 1 : rep == REPEAT_INF ? Integer.MAX_VALUE : rep;
            final int n = done + 1;
            if (ok && n < cap) {
                main.postDelayed(() -> { if (token == speakTok) speakLoop(b, text, lang, token, n, comp); }, 700);
            } else if (ok && !(comp0 = companionFor(lang, speakRows)).isEmpty()) {
                // 🌐 بعد از متن، ترجمه‌ی زبان‌های روشنِ چیپ‌های خوانش (همان لحظه محاسبه می‌شود تا ترجمه‌های تازه‌رسیده هم خوانده شوند)
                final List<String[]> comp1 = comp0;
                main.post(() -> speakComps(b, comp1, 0, token));
            } else {
                finishSpeakUi();
            }
        }));
    }

    private void speakComps(final TextView b, final List<String[]> comp, final int i, final int token) {
        if (token != speakTok) return;
        if (i >= comp.size()) { finishSpeakUi(); return; }
        final String[] c = comp.get(i);
        speakFollow(b, c[1], c[0], token, ok2 -> main.post(() -> {
            if (token != speakTok) return;
            if (!ok2) { finishSpeakUi(); return; }
            speakComps(b, comp, i + 1, token);
        }));
    }

    // ───────── 📖 خواندنِ درس‌وار: جمله‌به‌جمله با هایلایت و اسکرولِ خودکار ─────────

    private TextView readMarkTv;
    private BackgroundColorSpan readMark;

    private void speakFollow(final TextView b, final String text, final String lang, final int token,
                             final PanelTts.End end) {
        speakPart(b, text, lang, BubbleService.splitSegments(text), 0, token, end);
    }

    private void speakPart(final TextView b, final String text, final String lang, final List<int[]> segs,
                           final int i, final int token, final PanelTts.End end) {
        if (token != speakTok) return;
        final int[] sg = segs.get(i);
        markReading(b, text, sg[0], sg[1]);
        PanelTts.speak(this, text.substring(sg[0], sg[1]), lang, 1.0f, ok -> {
            if (token != speakTok) return;
            if (ok && i + 1 < segs.size()) { speakPart(b, text, lang, segs, i + 1, token, end); return; }
            clearReadMark();
            end.onEnd(ok);
        });
    }

    private static boolean isInside(View v, View root) {
        while (v != null) {
            if (v == root) return true;
            v = v.getParent() instanceof View ? (View) v.getParent() : null;
        }
        return false;
    }

    private static TextView findText(View v, String text) {
        if (v == null || v.getVisibility() != View.VISIBLE) return null;
        if (v instanceof TextView) return text.contentEquals(((TextView) v).getText()) ? (TextView) v : null;
        if (v instanceof ViewGroup) {
            ViewGroup g = (ViewGroup) v;
            for (int i = 0; i < g.getChildCount(); i++) {
                TextView t = findText(g.getChildAt(i), text);
                if (t != null) return t;
            }
        }
        return null;
    }

    /** بخشِ در حالِ خواندن را هایلایت می‌کند و داخلِ دیدِ کادر نگه می‌دارد. */
    private void markReading(TextView b, String text, final int a, final int z) {
        clearReadMark();
        final boolean inCard = wordCard != null && isInside(b, wordCard);
        final TextView tv = findText(inCard ? wordCard : bodyScroll, text);
        if (tv == null) return;
        if (!(tv.getText() instanceof Spannable)) tv.setText(tv.getText(), TextView.BufferType.SPANNABLE);
        readMarkTv = tv;
        readMark = new BackgroundColorSpan(Color.parseColor("#88C9A227"));
        ((Spannable) tv.getText()).setSpan(readMark, a, z, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE);
        final MaxHScroll sc = bodyScroll;
        if (inCard || sc == null) return;
        sc.post(() -> {
            Layout lay = tv.getLayout();
            if (lay == null || sc.getChildCount() == 0) return;
            int last = Math.max(0, tv.getText().length() - 1);
            int top = lay.getLineTop(lay.getLineForOffset(Math.min(a, last)));
            int bottom = lay.getLineBottom(lay.getLineForOffset(Math.min(Math.max(a, z - 1), last)));
            int off = 0;
            View v = tv;
            while (v != sc.getChildAt(0) && v.getParent() instanceof View) { off += v.getTop(); v = (View) v.getParent(); }
            int y0 = off + top, y1 = off + bottom;
            int vis0 = sc.getScrollY(), vis1 = vis0 + sc.getHeight();
            if (y0 < vis0 || y1 > vis1) sc.smoothScrollTo(0, Math.max(0, y0 - dp(8)));
        });
    }

    private void clearReadMark() {
        if (readMarkTv != null && readMark != null && readMarkTv.getText() instanceof Spannable)
            ((Spannable) readMarkTv.getText()).removeSpan(readMark);
        readMarkTv = null;
        readMark = null;
    }

    private void finishSpeakUi() {
        if (speakingBtn != null) { speakingBtn.setText("\uD83D\uDD0A"); speakingBtn.setTextColor(Color.WHITE); speakingBtn = null; }
        // همه‌ی تکرارها تمام شد → نوارِ طلاییِ بسته‌شدنِ خودکار ظاهر می‌شود و شمارش شروع می‌شود
        if (popup != null && popupBar != null) armPopupTimer();
        if (wordCard != null && wordCard.getVisibility() == View.VISIBLE && cardBar != null) armCardTimer();
    }

    /** لغت/محدوده‌ی انتخاب‌شده (یا کلِ متن با 📄) ← کادرِ لغت باز می‌شود. */
    private void onRangePicked(int i, int j, ArrayList<ElemInfo> el) {
        if (popup == null || wordCard == null || el == null || el.isEmpty()) return;
        final boolean whole = (i == 0 && j == el.size() - 1);
        String word;
        if (whole) {
            word = selOrig;
        } else {
            StringBuilder sb = new StringBuilder();
            for (int k = i; k <= j && k < el.size(); k++) {
                if (sb.length() > 0) sb.append(' ');
                sb.append(el.get(k).t);
            }
            word = sb.toString().trim().replaceAll("^[\\p{Punct}\\u2018\\u2019\\u201C\\u201D]+|[\\p{Punct}\\u2018\\u2019\\u201C\\u201D]+$", "");
        }
        if (word.isEmpty()) return;
        openWordCard(word, selSrc, whole);
    }

    /** کادرِ لغت را برای یک لغت/محدوده باز می‌کند؛ lang = زبانِ همان لغت (متنِ اصلی یا یکی از ترجمه‌ها). */
    private void openWordCard(String word, String lang, boolean whole) {
        if (popup == null || wordCard == null || word == null || word.isEmpty()) return;
        cardLang = lang == null || lang.isEmpty() ? selSrc : lang;
        armPopupTimer();
        stopSpeech();
        final int my = ++cardSeq;
        cardWord = word;
        cardMeaning = "";
        cardMeaningLang = "fa";
        cardStoryDone = cardGrammarDone = cardLeitnerDone = false;
        wordTerm.setText(word);
        fonts().apply(wordTerm);
        wordCard.setVisibility(View.VISIBLE);
        applyScrollMax();
        cardActed = false;
        armCardTimer();                        // ⏳ ۱۵ ثانیه تا بسته‌شدنِ خودکار (نوارِ طلایی)
        refreshCardButtons();

        if (whole && cardLang.equals(selSrc) && !wholeResults.isEmpty()) {           // ترجمه‌ی کلِ متن را از قبل داریم
            fillRows(wordRows, wholeResults);
            adoptMeaning(wholeResults);
            placePopup();
            return;
        }
        ArrayList<String[]> wait = new ArrayList<>();
        wait.add(new String[]{"", "…"});
        fillRows(wordRows, wait);
        placePopup();

        requestWordMeanings(my, word);
    }

    /** مقصدهای ترجمه‌ی لغتِ کادر: اگر لغت از یکی از ترجمه‌ها آمده، زبانِ متنِ اصلی هم جزوِ مقصدهاست. */
    private List<String> cardTargets(String from) {
        ArrayList<String> out = new ArrayList<>(targets(selSrc));
        if (!from.equalsIgnoreCase(selSrc) && !out.contains(selSrc)) out.add(0, selSrc);
        out.removeIf(t -> t.equalsIgnoreCase(from));
        if (out.isEmpty()) out.add("en".equalsIgnoreCase(from) ? "fa" : "en");
        return out;
    }

    /** ترجمه‌ی لغت/محدوده به همه‌ی زبان‌های انتخابی (پس‌زمینه) ← ردیف‌های کادرِ لغت. */
    private void requestWordMeanings(final int my, final String w2) {
        final String from = cardLang;
        final List<String> tg = cardTargets(from);
        final String wctx = contextFor(from, w2);        // جمله‌ی اطرافِ لغت (روی ترد اصلی خوانده می‌شود)
        runSafe(() -> {
            final ArrayList<String[]> out = translateRows(w2, from, tg, wctx);
            main.post(() -> onWordMeanings(my, out));
        });
    }

    private void adoptMeaning(List<String[]> rows) {
        for (String[] r : rows) {
            if (!"—".equals(r[1]) && !r[1].isEmpty()) { cardMeaningLang = r[0]; cardMeaning = r[1]; return; }
        }
    }

    private void onWordMeanings(int token, List<String[]> rows) {
        if (token != cardSeq || wordRows == null) return;
        fillRows(wordRows, rows);
        adoptMeaning(rows);
        if (cardStoryDone) queueWord("story");
        if (cardLeitnerDone) queueWord("leitner");
        placePopup();
        startWordReview(token, cardWord, new ArrayList<>(rows));
    }

    private void queueWord(String action) {
        if (cardWord == null || cardWord.isEmpty()) return;
        try {
            JSONObject o = new JSONObject()
                    .put("key", action + "|" + cardLang + "|" + cardWord.toLowerCase(Locale.ROOT))
                    .put("action", action)
                    .put("word", cardWord)
                    .put("lang", cardLang)
                    .put("meaning", cardMeaning == null ? "" : cardMeaning)
                    .put("meaningLang", cardMeaningLang == null ? "fa" : cardMeaningLang)
                    .put("sentence", selOrig == null || selOrig.isEmpty() || !cardLang.equals(selSrc) ? cardWord : selOrig)
                    .put("rev", System.currentTimeMillis());
            WordQueue.add(this, o);
            BubblePlugin.notifyWordQueued();
        } catch (Throwable t) {
            toast(msg("ذخیره نشد", "Save failed"));
        }
    }

    private void onCardStory()   { markCardActed(); if (cardStoryDone) return;   cardStoryDone = true;   queueWord("story");   refreshCardButtons(); }
    private void onCardGrammar() { markCardActed(); if (cardGrammarDone) return; cardGrammarDone = true; queueWord("grammar"); refreshCardButtons(); }
    private void onCardLeitner() { markCardActed(); if (cardLeitnerDone) return; cardLeitnerDone = true; queueWord("leitner"); refreshCardButtons(); }

    private void toast(String s) { Toast.makeText(getApplicationContext(), s, Toast.LENGTH_SHORT).show(); }

    private int dp(float v) { return Math.round(v * getResources().getDisplayMetrics().density); }

    // ═══════════════════════════════════════════════════════════════════════
    //  🔎 اندازه، جابه‌جایی، فونت و زبانِ کادرِ ترجمه (مثلِ کادرِ ترجمه‌ی زنده)
    // ═══════════════════════════════════════════════════════════════════════

    private OverlayFonts fonts() {
        if (fonts == null) fonts = new OverlayFonts(this, PREFS);
        return fonts;
    }

    /** ScrollView با سقفِ ارتفاع (برای دستگیره‌ی تغییرِ اندازه). */
    private static final class MaxHScroll extends ScrollView {
        int maxH = Integer.MAX_VALUE;

        MaxHScroll(Context c) { super(c); }

        @Override protected void onMeasure(int wSpec, int hSpec) {
            int mode = MeasureSpec.getMode(hSpec), size = MeasureSpec.getSize(hSpec);
            int lim = mode == MeasureSpec.UNSPECIFIED ? maxH : Math.min(maxH, size);
            super.onMeasure(wSpec, MeasureSpec.makeMeasureSpec(lim, MeasureSpec.AT_MOST));
        }
    }

    private void applyScrollMax() {
        if (bodyScroll == null) return;
        boolean compact = wordCard != null && wordCard.getVisibility() == View.VISIBLE;
        int base = Math.max(dp(60), (int) (capH * popupHFrac));
        bodyScroll.maxH = compact ? Math.max(dp(90), (int) (base * 0.55f)) : base;
        bodyScroll.requestLayout();
    }

    /** ردیفِ زبان / فونت / شفافیت: هر کدام که باز شد بقیه بسته می‌شوند. */
    private void toggleRow(View row) {
        if (row == null) return;
        boolean show = row.getVisibility() != View.VISIBLE;
        if (show) {
            View[] all = {opacityRow, langRow, fontRow};
            for (View r : all) if (r != null && r != row) r.setVisibility(View.GONE);
        }
        row.setVisibility(show ? View.VISIBLE : View.GONE);
        refreshLangPill();
        paintFontButton();
        placePopup();
    }

    // ───────── 🌐 انتخابِ زبانِ ترجمه از داخلِ خودِ کادر ─────────
    private static final String[] PICK_LANGS = {"en", "es", "de", "fr", "fa", "it", "ar", "tr", "ru", "hi", "zh", "ja", "ko", "ckb", "pt", "da"};
    private static final String[] PICK_LANGS_FA = {"انگلیسی", "اسپانیایی", "آلمانی", "فرانسوی", "فارسی", "ایتالیایی", "عربی", "ترکی", "روسی", "هندی", "چینی", "ژاپنی", "کره‌ای", "کردی سورانی", "پرتغالی", "دانمارکی"};
    private static final String[] PICK_LANGS_EN = {"English", "Spanish", "German", "French", "Persian", "Italian", "Arabic", "Turkish", "Russian", "Hindi", "Chinese", "Japanese", "Korean", "Kurdish", "Portuguese", "Danish"};

    private View buildLangRow() {
        langRow = new LinearLayout(this);
        langRow.setOrientation(LinearLayout.VERTICAL);
        langRow.setLayoutDirection(View.LAYOUT_DIRECTION_LTR);
        langRow.setVisibility(View.GONE);
        langRow.setPadding(0, dp(4), 0, dp(6));
        langChips.clear();

        HorizontalScrollView hs = new HorizontalScrollView(this);
        hs.setHorizontalScrollBarEnabled(false);
        hs.setOverScrollMode(View.OVER_SCROLL_NEVER);
        LinearLayout chips = new LinearLayout(this);
        chips.setOrientation(LinearLayout.HORIZONTAL);
        chips.setLayoutDirection(View.LAYOUT_DIRECTION_LTR);
        final boolean fa = uiFa();
        for (int i = 0; i < PICK_LANGS.length; i++) {
            final String code = PICK_LANGS[i];
            TextView c = new TextView(this);
            c.setTag(code);
            c.setText(code.toUpperCase(Locale.ROOT));
            c.setContentDescription(fa ? PICK_LANGS_FA[i] : PICK_LANGS_EN[i]);
            c.setTextSize(TypedValue.COMPLEX_UNIT_SP, 13);
            c.setTypeface(Typeface.DEFAULT_BOLD);
            c.setGravity(Gravity.CENTER);
            c.setSingleLine(true);
            c.setMinWidth(dp(46));
            c.setPadding(dp(12), dp(6), dp(12), dp(6));
            c.setOnClickListener(v -> onPickLang(code));
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(
                    ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT);
            lp.setMarginEnd(dp(6));
            chips.addView(c, lp);
            langChips.add(c);
        }
        hs.addView(chips, new ViewGroup.LayoutParams(
                ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT));
        langRow.addView(hs, new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));
        // 🔊 چیپ‌های «زبان‌های خوانش»: کاربر انتخاب می‌کند کدام ترجمه‌ها بعد از متن (در پس‌زمینه) خوانده شوند
        readChips = new ReadLangChips(this, () -> {
            final ArrayList<String> o = new ArrayList<>();
            final String nat = prefs().getString("target", "fa");
            final ArrayList<String> pk = pickedTargets();
            if (nat != null && !nat.isEmpty() && !pk.contains(nat.toLowerCase(Locale.ROOT))) o.add(nat.toLowerCase(Locale.ROOT));
            for (String t : pk) if (!o.contains(t)) o.add(t);
            return o;
        }, COLOR_GOLD, COLOR_INK, null);
        langRow.addView(readChips.view(), new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));
        paintLangChips();
        return langRow;
    }

    /** همه‌ی زبان‌های انتخابی (بدونِ حذفِ زبانِ متن) به همان ترتیبِ انتخاب. */
    private ArrayList<String> pickedTargets() {
        ArrayList<String> out = new ArrayList<>();
        String csv = prefs().getString("targets", "");
        if (csv != null) {
            for (String t : csv.split(",")) {
                t = t.trim().toLowerCase(Locale.ROOT);
                if (!t.isEmpty() && !out.contains(t)) out.add(t);
            }
        }
        if (out.isEmpty()) out.add(prefs().getString("target", "fa"));
        return out;
    }

    /** روشن = طلایی؛ خاموش = شیشه‌ای؛ زبانِ خودِ متن کم‌رنگ (ترجمه‌ی هم‌زبان بی‌معنی است). */
    private void paintLangChips() {
        if (readChips != null) readChips.refresh();      // چیپ‌های خوانش با زبان‌های انتخابی هماهنگ بمانند
        if (langChips.isEmpty()) return;
        final List<String> picked = pickedTargets();
        for (TextView c : langChips) {
            final String code = (String) c.getTag();
            final boolean on = picked.contains(code);
            GradientDrawable g = new GradientDrawable();
            g.setCornerRadius(dp(14));
            g.setColor(on ? COLOR_GOLD : Color.parseColor("#26FFFFFF"));
            c.setBackground(g);
            c.setTextColor(on ? COLOR_INK : Color.WHITE);
            c.setAlpha(1f);
        }
    }

    private void refreshLangPill() {
        if (tvLangPill == null) return;
        final boolean open = langRow != null && langRow.getVisibility() == View.VISIBLE;
        StringBuilder sb = new StringBuilder(open ? "\u25B4 " : "\u25BE ");
        List<String> ts = targets(selSrc);
        for (int i = 0; i < ts.size(); i++) sb.append(i == 0 ? "" : " / ").append(ts.get(i).toUpperCase(Locale.ROOT));
        tvLangPill.setText(sb.toString());
        tvLangPill.setAlpha(open ? 1f : 0.85f);
        paintLangChips();
    }

    private void onPickLang(String code) {
        final ArrayList<String> list = pickedTargets();
        if (list.contains(code)) {
            list.remove(code);
            if (list.isEmpty()) {
                toast(msg("حداقل یک زبان باید روشن بماند", "Keep at least one language on"));
                return;
            }
        } else {
            list.add(code);
        }
        StringBuilder csv = new StringBuilder();
        for (String t : list) { if (csv.length() > 0) csv.append(','); csv.append(t); }
        // پرچمِ dirty: اپ (حتی اگر الان بسته باشد) دفعه‌ی بعد این انتخاب را برمی‌دارد
        prefs().edit()
                .putString("targets", csv.toString())
                .putBoolean("targetsDirty", true)
                .putLong("targetsDirtyAt", System.currentTimeMillis())
                .apply();
        try { BubblePlugin.notifyTargetsChanged(); } catch (Throwable ignored) {}
        refreshLangPill();
        retranslateAll();
    }

    /** بعد از تغییرِ زبان‌ها: ترجمه‌ی کلِ متن (و لغتِ بازِ کادر) دوباره برای زبان‌های تازه ساخته می‌شود. */
    private void retranslateAll() {
        if (popup == null || rowsBox == null || selOrig == null || selOrig.isEmpty()) return;
        final int my = ++langSeq;
        final String from = selSrc, orig = selOrig;
        final List<String> tg = targets(from);
        ArrayList<String[]> wait = new ArrayList<>();
        for (String t : tg) wait.add(new String[]{t, "…"});
        wholeResults.clear();
        wholeResults.addAll(wait);
        fillRows(rowsBox, wholeResults);
        boolean cardOpen = wordCard != null && wordCard.getVisibility() == View.VISIBLE && wordRows != null;
        if (cardOpen) {
            if (cardWord.equals(selOrig)) {
                fillRows(wordRows, wholeResults);
            } else {
                ArrayList<String[]> w2 = new ArrayList<>();
                w2.add(new String[]{"", "…"});
                fillRows(wordRows, w2);
                requestWordMeanings(cardSeq, cardWord);
            }
            armCardTimer();
        }
        placePopup();
        bg(() -> {
            final ArrayList<String[]> out = translateRows(orig, from, tg, null);
            main.post(() -> {
                if (my != langSeq || popup == null || rowsBox == null) return;
                wholeResults.clear();
                wholeResults.addAll(out);
                fillRows(rowsBox, wholeResults);
                if (wordCard != null && wordCard.getVisibility() == View.VISIBLE && wordRows != null
                        && cardWord.equals(selOrig)) {
                    fillRows(wordRows, wholeResults);
                    adoptMeaning(wholeResults);
                }
                placePopup();
                startWholeReview(out);
            });
        });
    }

    /** کارِ پس‌زمینه‌ی بی‌صدا (خطا فقط لاگ می‌شود؛ ذره‌بین و حالتِ «busy» دست نمی‌خورد). */
    private void bg(final Runnable r) {
        try {
            worker.execute(() -> {
                try { r.run(); } catch (Throwable t) { Log.w(TAG, "background task failed", t); }
            });
        } catch (Exception ignored) { /* سرویس در حال بسته شدن است */ }
    }

    // ───────── Aa فونت + A−/A+ اندازه‌ی متن ─────────

    private TextView buildFontButton() {
        TextView t = new TextView(this);
        SpannableString sp = new SpannableString("Aa");
        sp.setSpan(new android.text.style.RelativeSizeSpan(0.78f), 1, 2, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE);
        t.setText(sp);
        t.setTextSize(TypedValue.COMPLEX_UNIT_SP, 14);
        t.setTypeface(Typeface.DEFAULT_BOLD);
        t.setGravity(Gravity.CENTER);
        t.setPadding(dp(11), dp(4), dp(11), dp(4));
        t.setContentDescription(msg("تغییرِ فونت", "Change font"));
        t.setOnClickListener(v -> toggleRow(fontRow));
        t.setOnLongClickListener(v -> { resetView(); return true; });
        paintFontButton(t, false);
        return t;
    }

    private void paintFontButton(TextView t, boolean active) {
        GradientDrawable g = new GradientDrawable();
        g.setCornerRadius(dp(14));
        g.setColor(active ? COLOR_GOLD : Color.parseColor("#1AFFFFFF"));
        g.setStroke(dp(1), active ? COLOR_GOLD : Color.parseColor("#40FFFFFF"));
        t.setBackground(g);
        t.setTextColor(active ? COLOR_INK : Color.WHITE);
    }

    private void paintFontButton() {
        if (tvFontBtn == null) return;
        paintFontButton(tvFontBtn, fontRow != null && fontRow.getVisibility() == View.VISIBLE);
    }

    private View buildFontRow() {
        fontRow = new LinearLayout(this);
        fontRow.setOrientation(LinearLayout.VERTICAL);
        fontRow.setLayoutDirection(View.LAYOUT_DIRECTION_LTR);
        fontRow.setVisibility(View.GONE);
        fontRow.setPadding(0, dp(2), 0, dp(6));
        appFontChips.clear();

        HorizontalScrollView hs = new HorizontalScrollView(this);
        hs.setHorizontalScrollBarEnabled(false);
        hs.setOverScrollMode(View.OVER_SCROLL_NEVER);
        LinearLayout chips = new LinearLayout(this);
        chips.setOrientation(LinearLayout.HORIZONTAL);
        chips.setLayoutDirection(View.LAYOUT_DIRECTION_LTR);
        final boolean fa = uiFa();
        for (int i = 0; i < OverlayFonts.APP_FONT_IDS.length; i++) {
            final String id = OverlayFonts.APP_FONT_IDS[i];
            TextView c = new TextView(this);
            c.setTag(id);
            c.setText(fonts().presetChipText(id));
            c.setContentDescription(fa ? OverlayFonts.APP_FONT_FA[i] : OverlayFonts.APP_FONT_EN[i]);
            c.setTextSize(TypedValue.COMPLEX_UNIT_SP, 14);
            c.setGravity(Gravity.CENTER);
            c.setMaxLines(1);
            c.setMinWidth(dp(48));
            c.setLineSpacing(0f, 1.05f);
            c.setTextDirection(View.TEXT_DIRECTION_LTR);
            c.setPadding(dp(12), dp(6), dp(12), dp(6));
            c.setOnClickListener(v -> pickAppFont(id));
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(
                    ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT);
            lp.setMarginEnd(dp(6));
            chips.addView(c, lp);
            appFontChips.add(c);
        }
        hs.addView(chips, new ViewGroup.LayoutParams(
                ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT));
        fontRow.addView(hs, new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));
        refreshFontChips();
        return fontRow;
    }

    private void refreshFontChips() {
        String sel = fonts().currentAppFont();
        for (TextView c : appFontChips) {
            boolean on = sel.equals(c.getTag());
            GradientDrawable g = new GradientDrawable();
            g.setCornerRadius(dp(14));
            g.setColor(on ? COLOR_GOLD : Color.parseColor("#26FFFFFF"));
            c.setBackground(g);
            c.setTextColor(on ? COLOR_INK : Color.WHITE);
        }
    }

    private void pickAppFont(String id) {
        fonts().saveAppFont(id);
        fonts().applyAppFont();
        refreshFontChips();
        relayoutAfterStyle();
    }

    private void relayoutAfterStyle() {
        if (popup == null) return;
        fonts().restyle(popup);
        popup.requestLayout();
        placePopup();
    }

    private void setFontScale(float v) {
        OverlayFonts f = fonts();
        float q = Math.round(Math.max(OverlayFonts.FONT_MIN, Math.min(OverlayFonts.FONT_MAX, v)) * 20f) / 20f;   // قدم‌های ۰٫۰۵
        if (Math.abs(q - f.scale) < 0.001f) return;
        f.scale = q;
        relayoutAfterStyle();
        f.saveScale();
    }

    /** نگه‌داشتنِ دکمه‌ی Aa: اندازه‌ی متن، فونت، ارتفاع و شفافیت به حالتِ اولیه برمی‌گردد. */
    private void resetView() {
        OverlayFonts f = fonts();
        f.scale = 1f;
        f.saveScale();
        f.resetAppFont();
        f.applyAppFont();
        popupHFrac = POPUP_H_DEFAULT;
        panelAlpha = 1f;
        prefs().edit().putFloat("magHFrac", popupHFrac).putFloat("panelAlphaV2", 1f).apply();
        if (opacityBar != null) opacityBar.setProgress(100);
        applyPopupAlpha();
        applyScrollMax();
        refreshFontChips();
        relayoutAfterStyle();
        toast(msg("اندازه، شفافیت و فونت به حالت اولیه برگشت", "Size, opacity and font reset"));
    }

    // ───────── نوارِ دستگیره (پایینِ کادر) ─────────

    private TextView fontStep(String label, int sp, final float delta) {
        TextView t = new TextView(this);
        t.setText(label);
        t.setTextSize(TypedValue.COMPLEX_UNIT_SP, sp);
        t.setTextColor(Color.parseColor("#B3FFFFFF"));
        t.setGravity(Gravity.CENTER);
        t.setMinWidth(dp(34));
        t.setPadding(dp(4), 0, dp(4), 0);
        t.setOnClickListener(v -> setFontScale(fonts().scale + delta));
        return t;
    }

    /** نوارِ تیره با آیکنِ ↕؛ کشیدنِ عمودی = ارتفاعِ کادر ، کشیدنِ افقی = جابه‌جایی ، سمتِ چپ کپسولِ A− | A+ . */
    private View makeGrip() {
        final HatchBar f = new HatchBar(this);
        f.setContentDescription(msg("بکش: تغییرِ اندازه یا جابه‌جایی", "Drag: resize or move"));

        LinearLayout cap = new LinearLayout(this);
        cap.setOrientation(LinearLayout.HORIZONTAL);
        cap.setLayoutDirection(View.LAYOUT_DIRECTION_LTR);
        cap.setGravity(Gravity.CENTER_VERTICAL);
        GradientDrawable capBg = new GradientDrawable();
        capBg.setColor(Color.parseColor("#59000000"));
        capBg.setCornerRadius(dp(10));
        cap.setBackground(capBg);
        cap.addView(fontStep("A\u2212", 11, -0.1f));
        View div = new View(this);
        div.setBackgroundColor(Color.parseColor("#33FFFFFF"));
        cap.addView(div, new LinearLayout.LayoutParams(dp(1), dp(12)));
        cap.addView(fontStep("A+", 14, +0.1f));
        FrameLayout.LayoutParams clp = new FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.WRAP_CONTENT, dp(22), Gravity.START | Gravity.CENTER_VERTICAL);
        clp.setMarginStart(dp(12));
        f.addView(cap, clp);

        // سمتِ راستِ نوارِ پایین: 🔁 تکرار + Aa فونت
        LinearLayout tools = new LinearLayout(this);
        tools.setOrientation(LinearLayout.HORIZONTAL);
        tools.setLayoutDirection(View.LAYOUT_DIRECTION_LTR);
        tools.setGravity(Gravity.CENTER_VERTICAL);
        if (tvRepeat != null) {
            tvRepeat.setMinHeight(dp(26));
            tvRepeat.setMinWidth(dp(36));
            tvRepeat.setTextSize(15);
            tools.addView(tvRepeat, new LinearLayout.LayoutParams(
                    ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT));
        }
        if (tvFontBtn != null) {
            tvFontBtn.setPadding(dp(10), dp(2), dp(10), dp(2));
            LinearLayout.LayoutParams fbLp = new LinearLayout.LayoutParams(
                    ViewGroup.LayoutParams.WRAP_CONTENT, dp(24));
            fbLp.setMarginStart(dp(4));
            tools.addView(tvFontBtn, fbLp);
        }
        FrameLayout.LayoutParams tlp = new FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.WRAP_CONTENT, dp(28), Gravity.END | Gravity.CENTER_VERTICAL);
        tlp.setMarginEnd(dp(22));
        f.addView(tools, tlp);

        final float[] d = new float[6];      // 0 downY, 1 startH(frac), 2 downX, 3 mode(0 نامعلوم/1 اندازه/2 جابه‌جایی), 4 popupX, 5 popupY
        final int slop = ViewConfiguration.get(this).getScaledTouchSlop();
        f.setOnTouchListener((v, ev) -> {
            switch (ev.getActionMasked()) {
                case MotionEvent.ACTION_DOWN:
                    d[0] = ev.getRawY(); d[1] = popupHFrac; d[2] = ev.getRawX(); d[3] = 0;
                    d[4] = popupLp != null ? popupLp.x : 0;
                    d[5] = popupLp != null ? popupLp.y : 0;
                    f.setActive(true);
                    return true;
                case MotionEvent.ACTION_MOVE: {
                    float rdx = ev.getRawX() - d[2], rdy = ev.getRawY() - d[0];
                    if (d[3] == 0 && Math.max(Math.abs(rdx), Math.abs(rdy)) > slop) {
                        d[3] = Math.abs(rdy) >= Math.abs(rdx) ? 1 : 2;
                        popupFree = true;                         // بالای کادر سرِ جایش می‌ماند
                        popupFreeX = (int) d[4]; popupFreeY = (int) d[5];
                        if (d[3] == 2) showPopupCloseTarget();
                    }
                    if (d[3] == 1) {
                        popupHFrac = Math.max(POPUP_H_MIN, Math.min(POPUP_H_MAX, d[1] + rdy / Math.max(1, capH)));
                        applyScrollMax();
                        placePopup();
                    } else if (d[3] == 2) {
                        popupFreeX = Math.round(d[4] + rdx);
                        popupFreeY = Math.round(d[5] + rdy);
                        placePopup();
                        popupHotCheck(ev.getRawX(), ev.getRawY());
                    }
                    return true;
                }
                case MotionEvent.ACTION_UP:
                case MotionEvent.ACTION_CANCEL:
                    f.setActive(false);
                    if (d[3] == 2) popupDragEnd(ev.getActionMasked() == MotionEvent.ACTION_UP);
                    if (d[3] == 1) prefs().edit().putFloat("magHFrac", popupHFrac).apply();
                    return true;
            }
            return true;
        });
        return f;
    }

    /** نوارِ دستگیره با آیکنِ ↕. */
    private final class HatchBar extends FrameLayout {
        private final Paint fill = new Paint(Paint.ANTI_ALIAS_FLAG);
        private final Paint icBg = new Paint(Paint.ANTI_ALIAS_FLAG);
        private final Paint ic = new Paint(Paint.ANTI_ALIAS_FLAG);
        private final Path arrows = new Path();
        private boolean active;

        HatchBar(Context c) {
            super(c);
            setWillNotDraw(false);
            ic.setStyle(Paint.Style.STROKE);
            ic.setStrokeWidth(dp(2));
            ic.setStrokeCap(Paint.Cap.ROUND);
            ic.setStrokeJoin(Paint.Join.ROUND);
            icBg.setColor(Color.parseColor("#80000000"));
        }

        void setActive(boolean a) { active = a; invalidate(); }

        @Override protected void dispatchDraw(Canvas cv) {
            final int w = getWidth(), h = getHeight();
            fill.setColor(active ? Color.parseColor("#40F2C14E") : Color.parseColor("#59000000"));
            cv.drawRect(0, 0, w, h, fill);
            final float cx = w / 2f, cy = h / 2f;
            cv.drawRoundRect(cx - dp(18), cy - dp(11), cx + dp(18), cy + dp(11), dp(11), dp(11), icBg);
            ic.setColor(active ? COLOR_GOLD : Color.WHITE);
            final float a = dp(5.5f), c = dp(3.5f);
            arrows.reset();
            arrows.moveTo(cx, cy - a); arrows.lineTo(cx, cy + a);
            arrows.moveTo(cx - c, cy - a + c); arrows.lineTo(cx, cy - a); arrows.lineTo(cx + c, cy - a + c);
            arrows.moveTo(cx - c, cy + a - c); arrows.lineTo(cx, cy + a); arrows.lineTo(cx + c, cy + a - c);
            cv.drawPath(arrows, ic);
            super.dispatchDraw(cv);
        }
    }

    // ───────── جابه‌جایی و بستنِ کادر (✕ی پایینِ صفحه) ─────────

    /** ✕ی بستن را (که قبل از کادر ساخته شده) دوباره می‌سازد تا روی کادر دیده شود. */
    private void showPopupCloseTarget() {
        if (closeView == null || closeLp == null) return;
        try {
            wm.removeViewImmediate(closeView);
            wm.addView(closeView, closeLp);
        } catch (Exception ignored) {}
        closeView.setVisibility(View.VISIBLE);
    }

    private void popupHotCheck(float rx, float ry) {
        boolean h = closeView != null && Math.hypot(rx - capW / 2.0, ry - (capH - dp(120))) < dp(90);
        if (h == popupHot) return;
        popupHot = h;
        if (closeView != null) closeView.setHot(h);
        if (popup != null) {
            if (h) popup.performHapticFeedback(HapticFeedbackConstants.KEYBOARD_TAP);
            popup.animate().scaleX(h ? 0.55f : 1.02f).scaleY(h ? 0.55f : 1.02f).alpha(h ? 0.6f : 1f).setDuration(140).start();
        }
    }

    /** پایانِ کشیدنِ کادر: روی ✕ رها شد → کادر کوچک و بسته می‌شود؛ وگرنه سرِ جای تازه می‌ماند. */
    private void popupDragEnd(boolean dropped) {
        final boolean onX = popupHot;
        popupHot = false;
        hideCloseTarget();
        if (popup == null) return;
        if (dropped && onX) {
            popup.animate().scaleX(0f).scaleY(0f).alpha(0f).setDuration(150)
                    .withEndAction(this::clearSelection).start();
        } else {
            popup.animate().scaleX(1f).scaleY(1f).alpha(1f).setDuration(140).start();
        }
    }


    // ───────── 👆 انتخابِ لغت/محدوده مستقیماً روی متنِ داخلِ کادر (متنِ اصلی و ترجمه‌ها) ─────────

    private static boolean isWordCh(char c) {
        return Character.isLetterOrDigit(c) || c == '\'' || c == '\u2019' || c == '-' || c == '\u200c';
    }

    /** ضربه روی لغت = همان لغت؛ کشیدنِ افقی = محدوده. بعد از رها کردن، کادرِ «افزودن به داستان / گرامر / لایتنر» باز می‌شود. */
    private void makePickable(final TextView tv, final String lang) {
        tv.setText(tv.getText(), TextView.BufferType.SPANNABLE);
        final int slop = ViewConfiguration.get(this).getScaledTouchSlop();
        final int[] st = new int[]{-1, -1};              // نقطه‌ی شروع و پایانِ انتخاب (offset)
        final float[] dn = new float[2];
        final boolean[] drag = new boolean[]{false};
        final BackgroundColorSpan[] span = new BackgroundColorSpan[1];
        tv.setOnTouchListener((v, e) -> {
            CharSequence cs = tv.getText();
            Layout lay = tv.getLayout();
            if (lay == null || cs.length() == 0 || !(cs instanceof Spannable)) return false;
            final Spannable sp = (Spannable) cs;
            switch (e.getActionMasked()) {
                case MotionEvent.ACTION_DOWN:
                    dn[0] = e.getRawX(); dn[1] = e.getRawY();
                    drag[0] = false;
                    st[0] = st[1] = Math.min(cs.length() - 1, Math.max(0, tv.getOffsetForPosition(e.getX(), e.getY())));
                    paintPick(sp, st, span);
                    return true;
                case MotionEvent.ACTION_MOVE: {
                    float dx = Math.abs(e.getRawX() - dn[0]), dy = Math.abs(e.getRawY() - dn[1]);
                    if (!drag[0] && dx > slop && dx >= dy) {
                        drag[0] = true;
                        if (v.getParent() != null) v.getParent().requestDisallowInterceptTouchEvent(true);
                    }
                    if (drag[0]) {
                        st[1] = Math.min(cs.length() - 1, Math.max(0, tv.getOffsetForPosition(e.getX(), e.getY())));
                        paintPick(sp, st, span);
                    }
                    return true;
                }
                case MotionEvent.ACTION_UP: {
                    int lo = Math.min(st[0], st[1]), hi = Math.max(st[0], st[1]);
                    String full = cs.toString();
                    while (lo > 0 && isWordCh(full.charAt(lo - 1))) lo--;
                    while (hi < full.length() - 1 && isWordCh(full.charAt(hi + 1))) hi++;
                    String w = full.substring(lo, hi + 1).trim()
                            .replaceAll("^[\\p{Punct}\\u2018\\u2019\\u201C\\u201D]+|[\\p{Punct}\\u2018\\u2019\\u201C\\u201D]+$", "");
                    if (!w.isEmpty()) openWordCard(w, lang, w.equals(selOrig) && lang.equals(selSrc));
                    return true;
                }
                case MotionEvent.ACTION_CANCEL:
                    st[0] = st[1] = -1;
                    paintPick(sp, st, span);
                    return true;
            }
            return true;
        });
    }

    private void paintPick(Spannable sp, int[] st, BackgroundColorSpan[] span) {
        if (span[0] != null) { sp.removeSpan(span[0]); span[0] = null; }
        if (st[0] < 0 || st[1] < 0) return;
        String full = sp.toString();
        int lo = Math.min(st[0], st[1]), hi = Math.max(st[0], st[1]);
        if (full.isEmpty()) return;
        while (lo > 0 && isWordCh(full.charAt(lo - 1))) lo--;
        while (hi < full.length() - 1 && isWordCh(full.charAt(hi + 1))) hi++;
        span[0] = new BackgroundColorSpan(Color.parseColor("#8CC9A227"));
        sp.setSpan(span[0], lo, hi + 1, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE);
    }

    /** کشیدنِ سربرگ = جابه‌جایی؛ نگه‌داشتن = «برداشتنِ» کادر؛ رها کردن روی ✕ = بستن. */
    private final class PopupMover implements View.OnTouchListener {
        private final int slop = ViewConfiguration.get(MagnifierService.this).getScaledTouchSlop();
        private final long longMs = ViewConfiguration.getLongPressTimeout();
        private float downX, downY;
        private int startX, startY;
        private boolean moved, picked;
        private final Runnable longRun = () -> {
            if (moved || popup == null) return;
            picked = true;
            popup.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS);
            popup.animate().scaleX(1.02f).scaleY(1.02f).setDuration(120).start();
            showPopupCloseTarget();
        };

        @Override public boolean onTouch(View v, MotionEvent e) {
            if (popup == null || popupLp == null) return false;
            switch (e.getActionMasked()) {
                case MotionEvent.ACTION_DOWN:
                    startX = popupLp.x; startY = popupLp.y;
                    downX = e.getRawX(); downY = e.getRawY();
                    moved = false; picked = false;
                    main.removeCallbacks(longRun);
                    main.postDelayed(longRun, longMs);
                    return true;
                case MotionEvent.ACTION_MOVE: {
                    float dx = e.getRawX() - downX, dy = e.getRawY() - downY;
                    if (!moved && (Math.abs(dx) > slop || Math.abs(dy) > slop)) {
                        moved = true;
                        if (!picked) main.removeCallbacks(longRun);
                        showPopupCloseTarget();          // به‌محضِ شروعِ کشیدن، ✕ی پایینِ صفحه ظاهر می‌شود
                    }
                    if (moved) {
                        popupFree = true;
                        popupFreeX = Math.round(startX + dx);
                        popupFreeY = Math.round(startY + dy);
                        placePopup();
                    }
                    if (picked || moved) popupHotCheck(e.getRawX(), e.getRawY());
                    return true;
                }
                case MotionEvent.ACTION_UP:
                case MotionEvent.ACTION_CANCEL: {
                    main.removeCallbacks(longRun);
                    boolean wasActive = picked || moved;
                    picked = false; moved = false;
                    if (wasActive) popupDragEnd(e.getActionMasked() == MotionEvent.ACTION_UP);
                    return true;
                }
            }
            return true;
        }
    }

    // ───────────────────────── نماها ─────────────────────────

    /** پنجره‌ی هایلایت روی متنِ انتخاب‌شده؛ ضربه/کشیدن روی لغت‌ها = انتخابِ لغت یا محدوده. */
    private final class SelView extends View {
        private final ArrayList<ElemInfo> el;
        private final int ox, oy;
        private int a = -1, b = -1;
        private final Paint blockP = new Paint(Paint.ANTI_ALIAS_FLAG);
        private final Paint blockStroke = new Paint(Paint.ANTI_ALIAS_FLAG);
        private final Paint selP = new Paint(Paint.ANTI_ALIAS_FLAG);

        SelView(Context c, ArrayList<ElemInfo> el, int ox, int oy) {
            super(c);
            this.el = el; this.ox = ox; this.oy = oy;
            blockP.setColor(Color.parseColor("#33C9A227"));
            blockStroke.setStyle(Paint.Style.STROKE);
            blockStroke.setStrokeWidth(dp(2));
            blockStroke.setColor(COLOR_GOLD);
            selP.setColor(Color.parseColor("#8CC9A227"));
        }

        @Override protected void onDraw(Canvas cv) {
            RectF all = new RectF(dp(1), dp(1), getWidth() - dp(1), getHeight() - dp(1));
            cv.drawRoundRect(all, dp(8), dp(8), blockP);
            cv.drawRoundRect(all, dp(8), dp(8), blockStroke);
            if (a >= 0 && b >= 0) {
                int lo = Math.min(a, b), hi = Math.max(a, b);
                for (int i = lo; i <= hi && i < el.size(); i++) {
                    Rect r = el.get(i).r;
                    RectF rf = new RectF(r.left - ox - dp(2), r.top - oy - dp(1), r.right - ox + dp(2), r.bottom - oy + dp(1));
                    cv.drawRoundRect(rf, dp(4), dp(4), selP);
                }
            }
        }

        private boolean farDown = false;   // لمسِ شروع‌شده دور از هر لغت (حاشیه‌ی خالی) = لمسِ بیرون → بستن

        private int nearest(float x, float y) {
            int best = -1; double bd = Double.MAX_VALUE;
            for (int i = 0; i < el.size(); i++) {
                Rect r = el.get(i).r;
                double d = dist(new Rect(r.left - ox, r.top - oy, r.right - ox, r.bottom - oy), x, y);
                if (d < bd) { bd = d; best = i; }
            }
            return best;
        }

        void selectAll() {
            if (el.isEmpty()) return;
            a = 0; b = el.size() - 1;
            invalidate();
            onRangePicked(0, el.size() - 1, el);
        }

        @Override public boolean onTouchEvent(MotionEvent e) {
            switch (e.getActionMasked()) {
                case MotionEvent.ACTION_DOWN: {
                    int n0 = nearest(e.getX(), e.getY());
                    boolean far = n0 < 0;
                    if (!far) {
                        Rect nr = el.get(n0).r;
                        far = dist(new Rect(nr.left - ox, nr.top - oy, nr.right - ox, nr.bottom - oy), e.getX(), e.getY()) > dp(16);
                    }
                    farDown = far;
                    if (far) { a = b = -1; invalidate(); return true; }
                    a = b = n0;
                    invalidate();
                    return true;
                }
                case MotionEvent.ACTION_MOVE: {
                    if (farDown) return true;
                    int i = nearest(e.getX(), e.getY());
                    if (i >= 0 && i != b) { b = i; invalidate(); }
                    return true;
                }
                case MotionEvent.ACTION_UP:
                    if (farDown) { farDown = false; main.post(() -> dismissFromOutside()); return true; }
                    if (a >= 0 && b >= 0) onRangePicked(Math.min(a, b), Math.max(a, b), el);
                    return true;
                case MotionEvent.ACTION_CANCEL:
                    farDown = false;
                    return true;
            }
            return true;
        }
    }

    /** ذره‌بین: کنارِ صفحه = حبابِ گرد (هم‌سبکِ حبابِ ترجمه‌ی زنده)؛ هنگامِ کشیدن = حلقه‌ی با وسطِ شفاف تا متنِ زیرش خوانده شود. */
    private final class LensView extends View {
        private final Paint fill = new Paint(Paint.ANTI_ALIAS_FLAG);
        private final Paint outline = new Paint(Paint.ANTI_ALIAS_FLAG);
        private final Paint gold = new Paint(Paint.ANTI_ALIAS_FLAG);
        private boolean working;

        LensView(Context c) {
            super(c);
            outline.setStyle(Paint.Style.STROKE);
            outline.setStrokeCap(Paint.Cap.ROUND);
            gold.setStyle(Paint.Style.STROKE);
            gold.setStrokeCap(Paint.Cap.ROUND);
        }

        void setBusy(boolean b) { working = b; invalidate(); }

        @Override protected void onDraw(Canvas cv) {
            if (lensMode) drawRing(cv); else drawDisc(cv);
        }

        private void drawRing(Canvas cv) {
            float cx = dp(LENS_C), cy = dp(LENS_C), r = dp(LENS_R);
            float hx0 = cx + r * 0.72f, hy0 = cy + r * 0.72f, hx1 = hx0 + dp(7), hy1 = hy0 + dp(7);
            outline.setColor(COLOR_INK);
            outline.setStrokeWidth(dp(5));
            cv.drawCircle(cx, cy, r, outline);
            cv.drawLine(hx0, hy0, hx1, hy1, outline);
            gold.setColor(working ? Color.WHITE : COLOR_GOLD);
            gold.setStrokeWidth(dp(2.5f));
            cv.drawCircle(cx, cy, r, gold);
            cv.drawLine(hx0, hy0, hx1, hy1, gold);
        }

        private void drawDisc(Canvas cv) {
            float d = getResources().getDisplayMetrics().density;
            float w = getWidth(), h = getHeight();
            float r = Math.min(w, h) / 2f - 8 * d;
            fill.setColor(COLOR_INK);
            cv.drawCircle(w / 2f, h / 2f, r, fill);
            gold.setColor(COLOR_GOLD);
            gold.setStrokeWidth(2 * d);
            cv.drawCircle(w / 2f, h / 2f, r, gold);
            outline.setColor(Color.WHITE);
            outline.setStrokeWidth(2.4f * d);
            float cx = w / 2f - 2 * d, cy = h / 2f - 2 * d, lr = 6 * d;
            cv.drawCircle(cx, cy, lr, outline);
            float o = lr * 0.72f;
            cv.drawLine(cx + o, cy + o, cx + o + 6 * d, cy + o + 6 * d, outline);
        }
    }

    /** دایره‌ی ✕ی بستن: شیشه‌ای تیره با حلقه‌ی تپنده؛ وقتی حباب/ذره‌بین نزدیک می‌شود بزرگ و قرمز می‌شود. */
    private static final class CloseTargetView extends View {
        private final float d;
        private final Paint glow = new Paint(Paint.ANTI_ALIAS_FLAG);
        private final Paint fill = new Paint(Paint.ANTI_ALIAS_FLAG);
        private final Paint ring = new Paint(Paint.ANTI_ALIAS_FLAG);
        private final Paint pulse = new Paint(Paint.ANTI_ALIAS_FLAG);
        private final Paint cross = new Paint(Paint.ANTI_ALIAS_FLAG);
        private final android.animation.ArgbEvaluator argb = new android.animation.ArgbEvaluator();
        private float hot = 0f, t = 0f;
        private android.animation.ValueAnimator hotAnim, pulseAnim;

        CloseTargetView(Context c) {
            super(c);
            d = c.getResources().getDisplayMetrics().density;
            setLayerType(LAYER_TYPE_SOFTWARE, null);
            ring.setStyle(Paint.Style.STROKE);
            ring.setStrokeWidth(1.4f * d);
            pulse.setStyle(Paint.Style.STROKE);
            pulse.setStrokeWidth(1.6f * d);
            cross.setStyle(Paint.Style.STROKE);
            cross.setStrokeCap(Paint.Cap.ROUND);
            cross.setStrokeWidth(2.5f * d);
            cross.setColor(Color.WHITE);
        }

        void setHot(boolean h) {
            if (hotAnim != null) hotAnim.cancel();
            hotAnim = android.animation.ValueAnimator.ofFloat(hot, h ? 1f : 0f);
            hotAnim.setDuration(150);
            hotAnim.setInterpolator(new android.view.animation.OvershootInterpolator(1.6f));
            hotAnim.addUpdateListener(a -> { hot = Math.max(0f, (Float) a.getAnimatedValue()); invalidate(); });
            hotAnim.start();
        }

        @Override protected void onAttachedToWindow() {
            super.onAttachedToWindow();
            pulseAnim = android.animation.ValueAnimator.ofFloat(0f, 1f);
            pulseAnim.setDuration(1300);
            pulseAnim.setRepeatCount(android.animation.ValueAnimator.INFINITE);
            pulseAnim.addUpdateListener(a -> { t = (Float) a.getAnimatedValue(); invalidate(); });
            if (getVisibility() == VISIBLE) pulseAnim.start();
        }

        @Override protected void onVisibilityChanged(View v, int vis) {
            super.onVisibilityChanged(v, vis);
            if (pulseAnim == null) return;
            if (vis == VISIBLE) { if (!pulseAnim.isStarted()) pulseAnim.start(); }
            else pulseAnim.cancel();
        }

        @Override protected void onDetachedFromWindow() {
            super.onDetachedFromWindow();
            if (hotAnim != null) { hotAnim.cancel(); hotAnim = null; }
            if (pulseAnim != null) { pulseAnim.cancel(); pulseAnim = null; }
        }

        @Override protected void onDraw(Canvas cv) {
            float cx = getWidth() / 2f, cy = getHeight() / 2f;
            float r = 26f * d;

            // حلقه‌ی تپنده‌ی بیرونی (راهنمای «اینجا رها کن»)
            float pr = r + (14f * d) * t;
            pulse.setColor((Integer) argb.evaluate(hot, 0xFFFFFFFF, COLOR_REC));
            pulse.setAlpha((int) (110 * (1f - t)));
            cv.drawCircle(cx, cy, pr, pulse);

            float sc = 1f + 0.22f * hot;
            cv.save();
            cv.scale(sc, sc, cx, cy);

            // هاله‌ی قرمز هنگامِ نزدیک شدن
            if (hot > 0.02f) {
                glow.setColor(COLOR_REC);
                glow.setAlpha((int) (70 * hot));
                cv.drawCircle(cx, cy, r + 6f * d, glow);
            }

            int top = (Integer) argb.evaluate(hot, 0xF0333F6E, 0xFFEF5350);
            int bot = (Integer) argb.evaluate(hot, 0xF0141C38, 0xFFC62828);
            fill.setShader(new android.graphics.LinearGradient(cx, cy - r, cx, cy + r, top, bot,
                    android.graphics.Shader.TileMode.CLAMP));
            fill.setShadowLayer(9f * d, 0f, 3f * d, 0x77000000);
            cv.drawCircle(cx, cy, r, fill);

            ring.setColor((Integer) argb.evaluate(hot, 0x66FFFFFF, 0xEEFFFFFF));
            cv.drawCircle(cx, cy, r - 0.7f * d, ring);

            cv.rotate(90f * hot, cx, cy);                    // ✕ هنگامِ نزدیک شدن نرم می‌چرخد
            float k = 7.2f * d;
            cv.drawLine(cx - k, cy - k, cx + k, cy + k, cross);
            cv.drawLine(cx - k, cy + k, cx + k, cy - k, cross);
            cv.restore();
        }
    }
}
