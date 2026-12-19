package il.shmirat.halashon;

import android.Manifest;
import android.app.Activity;
import android.app.TimePickerDialog;
import android.content.Intent;
import android.graphics.Insets;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.provider.Settings;
import android.view.View;
import android.view.WindowInsets;
import android.webkit.JavascriptInterface;
import android.webkit.ValueCallback;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.widget.FrameLayout;
import android.widget.TimePicker;
import android.window.OnBackInvokedCallback;
import android.window.OnBackInvokedDispatcher;
import org.json.JSONObject;

/** The screens are a local page (assets/index.html). This class gives it the phone's features. */
public class MainActivity extends Activity {
    private static final String PRIVACY = "https://sites.google.com/view/shmirat-halashon";
    private static final String SOURCE = "https://www.sefaria.org/Chafetz_Chaim";
    private WebView web;

    @Override protected void onCreate(Bundle b) {
        super.onCreate(b);
        Daily.channel(this);
        web = new WebView(this);
        web.setBackgroundColor(getResources().getColor(R.color.bg, getTheme()));
        web.getSettings().setJavaScriptEnabled(true);
        web.getSettings().setAllowContentAccess(false);
        web.getSettings().setAllowFileAccess(false);              // the packaged page still loads; phone files do not
        web.getSettings().setAllowFileAccessFromFileURLs(false);
        web.getSettings().setAllowUniversalAccessFromFileURLs(false);
        web.getSettings().setBlockNetworkLoads(true);
        web.getSettings().setGeolocationEnabled(false);
        web.getSettings().setSaveFormData(false);
        web.setWebViewClient(new WebViewClient() {
            @SuppressWarnings("deprecation")
            @Override public boolean shouldOverrideUrlLoading(WebView v, String url) {
                // Only the links that the app itself shows. The dialler opens, but nothing is called by itself.
                if (url.equals(SOURCE) || url.equals(PRIVACY)) open(new Intent(Intent.ACTION_VIEW, Uri.parse(url)));
                else if (url.equals("tel:100") || url.equals("tel:118")) open(new Intent(Intent.ACTION_DIAL, Uri.parse(url)));
                return true;
            }
        });
        web.addJavascriptInterface(new Bridge(), "Phone");
        FrameLayout root = new FrameLayout(this);
        root.setBackgroundColor(getResources().getColor(R.color.board, getTheme()));
        root.addView(web);
        setContentView(root);
        if (Build.VERSION.SDK_INT >= 35) {     // the app draws behind the system bars: keep the page between them
            getWindow().setNavigationBarContrastEnforced(false);
            root.setOnApplyWindowInsetsListener(new View.OnApplyWindowInsetsListener() {
                @Override public WindowInsets onApplyWindowInsets(View v, WindowInsets w) {
                    Insets i = w.getInsets(WindowInsets.Type.systemBars() | WindowInsets.Type.displayCutout() | WindowInsets.Type.ime());
                    v.setPadding(i.left, i.top, i.right, i.bottom);
                    return WindowInsets.CONSUMED;
                }
            });
        }
        if (Build.VERSION.SDK_INT >= 33) getOnBackInvokedDispatcher().registerOnBackInvokedCallback(
                OnBackInvokedDispatcher.PRIORITY_DEFAULT, new OnBackInvokedCallback() {
                    @Override public void onBackInvoked() { back(); }
                });
        web.loadUrl("file:///android_asset/index.html");
    }

    @Override protected void onNewIntent(Intent i) {
        super.onNewIntent(i);
        if ("today".equals(i.getAction())) js("window.showToday&&showToday()");
    }

    @Override protected void onPause() { web.onPause(); super.onPause(); }   // nothing moves in the background

    @Override protected void onResume() {
        super.onResume();
        web.onResume();
        Daily.catchUp(this);
        Daily.schedule(this);
        js("window.refresh&&refresh()");
    }

    @Override public void onRequestPermissionsResult(int r, String[] p, int[] g) { js("window.refresh&&refresh()"); }

    @SuppressWarnings("deprecation")
    @Override public void onBackPressed() { back(); }   // Android 12 and older

