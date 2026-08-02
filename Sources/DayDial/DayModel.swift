import Foundation
import AppKit
import Combine

enum DayMode: String, CaseIterable, Identifiable {
    case waking
    case work
    case daylight
    case full

    var id: String { rawValue }

    var label: String {
        switch self {
        case .waking: return "Waking"
        case .work: return "Work"
        case .daylight: return "Daylight"
        case .full: return "24h"
        }
    }

    var noun: String {
        switch self {
        case .waking: return "waking day"
        case .work: return "workday"
        case .daylight: return "daylight"
        case .full: return "day"
        }
    }
}

enum GlyphMode: String, CaseIterable, Identifiable {
    case ring
    case time
    case percent

    var id: String { rawValue }

    var label: String {
        switch self {
        case .ring: return "Ring"
        case .time: return "Time"
        case .percent: return "%"
        }
    }
}

/// 1 Hz clock the UI observes.
final class Ticker: ObservableObject {
    static let shared = Ticker()

    @Published private(set) var now = Date()

    private var timer: Timer?

    private init() {
        startTimer()
        let center = NSWorkspace.shared.notificationCenter
        center.addObserver(self, selector: #selector(displaysDidSleep),
                           name: NSWorkspace.screensDidSleepNotification, object: nil)
        center.addObserver(self, selector: #selector(displaysDidWake),
                           name: NSWorkspace.screensDidWakeNotification, object: nil)
    }

    deinit {
        timer?.invalidate()
        NSWorkspace.shared.notificationCenter.removeObserver(self)
    }

