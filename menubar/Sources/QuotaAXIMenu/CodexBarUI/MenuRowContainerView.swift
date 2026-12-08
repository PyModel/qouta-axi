import AppKit
import Observation
import SwiftUI

@MainActor
@Observable
final class MenuCardHighlightState {
    var isHighlighted = false
}

final class MenuHostingView<Content: View>: NSHostingView<Content> {
    /// The height AppKit should give this item's menu row. NSMenu reads `intrinsicContentSize`
    /// (not the explicit `frame`) when it lays out custom-view rows, so a measured height that
    /// only lives in `frame` is silently reverted to the open-time row height — leaving the
    /// SwiftUI content centered in a stale, oversized row. Routing the height through the
    /// intrinsic size is the channel the menu actually honors.
    private var measuredHeight: CGFloat?

    override var allowsVibrancy: Bool {
        true
    }

    override var intrinsicContentSize: NSSize {
        guard let measuredHeight else { return super.intrinsicContentSize }
        return NSSize(width: NSView.noIntrinsicMetric, height: measuredHeight)
    }

    func applyMeasuredHeight(width: CGFloat, height: CGFloat) {
        let resolvedHeight = max(1, ceil(height))
        guard self.measuredHeight != resolvedHeight || self.frame.height != resolvedHeight else { return }

        self.measuredHeight = resolvedHeight
        self.frame = NSRect(
            origin: self.frame.origin,
            size: NSSize(width: width, height: resolvedHeight))
        self.invalidateIntrinsicContentSize()
        self.layoutSubtreeIfNeeded()
        self.superview?.layoutSubtreeIfNeeded()
    }

    /// Measures the true SwiftUI content height at `width`. The cached `measuredHeight` is routed
    /// through `intrinsicContentSize`, so `fittingSize` would otherwise echo the stale cached value;
    /// clearing it for the measurement lets the live content size drive the result. Used to resize
    /// the row exactly when expandable content (e.g. status groups) toggles.
    func measuredFittingHeight(width: CGFloat) -> CGFloat {
        let saved = self.measuredHeight
        self.measuredHeight = nil
        self.frame = NSRect(origin: self.frame.origin, size: NSSize(width: width, height: 1))
        self.invalidateIntrinsicContentSize()
        self.layoutSubtreeIfNeeded()
        let height = self.fittingSize.height
        self.measuredHeight = saved
        return height
    }
}

// Overview rows live inside one scrolling menu item. Track hover on the row
// itself; NSMenuDelegate cannot distinguish individual providers here.
@MainActor
final class MenuRowContainerView: NSView {
    private let highlightState = MenuCardHighlightState()
    private let hosting: NSHostingView<MenuCardSectionContainerView<AnyView>>
    private let onClick: () -> Void
    private var measuredSize: NSSize?
    private var hoverArea: NSTrackingArea?
    private var isPressed = false

    init(content: AnyView, onClick: @escaping () -> Void) {
        self.onClick = onClick
        self.hosting = NSHostingView(rootView: MenuCardSectionContainerView(
            highlightState: self.highlightState, content: { content }))
        super.init(frame: .zero)
        self.wantsLayer = true
        self.hosting.wantsLayer = true
        self.hosting.autoresizingMask = [.width, .height]
        self.addSubview(self.hosting)
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let hoverArea { self.removeTrackingArea(hoverArea) }
        let area = NSTrackingArea(rect: .zero, options: [.activeAlways, .inVisibleRect, .mouseEnteredAndExited], owner: self, userInfo: nil)
        self.addTrackingArea(area)
        self.hoverArea = area
    }

    override func mouseEntered(with _: NSEvent) { self.highlightState.isHighlighted = true }
    override func mouseExited(with _: NSEvent) { self.highlightState.isHighlighted = false }

    override var intrinsicContentSize: NSSize {
        let width = self.frame.width > 0 ? self.frame.width : NSView.noIntrinsicMetric
        return NSSize(width: width, height: self.measuredSize?.height ?? self.hosting.intrinsicContentSize.height)
    }

    override func setFrameSize(_ newSize: NSSize) {
        let widthChanged = newSize.width != self.frame.width
        if widthChanged {
            self.measuredSize = nil
        }
        super.setFrameSize(newSize)
        if widthChanged {
            self.invalidateIntrinsicContentSize()
        }
    }

    /// NSMenu uses intrinsic height even when a cached row has an explicit frame. Publish the
    /// measurement here so a detached SwiftUI host cannot shrink the row on its first attachment.
    func applyMeasuredSize(width: CGFloat, height: CGFloat) {
        let size = NSSize(width: width, height: max(1, ceil(height)))
        self.setFrameSize(size)
        self.measuredSize = size
        self.invalidateIntrinsicContentSize()
        self.needsLayout = true
    }

    override func accessibilityRole() -> NSAccessibility.Role? { .button }

    override func accessibilityPerformPress() -> Bool {
        self.onClick()
        return true
    }

    override func acceptsFirstMouse(for _: NSEvent?) -> Bool { true }

    override func layout() {
        super.layout()
        self.hosting.frame = self.bounds
    }

    override func hitTest(_ point: NSPoint) -> NSView? {
        let descendant = super.hitTest(point)
        if let descendant {
            var current: NSView? = descendant
            while let view = current, view !== self {
                if view is NSButton || view is NSControl {
                    return descendant
                }
                current = view.superview
            }
            if descendant !== self {
                return self
            }
        }
        return descendant
    }

    private func locationInView(for event: NSEvent) -> NSPoint {
        guard self.window != nil else {
            return event.locationInWindow
        }
        return self.convert(event.locationInWindow, from: nil)
    }

    override func mouseDown(with event: NSEvent) {
        guard event.type == .leftMouseDown else { super.mouseDown(with: event); return }
        self.isPressed = self.bounds.contains(self.locationInView(for: event))
    }

    override func mouseUp(with event: NSEvent) {
        guard event.type == .leftMouseUp else { super.mouseUp(with: event); return }
        let invoke = self.isPressed && self.bounds.contains(self.locationInView(for: event))
        self.isPressed = false
        if invoke { self.onClick() }
    }

    func measuredHeight(width: CGFloat) -> CGFloat {
        self.hosting.frame = NSRect(origin: self.hosting.frame.origin, size: NSSize(width: width, height: 1))
        self.hosting.layoutSubtreeIfNeeded()
        return self.hosting.fittingSize.height
    }

}
