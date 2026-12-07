import AppKit

// Intrinsic-height document hosted by a bounded native menu row.
@MainActor
final class PanelColumn: NSView {
  override var isFlipped: Bool { true }
  private(set) var height: CGFloat = 0

  init(width: CGFloat) {
    super.init(frame: NSRect(x: 0, y: 0, width: width, height: 0))
  }

  required init?(coder: NSCoder) { nil }

  func gap(_ points: CGFloat) {
    height += points
    setFrameSize(NSSize(width: frame.width, height: height))
  }

  func append(_ view: NSView, height points: CGFloat, inset: CGFloat = 0) {
    view.frame = NSRect(x: inset, y: height, width: bounds.width - 2 * inset, height: points)
    addSubview(view)
    gap(points)
  }

  func divider(inset: CGFloat = 16) {
    let line = NSBox()
    line.boxType = .separator
    append(line, height: 1, inset: inset)
  }
}
