package il.shmirat.halashon;
import android.content.*; import java.nio.file.*; import java.util.*;
public class FlowTest {
  static void ok(boolean b,String m){ if(!b) throw new AssertionError(m); System.out.println("ok  "+m); }
  static Calendar cal(int y,int m,int d,int h,int mi){ Calendar c=new GregorianCalendar(y,m-1,d,h,mi); return c; }
  static void at(int y,int m,int d,int h,int mi){ Daily.testNow=cal(y,m,d,h,mi).getTimeInMillis(); }
  public static void main(String[] a) throws Exception {
    TimeZone.setDefault(TimeZone.getTimeZone("Asia/Jerusalem"));
    Set<String> want=new TreeSet<>(Files.readAllLines(Paths.get("build/yt.txt"))),got=new TreeSet<>();
    for(Calendar c=cal(2024,1,1,12,0);c.get(Calendar.YEAR)<2100;c.add(Calendar.DAY_OF_MONTH,1)) if(Days.isYomTov(c)) got.add(Days.key(c));
    ok(want.equals(got),"Yom Tov matches ICU for 2024-2099: "+got.size()+" days");
    // a full simulated year: the alarm fires exactly when scheduled
    Context c=new Context(); at(2026,12,16,21,0); Daily.prefs(c).putBoolean("started",true); Daily.catchUp(c); Daily.schedule(c);
    AlarmReceiver r=new AlarmReceiver(); int fired=0,holy=0; Calendar end=cal(2027,12,16,21,0); Set<String> days=new HashSet<>(); int expect=0,badTime=0,badOrder=0;
    while(c.am.at<end.getTimeInMillis()){ Daily.testNow=c.am.at; Calendar n=Daily.now(); if(Days.isHoly(n)) holy++; if(n.get(Calendar.HOUR_OF_DAY)!=7||n.get(Calendar.MINUTE)!=30) badTime++;
      r.onReceive(c,new Intent()); fired++; expect++; days.add(Days.key(n));
      if(!c.nm.shown.get(fired-1).equals(Daily.data(c).getJSONObject(expect%177).getString("short"))) badOrder++; ok2(c.am.at>Daily.testNow); }
    int allowed=0; for(Calendar d=cal(2026,12,17,7,30);d.before(end);d.add(Calendar.DAY_OF_MONTH,1)) if(!Days.isHoly(d)) allowed++;
    ok(fired==allowed&&days.size()==fired,"one notification on every weekday of the year: "+fired+" of "+allowed);
    ok(holy==0,"none on Shabbat or Yom Tov"); ok(badTime==0,"always 07:30, through both clock changes"); ok(badOrder==0,"in book order, and back to the start after 177");
    // first day
    c=new Context(); at(2026,12,16,6,0); Daily.prefs(c).putBoolean("started",true); Daily.catchUp(c); Daily.schedule(c); Daily.testNow=c.am.at; r.onReceive(c,new Intent()); ok(Daily.index(c)==0,"installed before the hour: first halacha the same morning");
    // phone off over the alarm
    at(2026,12,17,9,0); new BootReceiver().onReceive(c,new Intent().setAction("boot")); ok(c.nm.shown.size()==2&&Daily.index(c)==1,"phone turned on late: shown on restart");
    new BootReceiver().onReceive(c,new Intent().setAction("boot")); ok(c.nm.shown.size()==2,"second restart the same day: not shown again");
    at(2026,12,17,12,0); Daily.catchUp(c); ok(Daily.index(c)==1,"opening the app again does not skip ahead");
    // exact time not allowed by the user, and then allowed
    c.am.may=false; Daily.schedule(c); ok(!c.am.wasExact&&c.am.at>Daily.testNow,"without permission for an exact time: still scheduled");
    c.am.may=true; new BootReceiver().onReceive(c,new Intent().setAction("permission")); ok(c.am.wasExact,"permission given: switches to the exact time");
    // saved sections, and the expected end of the book
    Daily.toggleSaved(c,3); Daily.toggleSaved(c,17); Daily.toggleSaved(c,3); ok(Daily.saved(c).equals("17"),"saving and removing sections");
    c=new Context(); at(2026,12,16,21,0); Daily.prefs(c).putBoolean("started",true); Daily.catchUp(c); Daily.schedule(c); long fin=Daily.finish(c); int steps=0; while(Daily.index(c)<176){Daily.testNow=c.am.at; r.onReceive(c,new Intent()); steps++;} ok(Daily.now().getTimeInMillis()==fin&&steps==176,"the end date shown is the day the last section arrives");
    // evening hour on Friday
    Calendar n=Days.next(cal(2026,12,18,10,0),20,0,true); ok(Days.key(n).equals("2026-12-20"),"20:00 on Friday moves to Sunday");
    n=Days.next(cal(2026,12,18,10,0),20,0,false); ok(Days.key(n).equals("2026-12-18"),"setting off: Friday evening allowed");
  }
  static void ok2(boolean b){ if(!b) throw new AssertionError("alarm not in the future"); }
}
