import AppKit
import SwiftUI

/// The same transient, small native thumb in every vertically scrolling surface. The overlay
/// leaves the document width alone, and AppKit owns wheel, momentum, drag and fade behavior.
@MainActor
enum QuotaScrollStyle {
  /// SwiftUI reapplies AppKit's preferred style while laying out Lists. Establish the
  /// preference before AppKit starts; the volatile domain vanishes with this process.
  static func install(in defaults: UserDefaults = .standard) {
    var arguments = defaults.volatileDomain(forName: UserDefaults.argumentDomain)
    arguments["AppleShowScrollBars"] = "WhenScrolling"
    defaults.setVolatileDomain(arguments, forName: UserDefaults.argumentDomain)
  }

  static func apply(to view: NSScrollView) {
    if view.scrollerStyle != .overlay { view.scrollerStyle = .overlay }
    if !view.autohidesScrollers { view.autohidesScrollers = true }
    if let thumb = view.verticalScroller, thumb.controlSize != .mini { thumb.controlSize = .mini }
  }
}

extension View {
  /// Apply inside the scrollable content, not on its parent or the entire window.
  func quotaScrollContent() -> some View {
    background {
      ScrollStyleAnchor().frame(width: 0, height: 0).allowsHitTesting(false).accessibilityHidden(
        true)
    }
  }
}

private struct ScrollStyleAnchor: NSViewRepresentable {
  final class Anchor: NSView {
    override func viewDidMoveToWindow() {
      super.viewDidMoveToWindow()
      applyStyle()
    }

    func applyStyle() {
      guard window != nil else { return }
      // SwiftUI may finish configuring its List or ScrollView after the content attaches.
      DispatchQueue.main.async { [weak self] in
        if let scroll = self?.enclosingScrollView { QuotaScrollStyle.apply(to: scroll) }
      }
    }
  }
  func makeNSView(context: Context) -> Anchor { Anchor() }
  func updateNSView(_ view: Anchor, context: Context) { view.applyStyle() }
}
