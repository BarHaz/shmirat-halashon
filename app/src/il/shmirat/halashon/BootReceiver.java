package il.shmirat.halashon;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;

/** Alarms are lost on restart, and must move when the clock or time zone changes. */
public class BootReceiver extends BroadcastReceiver {
    @Override public void onReceive(Context c, Intent i) {
        if (Intent.ACTION_BOOT_COMPLETED.equals(i.getAction()) && Daily.catchUp(c)) Daily.show(c);
        Daily.schedule(c);
    }
}
