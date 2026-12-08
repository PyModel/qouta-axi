import QuotaMenuCore
import SwiftUI

// Values for the vendored card views. A Metric is created only for a trusted remaining
// percentage; other windows keep their position and use a text row with no bar.
extension UsageMenuCardView {
  struct Model {
    enum Entry {
      case remaining(Metric)
      case text(title: String, detail: String, reset: String?)
    }

    let providerName: String
    var account = ""
    let subtitle: String
    var issue: String?
    var entries: [Entry] = []
    var notes: [String] = []
    var progressColor = Color.accentColor
    var stale = false
    var showUsageBars = true
    static let staleProgressColor = Color(nsColor: .secondaryLabelColor)

    var visibleProgressColor: Color { stale ? Self.staleProgressColor : progressColor }

    var metrics: [Metric] {
      entries.compactMap { if case .remaining(let metric) = $0 { metric } else { nil } }
    }
    var hasUsageContent: Bool { issue != nil || !entries.isEmpty || !notes.isEmpty }

    static func lanes(for group: QuotaProviderGroup, snapshot: QuotaMenuSnapshot) -> [Self] {
      group.lanes.enumerated().map { index, provider in
        var lane = Self(providerName: group.name, subtitle: snapshot.status)
        if group.lanes.count > 1 { lane.account = "Account \(index + 1)" }
        lane.progressColor = snapshot.display.barColor(for: group.id)
        lane.stale = provider.state.isStale
        lane.showUsageBars = snapshot.display.showUsageBars
        lane.issue = provider.state.issue
        let visibleWindows = provider.windows.filter {
          snapshot.display.includes(QuotaDisplayOptions.metric($0.id), for: group.id)
        }
        lane.entries = visibleWindows.map {
          entry($0, provider: provider, now: snapshot.timestamp, showReset: snapshot.display.showResetTimes)
        }
        if snapshot.display.includes(QuotaDisplayOptions.credits, for: group.id),
          provider.state.canShowReading, let credits = provider.credits
        {
          if credits.unlimited == true { lane.notes.append("Credits: unlimited") }
          if let balances = credits.balances, !balances.isEmpty {
            lane.notes += balances.map { "Balance: \(number($0.remaining)) \($0.unit)" }
          } else if let remaining = credits.remaining {
            lane.notes.append("Balance: \(number(remaining)) \(credits.unit ?? "credits")")
          }
        }
        if !lane.hasUsageContent {
          let hidden =
            !provider.windows.isEmpty
            || (provider.credits != nil
              && !snapshot.display.includes(QuotaDisplayOptions.credits, for: group.id))
          lane.notes = [hidden ? "Usage items hidden in Settings" : "No quota windows reported"]
        }
        return lane
      }
    }

    private static func entry(_ window: QuotaWindow, provider: QuotaProvider, now: Date, showReset: Bool) -> Entry {
      let reset = showReset ? (window.resetsAt.map { date in
          let format = Date.FormatStyle.dateTime.month(.abbreviated).day().hour().minute()
          let sameYear = Calendar.current.isDate(now, equalTo: date, toGranularity: .year)
          return
            "\(date <= now ? "Reset" : "Resets") \(date.formatted(sameYear ? format : format.year()))"
        } ?? window.resetText) : nil
      if let percent = provider.remainingPercent(in: window, at: now) {
        return .remaining(
          .init(
            id: window.id, title: window.label, percent: percent, percentStyle: .left,
            resetText: reset, detailText: nil, detailLeftText: nil, detailRightText: nil,
            pacePercent: nil, paceOnTop: true))
      }
      let text: String
      if window.hasReset(at: now) {
        text = "Reset passed; refresh to read"
      } else if !provider.trust(window, at: now) {
        text = "Unavailable"
      } else if let share = window.shareOf {
        text = "\(quotaPercent(window.percentUsed) ?? "Unreported") used share of \(share)"
      } else if let left = window.remainingCredits {
        text = "\(number(left)) \(window.creditUnit ?? "credits") left"
      } else if let used = quotaPercent(window.percentUsed) {
        text = "\(used) used"
      } else {
        text = "Not reported"
      }
      return .text(title: window.label, detail: text, reset: reset)
    }

    private static func number(_ value: Double) -> String {
      value.formatted(.number.precision(.significantDigits(1...15)))
    }
  }
}
