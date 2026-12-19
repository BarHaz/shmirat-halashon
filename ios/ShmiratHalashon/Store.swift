import Foundation
import UserNotifications

/// The reader's settings and place in the book, kept only on the phone.
final class Store {
    static let shared = Store()

    private let u = UserDefaults.standard
    let days = Days()
    /// The halachot, read from the same data.js that the page uses.
    let items: [[String: Any]]

    private init() {
        u.register(defaults: ["hour": 7, "minute": 30, "skip": true])
        var list: [[String: Any]] = []
        if let url = Bundle.main.url(forResource: "data", withExtension: "js", subdirectory: "assets"),
           let s = try? String(contentsOf: url, encoding: .utf8),
           let eq = s.firstIndex(of: "="),
           let data = String(s[s.index(after: eq)...]).data(using: .utf8),
           let json = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] {
            list = json
        }
        items = list
    }

    var count: Int { items.count }

    var started: Bool { get { u.bool(forKey: "started") } set { u.set(newValue, forKey: "started") } }
    var index: Int { get { u.integer(forKey: "index") } set { u.set(newValue, forKey: "index") } }
    var last: String { get { u.string(forKey: "last") ?? "" } set { u.set(newValue, forKey: "last") } }
    var start: String { get { u.string(forKey: "start") ?? "" } set { u.set(newValue, forKey: "start") } }
    var hour: Int { get { u.integer(forKey: "hour") } set { u.set(newValue, forKey: "hour") } }
    var minute: Int { get { u.integer(forKey: "minute") } set { u.set(newValue, forKey: "minute") } }
    var skip: Bool { get { u.bool(forKey: "skip") } set { u.set(newValue, forKey: "skip") } }
    var saved: String { get { u.string(forKey: "saved") ?? "" } set { u.set(newValue, forKey: "saved") } }

    var plan: Plan {
        Plan(index: index, last: last, hour: hour, minute: minute, skip: skip, count: count, days: days)
    }

    func keep(_ p: Plan) {
        index = p.index
        last = p.last
    }

    /// Counts the days whose notification already came.
    func catchUp(now: Date = Date()) {
        guard started, count > 0 else { return }
        var p = plan
        p.catchUp(now: now, start: start)
        keep(p)
    }

    func begin(now: Date = Date()) {
        if !started {
            started = true
            start = days.key(now)
            last = ""
        }
        catchUp(now: now)
    }

    func continueFrom(_ i: Int, now: Date = Date()) {
        guard i >= 0 && i < count else { return }
        index = i
        last = days.key(now)
    }

    func item(_ i: Int) -> (short: String, ref: String) {
        guard i >= 0 && i < count else { return ("", "") }
        return (items[i]["short"] as? String ?? "", items[i]["ref"] as? String ?? "")
    }
}

/// Writes the coming notifications in advance. iPhone keeps at most 64 waiting, so 60 are written,
/// and each time the app is opened they are written again from the current place.
enum Notifier {
    static let title = "הלכה לפתיחת היום"
    static let ahead = 60

    static func content(_ i: Int, store: Store, isLast: Bool) -> UNMutableNotificationContent {
        let h = store.item(i)
        let c = UNMutableNotificationContent()
        c.title = title
        c.body = h.short + "\n\n" + h.ref + (isLast ? "\n\nכדי להמשיך לקבל הלכה בכל בוקר, פתחו את האפליקציה." : "")
        c.sound = .default
        c.threadIdentifier = "daily"
        return c
    }

    static func reschedule(_ store: Store, now: Date = Date()) {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        guard store.started, store.count > 0 else { return }
        let list = store.plan.upcoming(now: now, limit: ahead)
        for (n, e) in list.enumerated() {
            let when = store.days.cal.dateComponents([.year, .month, .day, .hour, .minute], from: e.when)
            let trigger = UNCalendarNotificationTrigger(dateMatching: when, repeats: false)
            let isLast = list.count == ahead && n == list.count - 1
            center.add(UNNotificationRequest(identifier: "day-\(n)", content: content(e.index, store: store, isLast: isLast), trigger: trigger))
        }
    }

    /// The "send a test" button: today's halacha, in a few seconds.
    static func test(_ store: Store) {
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 2, repeats: false)
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "test",
            content: content(store.index, store: store, isLast: false), trigger: trigger))
    }
}
