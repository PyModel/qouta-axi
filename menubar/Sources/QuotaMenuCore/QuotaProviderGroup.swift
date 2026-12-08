import Foundation

package struct QuotaProviderGroup: Sendable {
  package let id: String
  package let lanes: [QuotaProvider]
  package var badgeWindowID: String?
  package var name: String { lanes[0].name }

  // Group the display only. Do not coalesce accounts or their quota windows.
  static func inReportOrder(_ providers: [QuotaProvider]) -> [Self] {
    let lanes = Dictionary(grouping: providers, by: \.provider)
    var seen = Set<String>()
    return providers.compactMap { provider in
      guard seen.insert(provider.provider).inserted, let group = lanes[provider.provider] else {
        return nil
      }
      return Self(id: provider.provider, lanes: group)
    }
  }

  package func reading(at now: Date) -> QuotaReading? {
    guard lanes.count == 1 else { return nil }
    if let badgeWindowID { return lanes[0].windowReading(id: badgeWindowID, at: now) }
    return lanes[0].reading(at: now)
  }

  package func badgeText(at now: Date) -> String {
    lanes.count > 1 ? "×\(lanes.count)" : reading(at: now)?.compact ?? "—"
  }

  package func summary(at now: Date) -> String {
    if lanes.count > 1 { return "\(lanes.count) accounts" }
    return reading(at: now)?.description ?? lanes[0].state.issue
      ?? (badgeWindowID == nil ? "See quota windows" : "Selected quota window unavailable")
  }
}
