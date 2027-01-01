package com.linglearn.app;

import android.content.ClipData;
import android.content.ClipboardManager;
import android.content.Context;
import android.os.Bundle;

import androidx.annotation.NonNull;

import com.linglearn.app.overlay.LinglearnBridge;
import com.linglearn.app.overlay.ScreenGuard;

import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodChannel;

public class MainActivity extends FlutterActivity {
    // 🛡 اسکرین‌شات و ضبطِ صفحه فقط برای مدیر
    private ScreenGuard screenGuard;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        screenGuard = new ScreenGuard(this); // پیش از ساخته شدنِ صفحه، تا از همان اول بسته باشد
        super.onCreate(savedInstanceState);
    }

    @Override
    protected void onResume() {
        super.onResume();
        screenGuard.check();
    }

    @Override
    protected void onDestroy() {
        screenGuard.dispose();
        super.onDestroy();
    }

    @Override
    public void configureFlutterEngine(@NonNull FlutterEngine flutterEngine) {
        super.configureFlutterEngine(flutterEngine);
        HangLog.start(this); // 🩺 لاگِ موقتِ هنگ
        flutterEngine.getPlugins().add(new LinglearnBridge());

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
