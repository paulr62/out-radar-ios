import Foundation

enum WeekendDay: String, Codable, CaseIterable, Identifiable {
    case saturday, sunday
    var id: String { rawValue }
    var title: String { self == .saturday ? "Saturday" : "Sunday" }
}

/// The weekend the app is planning for. All dates are in Northern Ireland time.
struct Weekend: Equatable {
    let saturday: Date
    let days: [WeekendDay]

    static var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/London")!
        c.locale = Locale(identifier: "en_GB")
        return c
    }

    /// Too late to set off once it's past this hour.
    static let lastStartHour = 12

    static func upcoming(from now: Date) -> Weekend {
        let c = calendar
        let today = c.startOfDay(for: now)
        let weekday = c.component(.weekday, from: today) // 1 Sunday ... 7 Saturday
        let late = c.component(.hour, from: now) >= lastStartHour
        switch weekday {
        case 7:
            return Weekend(saturday: today, days: late ? [.sunday] : [.saturday, .sunday])
        case 1 where !late:
            return Weekend(saturday: c.date(byAdding: .day, value: -1, to: today)!, days: [.sunday])
        case 1:
            return Weekend(saturday: c.date(byAdding: .day, value: 6, to: today)!, days: [.saturday, .sunday])
        default:
            return Weekend(saturday: c.date(byAdding: .day, value: 7 - weekday, to: today)!, days: [.saturday, .sunday])
        }
    }

    func date(of day: WeekendDay) -> Date {
        day == .saturday ? saturday : Self.calendar.date(byAdding: .day, value: 1, to: saturday)!
    }

    /// Stable name for this weekend, for example "2027-01-02".
    var key: String { Self.key(for: saturday) }

    static func key(for date: Date) -> String {
        let p = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", p.year!, p.month!, p.day!)
    }

    /// The next Thursday at 6pm after `now`.
    static func nextThursday(after now: Date) -> Date {
        calendar.nextDate(after: now, matching: DateComponents(hour: 18, minute: 0, weekday: 5), matchingPolicy: .nextTime)!
    }
}
