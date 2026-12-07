import AppKit
import Observation
import SwiftUI

@MainActor
protocol MenuCardHighlighting: AnyObject {
    var allowsMenuHighlight: Bool { get }
    func setHighlighted(_ highlighted: Bool)
}

extension MenuCardHighlighting {
    var allowsMenuHighlight: Bool {
        true
    }
}

@MainActor
protocol MenuCardMeasuring: AnyObject {
    func measuredHeight(width: CGFloat) -> CGFloat
    func applyMeasuredSize(width: CGFloat, height: CGFloat)
}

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

/// Row payload remembered by erased hosting views so tab switches can exchange
/// SwiftUI content between an attached and a cached hosting view without ever
/// detaching `item.view`. Detaching mid-tracking makes Tahoe's NSMenu paint the
/// row's fallback title ("NSMenuItem") for a few frames — the tab-switch flash.
@MainActor
struct MenuCardRowPayload {
    let content: AnyView
    let showsSubmenuIndicator: Bool
    let submenuIndicatorAlignment: Alignment
    let submenuIndicatorTopPadding: CGFloat
    let allowsMenuHighlight: Bool
    let containsInteractiveControls: Bool
    let usesGPUSelection: Bool
    let onClick: (() -> Void)?
}

/// One stable AppKit class for every menu-card row. Keeping the outer view attached while payloads
/// move between Overview and provider rows prevents Tahoe from painting NSMenuItem's fallback title.
@MainActor
final class MenuRowContainerView: NSView, MenuCardHighlighting, MenuCardMeasuring {
    let highlightState: MenuCardHighlightState
    let interactiveRegionStore: MenuCardInteractiveRegionStore
    // Forced vibrancy makes white GPU-tinted content disappear on macOS 15.
    private let hosting: NSHostingView<MenuCardSectionContainerView<AnyView>>
    private var measuredSize: NSSize?
    private var selectionView: NSVisualEffectView?
    private var tintFilter: CIFilter?
    private(set) var allowsMenuHighlight: Bool
    private var onClick: (() -> Void)?
    private var containsInteractiveControls: Bool
    private var isRowHighlighted = false
    // Quota AXI pins its footer: these rows live inside one scrollable menu item,
    // so NSMenuDelegate.willHighlight cannot distinguish them. Track the visible row.
    private var hoverArea: NSTrackingArea?

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let hoverArea { self.removeTrackingArea(hoverArea) }
        guard self.onClick != nil else { return }
        let area = NSTrackingArea(rect: .zero, options: [.activeAlways, .inVisibleRect, .mouseEnteredAndExited], owner: self, userInfo: nil)
        self.addTrackingArea(area)
        self.hoverArea = area
    }

    override func mouseEntered(with _: NSEvent) { self.setHighlighted(true) }
    override func mouseExited(with _: NSEvent) { self.setHighlighted(false) }

    private var isPressed = false
    private var isForwardingHostedControlPress = false
    private(set) var rowPayload: MenuCardRowPayload
    #if DEBUG
    private var testForwardedHostedControlMouseDown = false
    private var testForwardedHostedControlMouseUp = false
    #endif

    private static let selectionHorizontalInset: CGFloat = 6
    private static let selectionVerticalInset: CGFloat = 2
    private static let selectionCornerRadius: CGFloat = 6
    private static let selectionFadeDuration: CFTimeInterval = 0.06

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

    init(
        payload: MenuCardRowPayload)
    {
        let highlightState = MenuCardHighlightState()
        let interactiveRegionStore = MenuCardInteractiveRegionStore()
        self.highlightState = highlightState
        self.interactiveRegionStore = interactiveRegionStore
        self.rowPayload = payload
        self.allowsMenuHighlight = payload.allowsMenuHighlight
        self.containsInteractiveControls = payload.containsInteractiveControls
        self.onClick = payload.onClick
        self.hosting = NSHostingView(rootView: Self.makeRootView(
            payload: payload,
            highlightState: highlightState,
            interactiveRegionStore: interactiveRegionStore))
        super.init(frame: .zero)
        self.wantsLayer = true
        self.hosting.wantsLayer = true
        self.hosting.autoresizingMask = [.width, .height]
        self.addSubview(self.hosting)
        self.configureSelectionMode(animated: false)
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    /// Rebuilds the erased SwiftUI root around this container's own state and interaction store.
    /// The outer NSView never detaches, even when switching between GPU and SwiftUI highlight modes.
    func replant(_ payload: MenuCardRowPayload) {
        self.measuredSize = nil
        self.rowPayload = payload
        self.allowsMenuHighlight = payload.allowsMenuHighlight
        self.containsInteractiveControls = payload.containsInteractiveControls
        self.onClick = payload.onClick
        self.isPressed = false
        self.isForwardingHostedControlPress = false
        self.highlightState.isHighlighted = !payload.usesGPUSelection && self.isRowHighlighted
        self.hosting.rootView = Self.makeRootView(
            payload: payload,
            highlightState: self.highlightState,
            interactiveRegionStore: self.interactiveRegionStore)
        self.configureSelectionMode(animated: false)
        self.invalidateIntrinsicContentSize()
    }

    /// `NSMenu` tracking consumes keyboard events before they reach a menu item's custom view, so
    /// the pointer `onClick` path has no native counterpart for assistive tech. Expose the row as an
    /// accessibility button whose press mirrors a click, giving VoiceOver an activation path that runs
    /// `onClick` (and therefore keeps the menu open) instead of regressing to mouse-only.
    override func accessibilityRole() -> NSAccessibility.Role? {
        self.onClick == nil ? super.accessibilityRole() : .button
    }

    override func accessibilityPerformPress() -> Bool {
        guard let onClick = self.onClick else {
            return super.accessibilityPerformPress()
        }
        onClick()
        return true
    }

    override func acceptsFirstMouse(for _: NSEvent?) -> Bool {
        true
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        self.refreshTintFilter()
    }

    override func layout() {
        super.layout()
        self.hosting.frame = self.bounds
        self.selectionView?.frame = self.bounds.insetBy(
            dx: Self.selectionHorizontalInset,
            dy: Self.selectionVerticalInset)
        self.selectionView?.layer?.cornerRadius = Self.selectionCornerRadius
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
            if self.hitsHostedInteractiveControl(at: point) {
                return descendant
            }
            if descendant !== self, self.onClick != nil {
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
        guard event.type == .leftMouseDown, self.onClick != nil else {
            super.mouseDown(with: event)
            return
        }
        let localPoint = self.locationInView(for: event)
        if self.beginPrimaryPress(at: localPoint) {
            #if DEBUG
            self.testForwardedHostedControlMouseDown = true
            #endif
            super.mouseDown(with: event)
            return
        }
        guard self.rowPayload.usesGPUSelection else { return }
        guard self.bounds.contains(localPoint), let window = self.window else {
            self.isPressed = false
            return
        }

        // A submenu-backed NSMenuItem consumes mouseUp in its nested tracking loop before a custom
        // view receives it. Track the drag/up sequence directly in GPU mode so release-inside
        // cancellation remains native and the row action runs before the menu can close.
        var shouldInvoke = false
        window.trackEvents(
            matching: [.leftMouseDragged, .leftMouseUp],
            timeout: NSEvent.foreverDuration,
            mode: .eventTracking)
        { [weak self] trackedEvent, stop in
            guard let self, let trackedEvent else {
                stop.pointee = true
                return
            }
            if self.primaryPressShouldYieldToMenu(for: trackedEvent) {
                window.postEvent(trackedEvent, atStart: true)
                stop.pointee = true
                return
            }
            guard let decision = self.primaryPressDecision(for: trackedEvent) else { return }
            shouldInvoke = decision
            stop.pointee = true
        }
        self.isPressed = false
        if shouldInvoke {
            self.onClick?()
        }
    }

    override func mouseUp(with event: NSEvent) {
        guard event.type == .leftMouseUp, self.onClick != nil else {
            super.mouseUp(with: event)
            return
        }
        let result = self.endPrimaryPress(at: self.locationInView(for: event))
        if result.forwardToHostedControl {
            #if DEBUG
            self.testForwardedHostedControlMouseUp = true
            #endif
            super.mouseUp(with: event)
            return
        }
        if result.invokeRowAction {
            self.onClick?()
        }
    }

    /// Returns whether AppKit should forward the press into a nested SwiftUI control.
    private func beginPrimaryPress(at point: NSPoint) -> Bool {
        if self.hitsHostedInteractiveControl(at: point) {
            self.isForwardingHostedControlPress = true
            return true
        }
        self.isPressed = self.bounds.contains(point)
        return false
    }

    private func endPrimaryPress(at point: NSPoint) -> (forwardToHostedControl: Bool, invokeRowAction: Bool) {
        if self.isForwardingHostedControlPress {
            self.isForwardingHostedControlPress = false
            return (true, false)
        }
        defer { self.isPressed = false }
        return (false, self.isPressed && self.bounds.contains(point))
    }

    private func hitsHostedInteractiveControl(at point: NSPoint) -> Bool {
        guard self.containsInteractiveControls else { return false }
        let hostedPoint = self.hosting.convert(point, from: self)
        return self.interactiveRegionStore.contains(
            hostedPoint,
            hostingBounds: self.hosting.bounds,
            fittedSize: self.hosting.fittingSize)
    }

    func measuredHeight(width: CGFloat) -> CGFloat {
        self.hosting.frame = NSRect(origin: self.hosting.frame.origin, size: NSSize(width: width, height: 1))
        self.hosting.layoutSubtreeIfNeeded()
        return self.hosting.fittingSize.height
    }

    func setHighlighted(_ highlighted: Bool) {
        guard self.isRowHighlighted != highlighted else { return }
        self.isRowHighlighted = highlighted
        self.applyHighlight(animated: true)
    }

    private func configureSelectionMode(animated: Bool) {
        if self.rowPayload.usesGPUSelection {
            _ = self.ensureSelectionView()
            self.refreshTintFilter()
        } else {
            self.hosting.layer?.filters = []
            self.selectionView?.removeFromSuperview()
            self.selectionView = nil
            self.tintFilter = nil
        }
        self.applyHighlight(animated: animated)
        self.needsLayout = true
    }

    private func applyHighlight(animated: Bool) {
        guard self.rowPayload.usesGPUSelection else {
            self.highlightState.isHighlighted = self.isRowHighlighted
            return
        }

        self.highlightState.isHighlighted = false
        self.hosting.layer?.filters = self.isRowHighlighted ? self.tintFilter.map { [$0] } ?? [] : []
        let layer = self.ensureSelectionView().layer
        let targetOpacity: Float = self.isRowHighlighted ? 1 : 0
        if animated {
            let fade = CABasicAnimation(keyPath: "opacity")
            fade.fromValue = layer?.presentation()?.opacity ?? (self.isRowHighlighted ? 0 : 1)
            fade.toValue = targetOpacity
            fade.duration = Self.selectionFadeDuration
            fade.timingFunction = CAMediaTimingFunction(name: .easeOut)
            layer?.add(fade, forKey: "selectionFade")
        }
        layer?.opacity = targetOpacity
    }

    private func ensureSelectionView() -> NSVisualEffectView {
        if let selectionView {
            return selectionView
        }
        let selectionView = NSVisualEffectView()
        selectionView.material = .selection
        selectionView.blendingMode = .withinWindow
        selectionView.state = .active
        selectionView.isEmphasized = true
        selectionView.wantsLayer = true
        selectionView.layer?.masksToBounds = true
        selectionView.layer?.opacity = 0
        selectionView.autoresizingMask = [.width, .height]
        self.addSubview(selectionView, positioned: .below, relativeTo: self.hosting)
        self.selectionView = selectionView
        return selectionView
    }

    private func refreshTintFilter() {
        guard self.rowPayload.usesGPUSelection else { return }
        self.tintFilter = Self.makeSelectedTextTintFilter(appearance: self.effectiveAppearance)
        if self.isRowHighlighted {
            self.hosting.layer?.filters = self.tintFilter.map { [$0] } ?? []
        }
    }

    private static func makeSelectedTextTintFilter(appearance: NSAppearance) -> CIFilter? {
        guard let filter = CIFilter(name: "CIColorMatrix") else { return nil }
        var tint: NSColor = .white
        appearance.performAsCurrentDrawingAppearance {
            tint = NSColor.selectedMenuItemTextColor.usingColorSpace(.deviceRGB) ?? .white
        }
        filter.setValue(CIVector(x: 0, y: 0, z: 0, w: 0), forKey: "inputRVector")
        filter.setValue(CIVector(x: 0, y: 0, z: 0, w: 0), forKey: "inputGVector")
        filter.setValue(CIVector(x: 0, y: 0, z: 0, w: 0), forKey: "inputBVector")
        filter.setValue(CIVector(x: 0, y: 0, z: 0, w: 1), forKey: "inputAVector")
        filter.setValue(
            CIVector(x: tint.redComponent, y: tint.greenComponent, z: tint.blueComponent, w: 0),
            forKey: "inputBiasVector")
        return filter
    }

    private static func makeRootView(
        payload: MenuCardRowPayload,
        highlightState: MenuCardHighlightState,
        interactiveRegionStore: MenuCardInteractiveRegionStore) -> MenuCardSectionContainerView<AnyView>
    {
        MenuCardSectionContainerView(
            highlightState: highlightState,
            showsSubmenuIndicator: payload.showsSubmenuIndicator,
            submenuIndicatorAlignment: payload.submenuIndicatorAlignment,
            submenuIndicatorTopPadding: payload.submenuIndicatorTopPadding,
            interactiveRegionStore: interactiveRegionStore)
        {
            payload.content
        }
    }

    private func primaryPressDecision(for event: NSEvent) -> Bool? {
        guard event.type == .leftMouseUp else { return nil }
        return self.bounds.contains(self.locationInView(for: event))
    }

    private func primaryPressShouldYieldToMenu(for event: NSEvent) -> Bool {
        event.type == .leftMouseDragged && !self.bounds.contains(self.locationInView(for: event))
    }
}

typealias ErasedMenuCardHostingView = MenuRowContainerView
