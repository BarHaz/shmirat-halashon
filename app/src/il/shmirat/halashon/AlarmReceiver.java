package il.shmirat.halashon;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;

public class AlarmReceiver extends BroadcastReceiver {
    @Override public void onReceive(Context c, Intent i) {
        if (!Daily.started(c)) return;
        if (!Days.isSkipped(Daily.now(), Daily.hour(c), Daily.skip(c))) {
            Daily.advance(c);
            Daily.show(c);
        }
        Daily.schedule(c);
    }
}
