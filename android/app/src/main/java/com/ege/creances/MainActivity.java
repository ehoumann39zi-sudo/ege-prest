package com.ege.creances;

import android.app.Activity;
import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.Intent;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.view.Window;
import android.webkit.JavascriptInterface;
import android.webkit.WebChromeClient;
import android.webkit.WebResourceRequest;
import android.webkit.WebResourceResponse;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;

import java.io.ByteArrayInputStream;
import java.io.ByteArrayOutputStream;
import java.io.InputStream;

/**
 * Créances — Suivi des créances et des dettes (version Android).
 * L'application (assets/index.html) est affichée dans un WebView ;
 * les données restent enregistrées sur le téléphone (stockage local persistant).
 */
public class MainActivity extends Activity {

    static final String HOST = "creances.local";
    static final String START = "https://" + HOST + "/index.html";
    static final String CHANNEL = "creances";
    static final int ICON = R.mipmap.ic_launcher;

    private WebView web;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        Window w = getWindow();
        w.setStatusBarColor(0xffb02a35);
        w.setNavigationBarColor(0xff1d1416);

        web = new WebView(this);
        web.setBackgroundColor(0xfffaf7f6);
        WebSettings s = web.getSettings();
        s.setJavaScriptEnabled(true);
        s.setDomStorageEnabled(true);          // stockage local (les données)
        s.setDatabaseEnabled(true);
        s.setMediaPlaybackRequiresUserGesture(false); // sonnerie à l'ouverture
        s.setTextZoom(100);
        s.setAllowFileAccess(false);

        web.addJavascriptInterface(new Bridge(), "AndroidApp");
        web.setWebChromeClient(new WebChromeClient());
        web.setWebViewClient(new Client());
        setContentView(web);

        createChannel();
        if (savedInstanceState == null) web.loadUrl(START);
        else web.restoreState(savedInstanceState);
    }

    @Override
    protected void onSaveInstanceState(Bundle out) {
        super.onSaveInstanceState(out);
        if (web != null) web.saveState(out);
    }

    @Override
    public void onBackPressed() {
        // Le bouton Retour ferme d'abord les fenêtres ouvertes (formulaires, rapport)
        if (web != null && web.canGoBack()) web.goBack();
        else moveTaskToBack(true);
    }

    /* ---------- serveur local : https://creances.local/… → assets ---------- */
    private class Client extends WebViewClient {
        @Override
        public WebResourceResponse shouldInterceptRequest(WebView view, WebResourceRequest req) {
            Uri u = req.getUrl();
            if (u == null || !HOST.equals(u.getHost())) return null;
            String path = u.getPath();
            if (path == null || path.length() <= 1) path = "/index.html";
            if (path.contains("..")) return null;
            try {
                byte[] data = read(getAssets().open(path.substring(1)));
                String mime = path.endsWith(".html") ? "text/html" : path.endsWith(".js") ? "application/javascript"
                        : path.endsWith(".css") ? "text/css" : path.endsWith(".png") ? "image/png" : "application/octet-stream";
                if (path.endsWith(".html")) {
                    String html = new String(data, "UTF-8");
                    html = html.replaceFirst("<head>", "<head><script>window.__APK=true;window.__ANDROID=true;</script>");
                    data = html.getBytes("UTF-8");
                }
                return new WebResourceResponse(mime, "utf-8", new ByteArrayInputStream(data));
            } catch (Exception e) {
                return null;
            }
        }

        @Override
        public boolean shouldOverrideUrlLoading(WebView view, WebResourceRequest req) {
            Uri u = req.getUrl();
            if (u != null && HOST.equals(u.getHost())) return false;
            try { startActivity(new Intent("android.intent.action.VIEW", u)); } catch (Exception ignored) {}
            return true;
        }
    }

    static byte[] read(InputStream in) throws java.io.IOException {
        ByteArrayOutputStream bo = new ByteArrayOutputStream();
        byte[] b = new byte[16384];
        int n;
        while ((n = in.read(b)) > 0) bo.write(b, 0, n);
        in.close();
        return bo.toByteArray();
    }

    /* ---------- pont JavaScript : window.AndroidApp ---------- */
    public class Bridge {
        @JavascriptInterface
        public void notify(final String title, final String text) {
            runOnUiThread(new Runnable() { public void run() { showNotif(title, text); } });
        }

        @JavascriptInterface
        public void clearNotif() {
            runOnUiThread(new Runnable() { public void run() {
                NotificationManager nm = (NotificationManager) getSystemService("notification");
                if (nm != null) nm.cancelAll();
            } });
        }

        @JavascriptInterface
        public void exit() {
            runOnUiThread(new Runnable() { public void run() { finishAndRemoveTask(); } });
        }
    }

    private void createChannel() {
        try {
            NotificationManager nm = (NotificationManager) getSystemService("notification");
            NotificationChannel ch = new NotificationChannel(CHANNEL, "Alertes Créances", 4 /* IMPORTANCE_HIGH */);
            ch.setDescription("Modifications faites sur un autre appareil");
            nm.createNotificationChannel(ch);
        } catch (Exception ignored) {}
    }

    private void showNotif(String title, String text) {
        try {
            if (Build.VERSION.SDK_INT >= 33
                    && checkSelfPermission("android.permission.POST_NOTIFICATIONS") != 0) {
                requestPermissions(new String[]{"android.permission.POST_NOTIFICATIONS"}, 1);
                return;
            }
            Intent i = new Intent(this, MainActivity.class);
            i.setFlags(0x20000000 | 0x04000000); // SINGLE_TOP | CLEAR_TOP
            PendingIntent pi = PendingIntent.getActivity(this, 0, i, 0x04000000 | 0x08000000); // IMMUTABLE | UPDATE_CURRENT
            Notification n = new Notification.Builder(this, CHANNEL)
                    .setSmallIcon(ICON)
                    .setContentTitle(title)
                    .setContentText(text)
                    .setStyle(new Notification.BigTextStyle().bigText(text))
                    .setContentIntent(pi)
                    .setAutoCancel(true)
                    .build();
            NotificationManager nm = (NotificationManager) getSystemService("notification");
            nm.notify(1, n);
        } catch (Exception ignored) {}
    }
}
