package il.shmirat.halashon;

import android.app.AlarmManager;
import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.os.Build;
import java.io.ByteArrayOutputStream;
import java.io.InputStream;
import java.util.Calendar;
import org.json.JSONArray;
import org.json.JSONObject;

/** State, scheduling and the notification itself. */
final class Daily {
    private static final String CHANNEL = "daily";
    private static JSONArray data;

    static long testNow;   // set only by the tests

    private Daily() {}

    static Calendar now() {
        Calendar c = Calendar.getInstance();
        if (testNow != 0) c.setTimeInMillis(testNow);
        return c;
    }

    static SharedPreferences prefs(Context c) { return c.getSharedPreferences("daily", Context.MODE_PRIVATE); }
    static int hour(Context c) { return prefs(c).getInt("hour", 7); }
    static int minute(Context c) { return prefs(c).getInt("minute", 30); }
    static boolean skip(Context c) { return prefs(c).getBoolean("skip", true); }
    static boolean started(Context c) { return prefs(c).getBoolean("started", false); }
    static int index(Context c) { return prefs(c).getInt("index", 0); }

    static synchronized JSONArray data(Context c) throws Exception {
        if (data == null) {
            InputStream in = c.getAssets().open("data.js");
            ByteArrayOutputStream out = new ByteArrayOutputStream();
            byte[] b = new byte[16384];
            for (int n; (n = in.read(b)) > 0; ) out.write(b, 0, n);
            in.close();
            String s = out.toString("UTF-8");
            data = new JSONArray(s.substring(s.indexOf('=') + 1));
        }
        return data;
    }

    /** Moves to the next halacha once per calendar day. */
    static void advance(Context c) {
        String today = Days.key(now());
        String last = prefs(c).getString("last", "");
        if (last.equals(today)) return;
        int i = index(c);
        try { if (last.length() > 0) i = (i + 1) % data(c).length(); } catch (Exception e) { return; }
        prefs(c).edit().putInt("index", i).putString("last", today).commit();
    }

    /** When the last section will be shown, at one section per allowed day. */
    static long finish(Context c) {
        Calendar d = now();
        try {
            int left = data(c).length() - 1 - index(c) + (prefs(c).getString("last", "").length() == 0 ? 1 : 0);
            for (; left > 0; left--) d = Days.next(d, hour(c), minute(c), skip(c));
        } catch (Exception e) { /* keep today */ }
        return d.getTimeInMillis();
    }

    /** Saved sections, as "3,17". */
    static String saved(Context c) { return prefs(c).getString("saved", ""); }

    static void toggleSaved(Context c, int i) {
        StringBuilder out = new StringBuilder();
        boolean had = false;
        for (String s : saved(c).split(",")) {
            if (s.length() == 0) continue;
            if (s.equals(String.valueOf(i))) { had = true; continue; }
            out.append(out.length() > 0 ? "," : "").append(s);
        }
        if (!had) out.append(out.length() > 0 ? "," : "").append(i);
        prefs(c).edit().putString("saved", out.toString()).commit();
    }

    /** If today's time has passed without an alarm (phone was off), catch up. Returns true if it did. */
    static boolean catchUp(Context c) {
        if (!started(c)) return false;
        Calendar now = now();
        if (prefs(c).getString("last", "").equals(Days.key(now))) return false;
        if (Days.isSkipped(now, hour(c), skip(c))) return false;
        if (now.before(Days.at(now, hour(c), minute(c)))) return false;
        advance(c);
        return true;
    }

    static void schedule(Context c) {
        if (!started(c)) return;
        long when = Days.next(now(), hour(c), minute(c), skip(c)).getTimeInMillis();
        AlarmManager am = (AlarmManager) c.getSystemService(Context.ALARM_SERVICE);
        PendingIntent pi = PendingIntent.getBroadcast(c, 1, new Intent(c, AlarmReceiver.class),
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
        if (exact(c)) {
            try { am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, when, pi); return; }
            catch (SecurityException e) { /* permission was just taken away: use the approximate alarm */ }
        }
        am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, when, pi);
    }

    /** On Android 12+ the user decides whether an app may wake up at an exact time. */
    static boolean exact(Context c) {
        return Build.VERSION.SDK_INT < 31 || ((AlarmManager) c.getSystemService(Context.ALARM_SERVICE)).canScheduleExactAlarms();
    }

    /** Android 8+ shows notifications only through a channel. */
    static void channel(Context c) {
        if (Build.VERSION.SDK_INT < 26) return;
        NotificationChannel ch = new NotificationChannel(CHANNEL, c.getString(R.string.channel), NotificationManager.IMPORTANCE_HIGH);
        ch.setLockscreenVisibility(Notification.VISIBILITY_PUBLIC);
        ((NotificationManager) c.getSystemService(Context.NOTIFICATION_SERVICE)).createNotificationChannel(ch);
    }

    static boolean allowed(Context c) {
        return Build.VERSION.SDK_INT < 24
                || ((NotificationManager) c.getSystemService(Context.NOTIFICATION_SERVICE)).areNotificationsEnabled();
    }

    @SuppressWarnings("deprecation")
    static void show(Context c) {
        try {
            channel(c);
            JSONObject h = data(c).getJSONObject(index(c));
            String text = h.getString("short"), ref = h.getString("ref");
            Intent open = new Intent(c, MainActivity.class).setAction("today")
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP | Intent.FLAG_ACTIVITY_SINGLE_TOP);
            Notification.Builder b = (Build.VERSION.SDK_INT >= 26 ? new Notification.Builder(c, CHANNEL) : new Notification.Builder(c))
                    .setSmallIcon(R.drawable.ic_stat)
                    .setColor(0xFF8A5A22)
                    .setContentTitle(c.getString(R.string.notif_title))
                    .setContentText(text)
                    .setStyle(new Notification.BigTextStyle().bigText(text + "\n\n" + ref))
                    .setContentIntent(PendingIntent.getActivity(c, 2, open, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE))
                    .setVisibility(Notification.VISIBILITY_PUBLIC)
                    .setCategory(Notification.CATEGORY_REMINDER)
                    .setPriority(Notification.PRIORITY_HIGH)
                    .setDefaults(Notification.DEFAULT_ALL)
                    .setAutoCancel(true);
            ((NotificationManager) c.getSystemService(Context.NOTIFICATION_SERVICE)).notify(1, b.build());
        } catch (Exception e) { android.util.Log.e("Daily", "show", e); }
    }
}
