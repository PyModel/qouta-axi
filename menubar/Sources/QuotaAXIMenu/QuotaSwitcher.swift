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
    updateQuotaIndicators()
    for button in subviews.compactMap({ $0 as? NSButton }) {
      guard snapshot.groups.indices.contains(button.tag - 1) else { continue }
      let group = snapshot.groups[button.tag - 1]
      button.setAccessibilityValue(group.summary(at: snapshot.timestamp))
      if group.reading(at: snapshot.timestamp)?.stale == true { markRetainedReading(on: button) }
    }
  }
}