    private void back() {
        web.evaluateJavascript("window.goBack?goBack():false", new ValueCallback<String>() {
            @Override public void onReceiveValue(String handled) { if (!"true".equals(handled)) finish(); }
        });
    }

    @Override protected void onDestroy() { web.destroy(); super.onDestroy(); }

    private void js(String s) { web.evaluateJavascript(s, null); }
    private void open(Intent i) { try { startActivity(i); } catch (Exception e) { android.util.Log.w("Main", e); } }

    private void askPermission() {
        if (Build.VERSION.SDK_INT >= 33) requestPermissions(new String[]{Manifest.permission.POST_NOTIFICATIONS}, 1);
    }

    /** Called from the page, off the main thread. */
    private final class Bridge {
        @JavascriptInterface public String state() {
            MainActivity c = MainActivity.this;
            try {
                return new JSONObject().put("started", Daily.started(c)).put("index", Daily.index(c))
                        .put("hour", Daily.hour(c)).put("minute", Daily.minute(c)).put("skip", Daily.skip(c))
                        .put("allowed", Daily.allowed(c)).put("exact", Daily.exact(c) || Daily.prefs(c).getBoolean("later", false))
                        .put("exactOn", Daily.exact(c)).put("saved", Daily.saved(c)).put("finish", Daily.finish(c)).toString();
            } catch (Exception e) { return "{}"; }
        }

        @JavascriptInterface public void start() {
            runOnUiThread(new Runnable() { @Override public void run() {
                Daily.prefs(MainActivity.this).edit().putBoolean("started", true).commit();
                Daily.catchUp(MainActivity.this);
                Daily.schedule(MainActivity.this);
                askPermission();
                js("refresh()");
            }});
        }

        @JavascriptInterface public void pickTime() {
            runOnUiThread(new Runnable() { @Override public void run() {
                new TimePickerDialog(MainActivity.this, new TimePickerDialog.OnTimeSetListener() {
                    @Override public void onTimeSet(TimePicker v, int h, int m) {
                        Daily.prefs(MainActivity.this).edit().putInt("hour", h).putInt("minute", m).commit();
                        Daily.schedule(MainActivity.this);
                        js("refresh()");
                    }
                }, Daily.hour(MainActivity.this), Daily.minute(MainActivity.this), true).show();
            }});
        }

        @JavascriptInterface public void setSkip(boolean on) {
            Daily.prefs(MainActivity.this).edit().putBoolean("skip", on).commit();
            Daily.schedule(MainActivity.this);
        }

        @JavascriptInterface public void continueFrom(int i) {
            try { if (i < 0 || i >= Daily.data(MainActivity.this).length()) return; } catch (Exception e) { return; }
            Daily.prefs(MainActivity.this).edit().putInt("index", i)
                    .putString("last", Days.key(Daily.now())).commit();
        }

        @JavascriptInterface public void save(int i) {
            try { if (i >= 0 && i < Daily.data(MainActivity.this).length()) Daily.toggleSaved(MainActivity.this, i); }
            catch (Exception e) { android.util.Log.w("Main", e); }
        }

        @JavascriptInterface public void test() {
            runOnUiThread(new Runnable() { @Override public void run() {
                if (!Daily.allowed(MainActivity.this)) askPermission();
                Daily.show(MainActivity.this);
            }});
        }

        @JavascriptInterface public void share(String text) {
            open(Intent.createChooser(new Intent(Intent.ACTION_SEND).setType("text/plain")
                    .putExtra(Intent.EXTRA_TEXT, text), null));
        }

        /** Opens the phone's own screen for allowing an exact time. */
        @JavascriptInterface public void exact() {
            if (Build.VERSION.SDK_INT >= 31) open(new Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM, Uri.parse("package:" + getPackageName())));
        }

        @JavascriptInterface public void later() { Daily.prefs(MainActivity.this).edit().putBoolean("later", true).commit(); }

        @JavascriptInterface public void appSettings() {
            open(new Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:" + getPackageName())));
        }
    }
}
