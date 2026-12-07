import Foundation

enum MenuUpdatedTime {
    public static func updatedString(from date: Date, now: Date = .init()) -> String {
        let delta = now.timeIntervalSince(date)
        guard let elapsedSeconds = Int(exactly: delta.rounded(.towardZero)) else {
            return self.localized("Updated absolute %@", self.localized("Unknown"))
        }
        if elapsedSeconds > -60, elapsedSeconds < 60 {
            return self.localized("Updated just now")
        }
        if let hours = Calendar.current.dateComponents([.hour], from: date, to: now).hour, hours < 24 {
            #if os(macOS)
            let rel = RelativeDateTimeFormatter()
            rel.locale = self.currentLocale()
            rel.unitsStyle = .abbreviated
            return self.localized("Updated relative %@", rel.localizedString(for: date, relativeTo: now))
            #else
            let seconds = max(0, elapsedSeconds)
            if seconds < 3600 {
                let minutes = max(1, seconds / 60)
                return self.localized("Updated %@m ago", String(minutes))
            }
            let wholeHours = max(1, seconds / 3600)
            return self.localized("Updated %@h ago", String(wholeHours))
            #endif
        } else {
            return self.localized(
                "Updated absolute %@",
                date.formatted(.dateTime.hour().minute().locale(self.currentLocale())))
        }
    }

    // Bind the upstream formatter's localization lookups to the companion's English UI.
    private static func currentLocale() -> Locale { .autoupdatingCurrent }

    private static func localized(_ key: String, _ value: String? = nil) -> String {
        guard let value else { return key }
        return "Updated " + value
    }
}
