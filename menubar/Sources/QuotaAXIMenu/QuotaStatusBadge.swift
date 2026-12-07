import AppKit
import QuotaMenuCore

@MainActor
final class QuotaStatusBadge {
  private let marks = ProviderMarks()
  private let fallback = NSImage(
    systemSymbolName: "gauge.with.needle", accessibilityDescription: nil)

  func apply(
    _ group: QuotaProviderGroup?, to item: NSStatusItem, showUsage: Bool, status: String,
    refreshing: Bool = false, at now: Date
  ) {
    guard let button = item.button else { return }
    let image =
      group.flatMap { marks.image(for: $0.id) }
      ?? marks.template(for: refreshing ? "quota-refreshing" : "quota-unknown") ?? fallback
    let value =
      group.map { group in
        group.lanes.count > 1 ? "×\(group.lanes.count)" : group.reading(at: now)?.compact ?? "—"
      } ?? "—"
    if let image {
      image.size = NSSize(width: 18, height: 18)  // CodexBar ProviderBrandIcon.size
      BrandPercentStatusItem.apply(image: image, title: showUsage ? value : nil, for: button)
    }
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
    button.toolTip = summary
  }
}
