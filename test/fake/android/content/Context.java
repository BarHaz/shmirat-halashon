package android.content; import java.util.*;
public class Context { public static final int MODE_PRIVATE=0; public static final String ALARM_SERVICE="alarm",NOTIFICATION_SERVICE="n";
 Map<String,Object> m=new HashMap<>(); public android.app.AlarmManager am=new android.app.AlarmManager(); public android.app.NotificationManager nm=new android.app.NotificationManager();
 public SharedPreferences getSharedPreferences(String n,int k){return new SharedPreferences(m);} public Object getSystemService(String s){return s.equals("alarm")?am:nm;}
 public android.content.res.AssetManager getAssets(){return new android.content.res.AssetManager();} public String getString(int i){return "s"+i;} }
