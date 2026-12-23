package com.linglearn.app.overlay;

import android.app.ActivityManager;
import android.content.Context;

import java.io.File;

/**
 * 👄 مدلِ Phoneme برای Lip Sync. لینک و نسخه در {@link ModelCatalog} و دانلود با
 * {@link ModelDownloadManager}. دانلود فقط وقتی شروع می‌شود که تماس با صدای اپ باز شود.
 */
public final class LipSyncModel {
    private LipSyncModel() {}

    static File dir(Context c) { return new File(c.getFilesDir(), "lipsync"); }
    static File model(Context c) { return new File(dir(c), "model.int8.onnx"); }
    static File tokens(Context c) { return new File(dir(c), "tokens.txt"); }

    static boolean isReady(Context c) {
        return ModelDownloadManager.isInstalled(dir(c), ModelCatalog.LIPSYNC_ZIPA);
    }

    /** وقتی Lip Sync واقعاً لازم است صدا زده می‌شود؛ اگر مدل هست کاری نمی‌کند. */
    public static void ensure(Context context) {
        try {
            // گوشیِ کم‌رم مدل را اجرا نمی‌کند (LipSync.session)، پس دانلود هم لازم نیست
            ActivityManager am = (ActivityManager) context.getSystemService(Context.ACTIVITY_SERVICE);
            ActivityManager.MemoryInfo mi = new ActivityManager.MemoryInfo();
            am.getMemoryInfo(mi);
            if (am.isLowRamDevice() || mi.totalMem < 2_800_000_000L) return;
        } catch (Throwable ignored) {}
        ModelDownloadManager.request(context, ModelCatalog.LIPSYNC_ZIPA, dir(context));
    }
}
