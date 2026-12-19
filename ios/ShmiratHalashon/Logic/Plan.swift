import Foundation

/// Which halacha each day shows. The same rules as the Android app:
/// one halacha per notification day, in order, and the first notification after starting
/// shows the halacha the reader is on.
///
/// The difference on iPhone: the app does not run when a notification arrives,
/// so all the coming notifications are written in advance, and the days that passed
/// are counted when the app is opened again.
struct Plan {
    var index: Int
    /// Key of the last day that was counted, "" before the first notification.
    var last: String
    var hour: Int
    var minute: Int
    var skip: Bool
    let count: Int
    let days: Days

    func allowed(_ day: Date) -> Bool {
        !days.isSkipped(days.at(day, hour: hour, minute: minute), hour: hour, skip: skip)
    }

    /// A notification day. The first one keeps the current halacha; each later day moves one on.
    mutating func fire(on day: Date) {
        let k = days.key(day)
        if last.isEmpty || last == k { last = k; return }
        index = (index + 1) % max(count, 1)
        last = k
    }

    /// Counts the notifications that came while the app was closed.
    /// `start` is the key of the day the reader started (used only before the first notification).
    mutating func catchUp(now: Date, start: String) {
        let today = days.startOfDay(now)
        var d: Date
        if !last.isEmpty, let l = days.day(fromKey: last) { d = days.addDays(l, 1) }
        else if let s = days.day(fromKey: start) { d = s }
        else { d = today }
        if days.dayNumber(today) - days.dayNumber(d) > 4000 { d = days.addDays(today, -4000) }
        while days.dayNumber(d) <= days.dayNumber(today) {
            if allowed(d) && days.at(d, hour: hour, minute: minute) <= now { fire(on: d) }
            d = days.addDays(d, 1)
        }
    }

    /// The coming notifications: when, and which halacha.
    func upcoming(now: Date, limit: Int) -> [(when: Date, index: Int)] {
        var p = self
        var out: [(when: Date, index: Int)] = []
        var d = days.startOfDay(now)
        var looked = 0
        while out.count < limit && looked < limit * 3 + 30 {
            let t = days.at(d, hour: hour, minute: minute)
            if t > now && allowed(d) {
                p.fire(on: d)
                out.append((t, p.index))
            }
            d = days.addDays(d, 1)
            looked += 1
        }
        return out
    }

    /// When the last section will be shown, at one section per allowed day.
    func finish(now: Date) -> Date {
        var left = count - 1 - index + (last.isEmpty ? 1 : 0)
        var d = now
        while left > 0 {
            d = days.next(after: d, hour: hour, minute: minute, skip: skip)
            left -= 1
        }
        return d
    }
}

/// Saved sections, as "3,17".
enum Saved {
    static func toggle(_ saved: String, _ i: Int) -> String {
        var out: [String] = []
        var had = false
        for s in saved.split(separator: ",").map(String.init) where !s.isEmpty {
            if s == String(i) { had = true; continue }
            out.append(s)
        }
        if !had { out.append(String(i)) }
        return out.joined(separator: ",")
    }
}
