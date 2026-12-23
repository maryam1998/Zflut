package com.linglearn.app;

import android.content.ClipData;
import android.content.ClipboardManager;
import android.content.Context;

import androidx.annotation.NonNull;

import com.linglearn.app.overlay.LinglearnBridge;
import com.linglearn.app.overlay.LipSyncModel;

import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodChannel;

public class MainActivity extends FlutterActivity {
    @Override
    public void configureFlutterEngine(@NonNull FlutterEngine flutterEngine) {
        super.configureFlutterEngine(flutterEngine);
        flutterEngine.getPlugins().add(new LinglearnBridge());

        // 👄 دانلودِ پس‌زمینه‌ی مدلِ Lip Sync (فقط اگر هنوز کامل نشده)
        LipSyncModel.ensure(getApplicationContext());

        // خواندنِ HTMLِ کلیپ‌بورد برای چسباندن با حفظِ جدول و بولد
        new MethodChannel(flutterEngine.getDartExecutor().getBinaryMessenger(),
                "com.linglearn.app/clipboard").setMethodCallHandler((call, result) -> {
            if (!"getHtml".equals(call.method)) {
                result.notImplemented();
                return;
            }
            String html = null;
            try {
                ClipboardManager cm =
                        (ClipboardManager) getSystemService(Context.CLIPBOARD_SERVICE);
                ClipData clip = cm == null ? null : cm.getPrimaryClip();
                if (clip != null && clip.getItemCount() > 0) {
                    html = clip.getItemAt(0).getHtmlText();
                }
            } catch (Exception ignored) {
            }
            result.success(html);
        });
    }
}
