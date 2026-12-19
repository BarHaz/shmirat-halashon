package il.shmirat.halashon;

import java.util.Calendar;

/** Pure date logic (no Android): which days are skipped, and when the next notification is due. */
final class Days {
    /** From this hour on, the eve of Shabbat or Yom Tov is treated as already holy. */
    static final int EVE_CUTOFF_HOUR = 15;

    private Days() {}

    /** Day count in which 1 January 1970 = 719163. */
    static long dayNumber(Calendar c) {
        long y = c.get(Calendar.YEAR), m = c.get(Calendar.MONTH) + 1, d = c.get(Calendar.DAY_OF_MONTH);
        long p = y - 1;
        long n = 365 * p + p / 4 - p / 100 + p / 400 + (367 * m - 362) / 12 + d;
        if (m > 2) n -= (y % 4 == 0 && (y % 100 != 0 || y % 400 == 0)) ? 1 : 2;
        return n;
    }

    private static long elapsed(long year) {
        long months = (235 * year - 234) / 19;
        long parts = 12084 + 13753 * months;
        long day = 29 * months + parts / 25920;
        return (3 * (day + 1)) % 7 < 3 ? day + 1 : day;
    }

    /** Day number of 1 Tishrei of the given Hebrew year. */
    static long roshHashana(long year) {
        long a = elapsed(year - 1), b = elapsed(year), c = elapsed(year + 1);
        long fix = c - b == 356 ? 2 : (b - a == 382 ? 1 : 0);
        return -1373427 + b + fix;
    }

    /** Yom Tov as observed in Israel. */
    static boolean isYomTov(Calendar c) {
        long n = dayNumber(c);
        long year = c.get(Calendar.YEAR) + 3761;
        if (n < roshHashana(year)) year--;
        long t = n - roshHashana(year);
        if (t == 0 || t == 1 || t == 9 || t == 14 || t == 21) return true;
        long left = roshHashana(year + 1) - n;   // counted back from next Rosh Hashana
        return left == 163 || left == 157 || left == 113;   // 15 Nisan, 21 Nisan, 6 Sivan
    }

    static boolean isHoly(Calendar c) {
        return c.get(Calendar.DAY_OF_WEEK) == Calendar.SATURDAY || isYomTov(c);
    }

    /** True if a notification must not be shown on c's date at the given hour. */
    static boolean isSkipped(Calendar c, int hour, boolean skipHoly) {
        if (!skipHoly) return false;
        if (isHoly(c)) return true;
        Calendar t = (Calendar) c.clone();
        t.add(Calendar.DAY_OF_MONTH, 1);
        return hour >= EVE_CUTOFF_HOUR && isHoly(t);
    }

    static Calendar at(Calendar day, int hour, int minute) {
        Calendar c = (Calendar) day.clone();
        c.set(Calendar.HOUR_OF_DAY, hour);
        c.set(Calendar.MINUTE, minute);
        c.set(Calendar.SECOND, 0);
        c.set(Calendar.MILLISECOND, 0);
        return c;
    }

    /** The next allowed time strictly after now. */
    static Calendar next(Calendar now, int hour, int minute, boolean skipHoly) {
        Calendar c = at(now, hour, minute);
        while (!c.after(now) || isSkipped(c, hour, skipHoly)) {
            c.add(Calendar.DAY_OF_MONTH, 1);
            c = at(c, hour, minute);
        }
        return c;
    }

    static String key(Calendar c) {
        return c.get(Calendar.YEAR) + "-" + (c.get(Calendar.MONTH) + 1) + "-" + c.get(Calendar.DAY_OF_MONTH);
    }
}
