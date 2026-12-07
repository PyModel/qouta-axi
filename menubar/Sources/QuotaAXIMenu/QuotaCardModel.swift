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
    static let staleProgressColor = Color(nsColor: .secondaryLabelColor)

    var metrics: [Metric] {
      entries.compactMap { if case .remaining(let metric) = $0 { metric } else { nil } }
    }
    var hasUsageContent: Bool { issue != nil || !entries.isEmpty || !notes.isEmpty }

    static func lanes(for group: QuotaProviderGroup, snapshot: QuotaMenuSnapshot) -> [Self] {
      group.lanes.enumerated().map { index, provider in
        var lane = Self(providerName: group.name, subtitle: snapshot.status)
        if group.lanes.count > 1 { lane.account = "Account \(index + 1)" }
        lane.progressColor = Color(nsColor: QuotaPalette.tint(for: group.id))
        lane.stale = provider.state.isStale
        lane.issue = provider.state.issue
        let visibleWindows = provider.windows.filter {
          snapshot.display.includes(QuotaDisplayOptions.metric($0.id), for: group.id)
        }
        lane.entries = visibleWindows.map {
          entry($0, provider: provider, now: snapshot.timestamp)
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

    private static func entry(_ window: QuotaWindow, provider: QuotaProvider, now: Date) -> Entry {
      let reset =
        window.resetsAt.map { date in
          let format = Date.FormatStyle.dateTime.month(.abbreviated).day().hour().minute()
          let sameYear = Calendar.current.isDate(now, equalTo: date, toGranularity: .year)
          return
            "\(date <= now ? "Reset" : "Resets") \(date.formatted(sameYear ? format : format.year()))"
        } ?? window.resetText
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

enum QuotaPalette {
  // Default descriptor accents from the reference, keyed by quota-axi IDs.
  static func tint(for id: String) -> NSColor {
    let rgb: Int? =
      switch id {
      case "claude": 0xCC7C5E
      case "codex": 0x49A3B0
      case "agy": 0x60BA7E
      case "cursor": 0xF54E00
      case "copilot": 0xA855F7
      case "minimax", "kimi": 0xFE603C
      case "alibaba": 0xFF6A00
      case "mimo": 0xFF6900
      case "openrouter": 0x6467F2
      case "opencode-go": 0x3B82F6
      case "grok": 0x10A37F
      case "zai": 0xE85A6A
      case "deepseek": 0x4D6BFE
      case "commandcode": 0x8C4EDD
      case "devin": 0x317CFF
      case "muse": 0x0668E1
      case "elevenlabs": 0xEBEBE6
      default: nil
      }
    guard let rgb else { return .controlAccentColor }
    return NSColor(
      srgbRed: CGFloat(rgb >> 16) / 255, green: CGFloat(rgb >> 8 & 255) / 255,
      blue: CGFloat(rgb & 255) / 255, alpha: 1)
  }
}