    private func startTimer() {
        guard timer == nil else { return }
        let timer = Timer(timeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.now = Date()
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    // Displays off means nobody can see the dial: stop the clock entirely,
    // then restart it fresh on wake (the dial derives from absolute time,
    // so there's nothing to rebase).
    @objc private func displaysDidSleep() {
        timer?.invalidate()
        timer = nil
    }

    @objc private func displaysDidWake() {
        now = Date()
        startTimer()
    }
}

struct DayBounds {
    let start: Date
    let end: Date
    let isDaylightFallback: Bool
}

enum DayMath {

    static func minutesDate(_ minutes: Int, on day: Date, calendar: Calendar = .current) -> Date {
        calendar.startOfDay(for: day).addingTimeInterval(TimeInterval(minutes * 60))
    }

    static func bounds(
        mode: DayMode,
        now: Date,
        wakingStart: Int,
        wakingEnd: Int,
        workStart: Int,
        workEnd: Int,
        latitude: Double,
        longitude: Double
    ) -> DayBounds {
        switch mode {
        case .waking:
            return DayBounds(
                start: minutesDate(min(wakingStart, wakingEnd - 30), on: now),
                end: minutesDate(max(wakingEnd, wakingStart + 30), on: now),
                isDaylightFallback: false
            )
        case .work:
            return DayBounds(
                start: minutesDate(min(workStart, workEnd - 30), on: now),
                end: minutesDate(max(workEnd, workStart + 30), on: now),
                isDaylightFallback: false
            )
        case .daylight:
            if let sun = sunTimes(latitude: latitude, longitude: longitude, on: now) {
                return DayBounds(start: sun.sunrise, end: sun.sunset, isDaylightFallback: false)
            }
            return DayBounds(
                start: minutesDate(6 * 60, on: now),
                end: minutesDate(18 * 60, on: now),
                isDaylightFallback: true
            )
        case .full:
            let start = Calendar.current.startOfDay(for: now)
            return DayBounds(start: start, end: start.addingTimeInterval(24 * 3600), isDaylightFallback: false)
        }
    }

    /// Fraction of the span still ahead, clamped 0…1 (1 before the start).
    static func fractionRemaining(now: Date, bounds: DayBounds) -> Double {
        let total = bounds.end.timeIntervalSince(bounds.start)
        guard total > 0 else { return 0 }
        return min(1, max(0, bounds.end.timeIntervalSince(now) / total))
    }

    /// Seconds remaining inside the span (0 after the end, capped at the full span).
    static func secondsRemaining(now: Date, bounds: DayBounds) -> TimeInterval {
        min(max(0, bounds.end.timeIntervalSince(now)), bounds.end.timeIntervalSince(bounds.start))
    }

    // MARK: - Fun stats

    static func yearFraction(now: Date, calendar: Calendar = .current) -> Double {
        guard let start = calendar.date(from: calendar.dateComponents([.year], from: now)),
              let end = calendar.date(byAdding: .year, value: 1, to: start) else { return 0 }
        return min(1, max(0, now.timeIntervalSince(start) / end.timeIntervalSince(start)))
    }

    static func weekFraction(now: Date, calendar: Calendar = .current) -> Double {
        guard let interval = calendar.dateInterval(of: .weekOfYear, for: now) else { return 0 }
        return min(1, max(0, now.timeIntervalSince(interval.start) / interval.duration))
    }

    static func dayOfYear(now: Date, calendar: Calendar = .current) -> (day: Int, total: Int) {
        let day = calendar.ordinality(of: .day, in: .year, for: now) ?? 1
        let total = calendar.range(of: .day, in: .year, for: now)?.count ?? 365
        return (day, total)
    }

    // MARK: - Sunrise / sunset (NOAA-style approximation)

    /// Returns nil during polar day/night, when there is no rise or set.
    static func sunTimes(latitude: Double, longitude: Double, on date: Date) -> (sunrise: Date, sunset: Date)? {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC") ?? .current
        let dayOfYear = Double(utc.ordinality(of: .day, in: .year, for: date) ?? 180)
        let rad = Double.pi / 180

        let gamma = 2 * Double.pi / 365 * (dayOfYear - 1 + 0.5)
        let declination = 0.006918
            - 0.399912 * cos(gamma) + 0.070257 * sin(gamma)
            - 0.006758 * cos(2 * gamma) + 0.000907 * sin(2 * gamma)
            - 0.002697 * cos(3 * gamma) + 0.00148 * sin(3 * gamma)
        let equationOfTime = 229.18 * (0.000075
            + 0.001868 * cos(gamma) - 0.032077 * sin(gamma)
            - 0.014615 * cos(2 * gamma) - 0.040849 * sin(2 * gamma))

        let zenith = 90.833 * rad
        let latRad = latitude * rad
        let cosHourAngle = (cos(zenith) - sin(latRad) * sin(declination)) / (cos(latRad) * cos(declination))
        guard cosHourAngle >= -1, cosHourAngle <= 1 else { return nil }
        let hourAngle = acos(cosHourAngle) / rad

        let sunriseMinutesUTC = 720 - 4 * (longitude + hourAngle) - equationOfTime
        let sunsetMinutesUTC = 720 - 4 * (longitude - hourAngle) - equationOfTime

        let utcMidnight = utc.startOfDay(for: date)
        return (
            sunrise: utcMidnight.addingTimeInterval(sunriseMinutesUTC * 60),
            sunset: utcMidnight.addingTimeInterval(sunsetMinutesUTC * 60)
        )
    }

    // MARK: - Formatting

    static func timeLeftString(_ seconds: TimeInterval) -> String {
        let minutes = Int(seconds) / 60
        let hours = minutes / 60
        let mins = minutes % 60
        if hours > 0 { return "\(hours)h \(String(format: "%02d", mins))m" }
        return "\(mins)m"
    }

    static func compactTimeLeft(_ seconds: TimeInterval) -> String {
        let minutes = Int(seconds) / 60
        let hours = minutes / 60
        let mins = minutes % 60
        if hours > 0 { return String(format: "%d:%02d", hours, mins) }
        return "\(mins)m"
    }

    static func clockString(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        formatter.dateStyle = .none
        return formatter.string(from: date)
    }

    static func minutesLabel(_ minutes: Int) -> String {
        clockString(minutesDate(minutes, on: Date()))
    }
}
