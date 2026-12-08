import AppKit
import SwiftUI

/// Keep AppKit's full Colors panel, but open it at the requesting swatch instead of its last desktop position.
struct AnchoredBarColorPicker: NSViewRepresentable {
  let label: String
  @Binding var selection: Color

  func makeNSView(context: Context) -> BarColorWell { BarColorWell() }

  func updateNSView(_ well: BarColorWell, context: Context) {
    well.setAccessibilityLabel(label)
    well.toolTip = label
    let color = NSColor(selection)
    if well.color != color { well.color = color }
    well.didChoose = { selection = Color(nsColor: $0) }
  }

  static func dismantleNSView(_ well: BarColorWell, coordinator: ()) {
    well.didChoose = nil
    if well.isActive {
      well.deactivate()
      NSColorPanel.shared.orderOut(nil)
    }
  }
}

final class BarColorWell: NSColorWell {
  var didChoose: ((NSColor) -> Void)?

  init() {
    super.init(frame: .zero)
    colorWellStyle = .minimal
    supportsAlpha = false
    target = self
    action = #selector(changeColor)
    pulldownTarget = self
    pulldownAction = #selector(openPanel)
  }

  required init?(coder: NSCoder) { nil }

  @objc private func changeColor() { didChoose?(color) }

  @objc private func openPanel() {
    guard let window else { return }
    let anchor = window.convertToScreen(convert(bounds, to: nil))
    // A Settings window can straddle displays; use the screen containing the swatch itself.
    let center = NSPoint(x: anchor.midX, y: anchor.midY)
    guard let screen = NSScreen.screens.first(where: { $0.frame.contains(center) }) ?? window.screen
    else { return }
    activate(true)
    let panel = NSColorPanel.shared
    panel.setFrameOrigin(
      Self.origin(for: panel.frame.size, beside: anchor, in: screen.visibleFrame))
    panel.orderFront(nil)
  }

  static func origin(for size: NSSize, beside anchor: NSRect, in visible: NSRect) -> NSPoint {
    let gap: CGFloat = 8
    // Prefer the right side, then the left. Slide along the edge to clear the menu bar and Dock.
    let alignedY = min(max(anchor.maxY - size.height, visible.minY), visible.maxY - size.height)
    if anchor.maxX + gap + size.width <= visible.maxX {
      return .init(x: anchor.maxX + gap, y: alignedY)
    }
    if anchor.minX - gap - size.width >= visible.minX {
      return .init(x: anchor.minX - gap - size.width, y: alignedY)
    }
    let x = max(visible.minX, min(anchor.midX - size.width / 2, visible.maxX - size.width))
    if anchor.minY - gap - size.height >= visible.minY {
      return .init(x: x, y: anchor.minY - gap - size.height)
    }
    return .init(x: x, y: min(anchor.maxY + gap, visible.maxY - size.height))
  }
}
