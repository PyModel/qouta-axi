import AppKit
import QuotaMenuCore

// The enclosing NSMenuItem is disabled for native selection; AppKit's default AXPress
// returns false on its hosted buttons. Forward just that action to the reference target.
class AccessibleSwitcherButton: NSButton {
  override func accessibilityPerformPress() -> Bool {
    guard isEnabled, let action, let target else { return false }
    return sendAction(action, to: target)
  }
}

extension ProviderSwitcherView {
  func update(_ snapshot: QuotaMenuSnapshot, selection: String?) {
    updateSelection(selection.map(ProviderSwitcherSelection.provider) ?? .overview)
    updateQuotaIndicators { id in
      guard let group = snapshot.groups.first(where: { $0.id == id }) else { return nil }
      let tint: NSColor? = group.reading(at: snapshot.timestamp)?.stale == true
        ? .secondaryLabelColor
        : snapshot.display.barColors[id].map { _ in NSColor(snapshot.display.barColor(for: id)) }
      return (group.summary(at: snapshot.timestamp), tint)
    }
  }
}
