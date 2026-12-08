import Foundation
import Observation
import QuotaMenuCore

struct ProviderUsageItemDescriptor: Identifiable {
  let id: String
  let title: String
  var requiresOptionalUsage = false
}

struct QuotaDisplayOptions: Equatable {
  var hiddenProviders: Set<String> = []
  var hiddenItems: [String: Set<String>] = [:]
  var badgeWindows: [String: String] = [:]
  var showCredits = true
  var showPercent = true
  var showUsageBars = true
  var showResetTimes = true
  // Packed sRGB, no alpha. Missing means use the provider's default tint.
  var barColors: [String: Int] = [:]

  static func metric(_ id: String) -> String { "window:" + id }
  static let credits = "section:credits"

  func groups(for reported: [QuotaProviderGroup]) -> [QuotaProviderGroup] {
    reported.compactMap { group in
      guard !hiddenProviders.contains(group.id) else { return nil }
      var display = group
      display.badgeWindowID = badgeWindows[group.id]
      return display
    }
  }

  func includes(_ item: String, for provider: String) -> Bool {
    (item != Self.credits || showCredits) && hiddenItems[provider]?.contains(item) != true
  }
}

@MainActor @Observable
final class QuotaDisplaySettings {
  private static let key = "quotaDisplayOptions.v1"
  private let defaults: UserDefaults?
  @ObservationIgnored var onChange: (() -> Void)?
  var options: QuotaDisplayOptions {
    didSet {
      guard options != oldValue else { return }
      defaults?.set(
        [
          "hiddenProviders": options.hiddenProviders.sorted(),
          "hiddenItems": options.hiddenItems.mapValues { $0.sorted() },
          "badgeWindows": options.badgeWindows,
          "showCredits": options.showCredits, "showPercent": options.showPercent,
          "showUsageBars": options.showUsageBars, "showResetTimes": options.showResetTimes,
          "barColors": options.barColors,
        ] as [String: Any], forKey: Self.key)
      onChange?()
    }
  }

  init(defaults: UserDefaults?) {
    self.defaults = defaults
    let saved = defaults?.dictionary(forKey: Self.key) ?? [:]
    options = .init(
      hiddenProviders: Set(saved["hiddenProviders"] as? [String] ?? []),
      hiddenItems: (saved["hiddenItems"] as? [String: [String]] ?? [:]).mapValues { Set($0) },
      badgeWindows: saved["badgeWindows"] as? [String: String] ?? [:],
      showCredits: saved["showCredits"] as? Bool ?? true,
      showPercent: saved["showPercent"] as? Bool ?? true,
      showUsageBars: saved["showUsageBars"] as? Bool ?? true,
      showResetTimes: saved["showResetTimes"] as? Bool ?? true,
      barColors: (saved["barColors"] as? [String: Int] ?? [:]).filter { (0...0xFFFFFF).contains($0.value) })
  }

  var showOptionalCreditsAndExtraUsage: Bool { options.showCredits }

  func setProviderVisible(_ visible: Bool, id: String) {
    if visible { options.hiddenProviders.remove(id) } else { options.hiddenProviders.insert(id) }
  }

  func isUsageItemVisible(_ id: String, for provider: String) -> Bool {
    options.hiddenItems[provider]?.contains(id) != true
  }

  func setUsageItemVisible(_ visible: Bool, itemID: String, for provider: String) {
    var hidden = options.hiddenItems[provider] ?? []
    if visible { hidden.remove(itemID) } else { hidden.insert(itemID) }
    options.hiddenItems[provider] = hidden.isEmpty ? nil : hidden
  }

  func hasCustomUsageItemVisibility(for provider: String) -> Bool {
    options.hiddenItems[provider] != nil
  }
  func restoreDefaultUsageItemVisibility(for provider: String) {
    options.hiddenItems[provider] = nil
  }

  static func windows(in group: QuotaProviderGroup) -> [QuotaWindow] {
    var seen = Set<String>()
    return group.lanes.flatMap(\.windows).filter { seen.insert($0.id).inserted }
  }

  func items(for group: QuotaProviderGroup) -> [ProviderUsageItemDescriptor] {
    var items = Self.windows(in: group).map {
      ProviderUsageItemDescriptor(id: QuotaDisplayOptions.metric($0.id), title: $0.label)
    }
    if group.lanes.contains(where: { $0.credits != nil }) {
      items.append(
        .init(id: QuotaDisplayOptions.credits, title: "Credits", requiresOptionalUsage: true))
    }
    // A hidden row that the latest report omitted must still be possible to restore.
    for id in (options.hiddenItems[group.id] ?? []).subtracting(items.map(\.id)).sorted() {
      let name =
        id == QuotaDisplayOptions.credits ? "Credits" : String(id.dropFirst("window:".count))
      items.append(.init(id: id, title: "\(name) (unavailable)"))
    }
    return items
  }
}
