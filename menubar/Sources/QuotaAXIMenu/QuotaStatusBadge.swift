import AppKit
import QuotaMenuCore

@MainActor
final class QuotaStatusBadge {
  // The status button keeps handling clicks and exposing the accessible label.
  private final class Spinner: NSProgressIndicator {
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
  }

  private var spinner: Spinner?
  private let marks = ProviderMarks()
  private let fallback = NSImage(
    systemSymbolName: "gauge.with.needle", accessibilityDescription: nil)

  func apply(
    _ group: QuotaProviderGroup?, to item: NSStatusItem, showUsage: Bool, status: String,
    activity: QuotaReadActivity = .idle, at now: Date,
    reduceMotion: Bool = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
  ) {
    guard let button = item.button else { return }
    // Size for the longest formatted percentage, not the current value. Updating the
    // badge during menu tracking must not reposition AppKit's status-item window.
    let font = button.font ?? NSFont.menuBarFont(ofSize: 0)
    let widest = BrandPercentStatusItem.buttonTitle("~>99.9%", hasImage: true) as NSString
    let width =
      showUsage
      ? ceil(widest.size(withAttributes: [.font: font]).width) + 18 + 12 : NSStatusItem.squareLength
    if item.length != width { item.length = width }
    let summary = ["Quota AXI", group.map { "\($0.name): \($0.summary(at: now))" }, status]
      .compactMap { $0 }.joined(separator: ". ")
    button.setAccessibilityLabel(summary)

    if activity == .loading && !reduceMotion {
      guard spinner == nil else { return }
      button.image = nil
      button.title = ""
      let indicator = Spinner()
      indicator.style = .spinning
      indicator.controlSize = .small
      indicator.isIndeterminate = true
      indicator.setAccessibilityElement(false)
      indicator.translatesAutoresizingMaskIntoConstraints = false
      button.addSubview(indicator)
      NSLayoutConstraint.activate([
        indicator.centerXAnchor.constraint(equalTo: button.centerXAnchor),
        indicator.centerYAnchor.constraint(equalTo: button.centerYAnchor),
      ])
      indicator.startAnimation(nil)
      spinner = indicator
    } else {
      spinner?.stopAnimation(nil)
      spinner?.removeFromSuperview()
      spinner = nil
      let image = group.flatMap { marks.image(for: $0.id) }
        ?? marks.template(for: activity == .loading ? "quota-refreshing" : "quota-unknown") ?? fallback
      if let image {
        image.size = NSSize(width: 18, height: 18)
        let title = showUsage && activity != .loading ? (group?.badgeText(at: now) ?? "—") : nil
        BrandPercentStatusItem.apply(image: image, title: title, for: button)
      }
    }
  }
}
