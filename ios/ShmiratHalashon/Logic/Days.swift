import Foundation

/// Pure date logic, the same rules as the Android app (Days.java):
/// which days are skipped, and when the next notification is due.
struct Days {
    /// From this hour on, the eve of Shabbat or Yom Tov is treated as already holy.
    static let eveCutoffHour = 15

    let cal: Calendar

    init(timeZone: TimeZone = .current) {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = timeZone
        cal = c
    }

    /// Day count in which 1 January 1970 = 719163.
    static func dayNumber(_ y: Int, _ m: Int, _ d: Int) -> Int {
        let p = y - 1
        var n = 365 * p + p / 4 - p / 100 + p / 400 + (367 * m - 362) / 12 + d
        if m > 2 { n -= (y % 4 == 0 && (y % 100 != 0 || y % 400 == 0)) ? 1 : 2 }
        return n
    }

    private static func elapsed(_ year: Int) -> Int {
        let months = (235 * year - 234) / 19
        let parts = 12084 + 13753 * months
        let day = 29 * months + parts / 25920
        return (3 * (day + 1)) % 7 < 3 ? day + 1 : day
    }

    /// Day number of 1 Tishrei of the given Hebrew year.
    static func roshHashana(_ year: Int) -> Int {
        let a = elapsed(year - 1), b = elapsed(year), c = elapsed(year + 1)
        let fix = c - b == 356 ? 2 : (b - a == 382 ? 1 : 0)
        return -1373427 + b + fix
    }

    func ymd(_ date: Date) -> (Int, Int, Int) {
        let c = cal.dateComponents([.year, .month, .day], from: date)
        return (c.year ?? 1970, c.month ?? 1, c.day ?? 1)
    }

    func dayNumber(_ date: Date) -> Int {
        let (y, m, d) = ymd(date)
        return Days.dayNumber(y, m, d)
    }

    /// Yom Tov as observed in Israel.
    func isYomTov(_ date: Date) -> Bool {
        let (y, m, d) = ymd(date)
        let n = Days.dayNumber(y, m, d)
        var year = y + 3761
        if n < Days.roshHashana(year) { year -= 1 }
        let t = n - Days.roshHashana(year)
        if t == 0 || t == 1 || t == 9 || t == 14 || t == 21 { return true }
        let left = Days.roshHashana(year + 1) - n   // counted back from the next Rosh Hashana
        return left == 163 || left == 157 || left == 113   // 15 Nisan, 21 Nisan, 6 Sivan
    }

    func isHoly(_ date: Date) -> Bool {
        cal.component(.weekday, from: date) == 7 || isYomTov(date)   // 7 = Saturday
    }

    /// True if a notification must not be shown on this date at the given hour.
    func isSkipped(_ date: Date, hour: Int, skip: Bool) -> Bool {
        guard skip else { return false }
        if isHoly(date) { return true }
        return hour >= Days.eveCutoffHour && isHoly(addDays(date, 1))
    }

    func addDays(_ date: Date, _ n: Int) -> Date {
        cal.date(byAdding: .day, value: n, to: date) ?? date.addingTimeInterval(TimeInterval(n * 86400))
    }

    func startOfDay(_ date: Date) -> Date { cal.startOfDay(for: date) }

    func at(_ day: Date, hour: Int, minute: Int) -> Date {
        cal.date(bySettingHour: hour, minute: minute, second: 0, of: day)
            ?? startOfDay(day).addingTimeInterval(TimeInterval(hour * 3600 + minute * 60))
    }

    /// The next allowed time strictly after now.
    func next(after now: Date, hour: Int, minute: Int, skip: Bool) -> Date {
        var c = at(now, hour: hour, minute: minute)
        var n = 0
        while !(c > now) || isSkipped(c, hour: hour, skip: skip) {
            c = at(addDays(c, 1), hour: hour, minute: minute)
            n += 1
            if n > 400 { break }   // never happens: at most a few holy days in a row
        }
        return c
    }

    func key(_ date: Date) -> String {
        let (y, m, d) = ymd(date)
        return "\(y)-\(m)-\(d)"
    }

    /// The start of the day written by key(), or nil.
    func day(fromKey k: String) -> Date? {
        let p = k.split(separator: "-").compactMap { Int($0) }
        guard p.count == 3, let d = cal.date(from: DateComponents(year: p[0], month: p[1], day: p[2], hour: 12)) else { return nil }
        return startOfDay(d)
    }
}
