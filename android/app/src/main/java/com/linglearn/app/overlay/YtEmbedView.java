package com.linglearn.app.overlay;

import android.annotation.SuppressLint;
import android.content.Context;
import android.os.Handler;
import android.os.Looper;
import android.view.View;
import android.webkit.JavascriptInterface;
import android.webkit.WebChromeClient;
import android.webkit.WebResourceRequest;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;

import java.util.HashMap;
import java.util.Map;

import io.flutter.plugin.common.BinaryMessenger;
import io.flutter.plugin.common.MethodChannel;
import io.flutter.plugin.common.StandardMessageCodec;
import io.flutter.plugin.platform.PlatformView;
import io.flutter.plugin.platform.PlatformViewFactory;

/** ▶ پلیرِ رسمیِ یوتیوب (IFrame) داخلِ اپ؛ صدای اصلیِ ویدیو، بدونِ هیچ دانلود/ذخیره. */
final class YtEmbedView implements PlatformView {

    static final class Factory extends PlatformViewFactory {
        private final BinaryMessenger messenger;

        Factory(BinaryMessenger messenger) {
            super(StandardMessageCodec.INSTANCE);
            this.messenger = messenger;
        }

        @Override
        public PlatformView create(Context context, int viewId, Object args) {
            Object id = args instanceof Map ? ((Map<?, ?>) args).get("videoId") : null;
            return new YtEmbedView(context, messenger, viewId, id == null ? "" : id.toString());
        }
    }

    private static final String BASE = "https://com.linglearn.app";

    private final WebView web;
    private final MethodChannel channel;
    private final Handler main = new Handler(Looper.getMainLooper());
    private boolean disposed = false;

    @SuppressLint({"SetJavaScriptEnabled", "AddJavascriptInterface"})
    private YtEmbedView(Context context, BinaryMessenger messenger, int viewId, String videoId) {
        web = new WebView(context);
        WebSettings s = web.getSettings();
        s.setJavaScriptEnabled(true);
        s.setDomStorageEnabled(true);
        s.setMediaPlaybackRequiresUserGesture(false);
        web.setBackgroundColor(0xFF000000);
        web.setWebChromeClient(new WebChromeClient());
        web.setWebViewClient(new WebViewClient() {
            @Override
            public boolean shouldOverrideUrlLoading(WebView v, WebResourceRequest r) {
                return r.isForMainFrame();   // لمسِ لوگو/پیوندها صفحه را از پلیر بیرون نبرد
            }
        });
        web.addJavascriptInterface(new Js(), "Z");

        channel = new MethodChannel(messenger, "com.linglearn.app/yt_player_" + viewId);
        channel.setMethodCallHandler((call, result) -> {
            Object a = call.arguments;
            double n = a instanceof Number ? ((Number) a).doubleValue() : 0;
            switch (call.method) {
                case "play": js("p.playVideo()"); break;
                case "pause": js("p.pauseVideo()"); break;
                case "seek": js("p.seekTo(" + (n / 1000.0) + ",true)"); break;
                case "rate": js("p.setPlaybackRate(" + n + ")"); break;
                case "mute": js(n > 0 ? "p.mute()" : "p.unMute()"); break;
                default: result.notImplemented(); return;
            }
            result.success(null);
        });

        if (YtMedia.isValidYouTubeVideoId(videoId)) {
            String html = "<!DOCTYPE html><html><head>"
                    + "<meta name='viewport' content='width=device-width,initial-scale=1'>"
                    + "<meta name='referrer' content='strict-origin-when-cross-origin'>"
                    + "<style>html,body,#p{margin:0;padding:0;width:100%;height:100%;background:#000}</style>"
                    + "</head><body><div id='p'></div>"
                    + "<script src='https://www.youtube.com/iframe_api'></script><script>"
                    + "var p;function onYouTubeIframeAPIReady(){p=new YT.Player('p',{videoId:'" + videoId + "',"
                    + "width:'100%',height:'100%',playerVars:{playsinline:1,rel:0,origin:'" + BASE + "'},"
                    + "events:{onReady:function(){p.playVideo();setInterval(function(){"
                    + "Z.tick(p.getCurrentTime()||0,p.getDuration()||0,p.getPlayerState()===1);},250);},"
                    + "onError:function(e){Z.error(e.data);}}});}"
                    + "</script></body></html>";
            web.loadDataWithBaseURL(BASE, html, "text/html", "utf-8", null);
        }
    }

    private void js(String code) {
        if (!disposed) web.evaluateJavascript("if(window.p&&p.playVideo){" + code + "}", null);
    }

    private final class Js {
        @JavascriptInterface
        public void tick(final double sec, final double dur, final boolean playing) {
            main.post(() -> {
                if (disposed) return;
                Map<String, Object> m = new HashMap<>();
                m.put("ms", (long) (sec * 1000));
                m.put("dur", (long) (dur * 1000));
                m.put("playing", playing);
                channel.invokeMethod("tick", m);
            });
        }

        @JavascriptInterface
        public void error(final int code) {
            main.post(() -> {
                if (!disposed) channel.invokeMethod("error", code);
            });
        }
    }

    @Override
    public View getView() { return web; }

    @Override
    public void dispose() {
        disposed = true;
        channel.setMethodCallHandler(null);
        web.loadUrl("about:blank");
        web.destroy();
    }
}
