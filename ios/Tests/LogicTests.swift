import XCTest

final class LogicTests: XCTestCase {
    let days = Days(timeZone: TimeZone(identifier: "Asia/Jerusalem")!)

    func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 12, _ mi: Int = 0) -> Date {
        days.cal.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: mi))!
    }

    func plan(index: Int = 0, last: String = "", hour: Int = 7, minute: Int = 30, skip: Bool = true) -> Plan {
        Plan(index: index, last: last, hour: hour, minute: minute, skip: skip, count: 177, days: days)
    }

    /// Yom Tov in Israel, checked against Apple's own Hebrew calendar for 2024 to 2100.
    func testYomTovMatchesHebrewCalendar() {
        var heb = Calendar(identifier: .hebrew)
        heb.timeZone = days.cal.timeZone
        var d = date(2024, 1, 1)
        let end = date(2100, 1, 1)
        var found = 0
        while d < end {
            let c = heb.dateComponents([.month, .day], from: d)
            let nisan = 8, sivan = 10   // Apple numbers the months from Tishri, with month 6 only in a leap year
            let expected = (c.month == 1 && [1, 2, 10, 15, 22].contains(c.day!))
                || (c.month == nisan && (c.day == 15 || c.day == 21))
                || (c.month == sivan && c.day == 6)
            XCTAssertEqual(days.isYomTov(d), expected, "\(days.key(d))")
            if expected { found += 1 }
            d = days.addDays(d, 1)
        }
        XCTAssertEqual(found, 76 * 8)
    }

    func testShabbatAndEve() {
        // Friday 18 Dec 2026: allowed at 7:30, skipped at 16:00. Saturday skipped.
        XCTAssertFalse(days.isSkipped(date(2026, 12, 18, 7, 30), hour: 7, skip: true))
        XCTAssertTrue(days.isSkipped(date(2026, 12, 18, 16, 0), hour: 16, skip: true))
        XCTAssertTrue(days.isSkipped(date(2026, 12, 19, 7, 30), hour: 7, skip: true))
        XCTAssertFalse(days.isSkipped(date(2026, 12, 19, 7, 30), hour: 7, skip: false))
    }

    func testFirstNotificationShowsCurrentThenOnePerDay() {
        // Started Wednesday 16 Dec 2026 at 6:00, before the 7:30 time.
        let now = date(2026, 12, 16, 6, 0)
        var p = plan()
        p.catchUp(now: now, start: days.key(now))
        let u = p.upcoming(now: now, limit: 5)
        XCTAssertEqual(u.map { days.key($0.when) }, ["2026-12-16", "2026-12-17", "2026-12-18", "2026-12-20", "2026-12-21"])
        XCTAssertEqual(u.map { $0.index }, [0, 1, 2, 3, 4])
    }

    func testStartedAfterTheTimeCountsToday() {
        // Like Android: starting at 10:00 makes today's halacha the first, tomorrow the second.
        let now = date(2026, 12, 16, 10, 0)
        var p = plan()
        p.catchUp(now: now, start: days.key(now))
        XCTAssertEqual(p.last, "2026-12-16")
        XCTAssertEqual(p.upcoming(now: now, limit: 2).map { $0.index }, [1, 2])
    }

    func testDaysWhileClosedAreCounted() {
        // Last counted Sunday 13 Dec; opened again Thursday 17 Dec at 9:00: Mon, Tue, Wed, Thu passed.
        var p = plan(index: 10, last: "2026-12-13")
        p.catchUp(now: date(2026, 12, 17, 9, 0), start: "2026-12-1")
        XCTAssertEqual(p.index, 14)
        XCTAssertEqual(p.last, "2026-12-17")
        // Opening again the same day changes nothing.
        p.catchUp(now: date(2026, 12, 17, 20, 0), start: "2026-12-1")
        XCTAssertEqual(p.index, 14)
    }

    func testContinueFromKeepsTheChosenHalachaToday() {
        // Chosen at 6:00: today's 7:30 notification shows it, tomorrow the next one.
        let now = date(2026, 12, 16, 6, 0)
        let p = plan(index: 40, last: days.key(now))
        XCTAssertEqual(p.upcoming(now: now, limit: 2).map { $0.index }, [40, 41])
    }

    func testWrapsAtTheEnd() {
        var p = plan(index: 176, last: "2026-12-15")
        p.catchUp(now: date(2026, 12, 16, 8, 0), start: "")
        XCTAssertEqual(p.index, 0)
    }

    func testFinishDate() {
        // Two halachot left (175 and 176), from Thursday 17 Dec after the time: Fri 18 and Sun 20.
        let p = plan(index: 174, last: "2026-12-17")
        XCTAssertEqual(days.key(p.finish(now: date(2026, 12, 17, 9, 0))), "2026-12-20")
    }

    func testSixtyAheadSkipHolyDays() {
        let now = date(2026, 12, 16, 6, 0)
        let u = plan().upcoming(now: now, limit: 60)
        XCTAssertEqual(u.count, 60)
        XCTAssertTrue(u.allSatisfy { !days.isSkipped($0.when, hour: 7, skip: true) })
        XCTAssertEqual(u.last?.index, 59)
    }

    func testSaved() {
        XCTAssertEqual(Saved.toggle("", 3), "3")
        XCTAssertEqual(Saved.toggle("3,17", 3), "17")
        XCTAssertEqual(Saved.toggle("17", 3), "17,3")
    }
}
