package android.content; import java.util.*;
public class SharedPreferences { Map<String,Object> m; SharedPreferences(Map<String,Object> m){this.m=m;}
 Object g(String k,Object d){return m.containsKey(k)?m.get(k):d;} public int getInt(String k,int d){return (Integer)g(k,d);} public boolean getBoolean(String k,boolean d){return (Boolean)g(k,d);} public String getString(String k,String d){return (String)g(k,d);}
 public SharedPreferences edit(){return this;} public SharedPreferences putInt(String k,int v){m.put(k,v);return this;} public SharedPreferences putBoolean(String k,boolean v){m.put(k,v);return this;} public SharedPreferences putString(String k,String v){m.put(k,v);return this;} public boolean commit(){return true;} }
